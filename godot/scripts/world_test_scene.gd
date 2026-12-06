extends "res://scripts/flight_scene.gd"
## Opt-in world integration sandbox. The real map and story locations are NOT
## implemented; the sphere and settlements are explicitly temporary.
const Geo = preload("res://scripts/planet_coordinates.gd")
const Stream = preload("res://scripts/terrain_stream.gd")
const CloudField = preload("res://scripts/cloud_field.gd")
const GroundDetail = preload("res://scripts/ground_detail.gd")
const Tiles = preload("res://scripts/terrain_tiles.gd")
const TileMesh = preload("res://scripts/terrain_mesh.gd")
const Generator = preload("res://scripts/settlement_generator.gd")
const Reserved = preload("res://scripts/reserved_areas.gd")
const Landing = preload("res://scripts/landing_assist.gd")
const ManualLanding = preload("res://scripts/manual_landing.gd")
const ObstacleCollision = preload("res://scripts/obstacle_collision.gd")
const DraftMap = preload("res://scripts/world_map_prototype.gd")
const SeedStore = preload("res://scripts/world_seed.gd")
const WorldSlots = preload("res://scripts/world_slots.gd")
var origin_lat := 0.0
var origin_lon := 0.0
var origin_height := 20.0
var terrain = null
const SHIP_RADIUS := 6.0
const READINESS_RADIUS := SHIP_RADIUS + 14.0
const REBASE_DISTANCE := 2000.0
var spawn_lat := 0.0
var spawn_lon := 0.0
var spawn_height := 20.0
var stream: Node3D
var cloud_field: Node3D
var ground_detail: Node3D
var assist = Landing.new()
var reserved = Reserved.new()
var selected_slot := ""
var world_seed := 0
var world_generator_version := 1
var seed_error := ""
var buildings := {}
var fading_buildings := {}
const BUILDING_FADE_SECONDS := 1.0
var status_message := "L / B: land assist"
var timer := 0.0
var previous_landing_button := false
var crashed := false
var crash_panel: Control

func _ready() -> void:
	super._ready()
	if OS.get_environment("KYRVEN_MAP_PROTOTYPE") == "1" or Engine.get_meta("kyrven_map_prototype", false):
		terrain = DraftMap.new()
		# Approximate location inferred from the illustrated map, not authored.
		origin_lat = deg_to_rad(15.5)
		origin_lon = deg_to_rad(-61.3)
		origin_height = TileMesh.sample_surface(origin_lat, origin_lon, origin_lat, origin_lon, 0.0, terrain).point.y + 200.0
		# World tiles are kilometres wide; the flight-test camera's default
		# far plane clips most of the nearby spherical surface.
		var camera := craft.get_child(0) as Camera3D
		if camera != null:
			camera.far = 25000.0
		for child in get_children():
			if child.is_in_group("reference_grid"):
				child.visible = false
			elif child.is_in_group("reference_cloud"):
				# The streamed field uses the same original faceted assets.
				child.visible = false
	spawn_lat = origin_lat
	spawn_lon = origin_lon
	spawn_height = origin_height
	var seed_result: Dictionary
	var slot: String = Engine.get_meta("kyrven_world_slot", OS.get_environment("KYRVEN_WORLD_SLOT"))
	selected_slot = slot
	if slot.is_empty():
		seed_result = SeedStore.new().load_or_create()
	else:
		var slots = WorldSlots.new()
		# Validation happens before any filesystem access. Never recreate a
		# present but invalid or unreadable slot.
		if not slots._valid_slot(slot):
			seed_result = {"ok": false, "error": "Invalid slot name"}
		elif Engine.has_meta("kyrven_world_slot") or FileAccess.file_exists(slots._path(slot)):
			# A menu-selected slot must already exist. Never silently replace it
			# with a different seed if it disappears between menu and launch.
			seed_result = slots.load_slot(slot)
		else:
			seed_result = slots.create_random(slot)
	if seed_result.ok:
		world_seed = seed_result.seed
		world_generator_version = seed_result.get("generator", 1)
	else:
		seed_error = seed_result.error
		status_message = seed_error
	var areas_result: Dictionary = reserved.load_file()
	if not areas_result.ok:
		seed_error = areas_result.error
		status_message = seed_error
	stream = Stream.new()
	add_child(stream)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.32, 0.37, 0.32)
	ground_material.roughness = 1.0
	if terrain != null:
		var draft_material := ShaderMaterial.new()
		draft_material.shader = load("res://shaders/terrain_prototype.gdshader")
		stream.material = draft_material
	else:
		stream.material = ground_material
	stream.terrain = terrain
	stream.set_origin(origin_lat, origin_lon, origin_height)
	if terrain != null:
		cloud_field = CloudField.new()
		cloud_field.name = "CloudField"
		add_child(cloud_field)
		cloud_field.terrain = terrain
		cloud_field.set_origin(origin_lat, origin_lon, origin_height)
		ground_detail = GroundDetail.new()
		add_child(ground_detail)
		ground_detail.terrain = terrain
		ground_detail.sample_ground = _detail_ground_at
		ground_detail.set_origin(origin_lat, origin_lon, origin_height)
	_update_world()
	if seed_result.ok and seed_result.has("flight"):
		_restore_flight(seed_result.flight)
	_build_world_controls()

func _advance_stream_visuals(delta: float) -> void:
	if cloud_field != null:
		cloud_field.advance_fades(delta)
	if ground_detail != null:
		ground_detail.advance_fades(delta)
	if stream != null:
		stream.advance_fades(delta)
	_advance_building_fades(delta)

# Local gravity follows the rebased planet rather than a global flat plane.
func _gravity_up() -> Vector3:
	return (flight.position + Vector3(0.0, Geo.RADIUS_METERS + origin_height, 0.0)).normalized()

func _flight_altitude() -> float:
	var geo: Dictionary = Geo.from_local(flight.position, origin_lat, origin_lon, origin_height)
	return float(geo.height) if geo.ok else origin_height

func _modify_flight_controls(controls: Dictionary, _delta: float) -> Dictionary:
	if not assist.active:
		return controls
	return assist.controls(flight.position, flight.velocity, flight.orientation * Vector3.UP)

func _physics_process(delta: float) -> void:
	_advance_stream_visuals(delta)
	if crashed:
		return
	var old_position: Vector3 = flight.position
	var old_orientation: Quaternion = flight.orientation
	var was_landed: bool = assist.landed
	var blocked_approach := false
	var input := _read_controls()
	var takeoff: bool = input.lift > 0.15 or input.throttle > 0.15 or float(input.get("throttle_target", 0.0)) > 0.15
	if assist.landed and takeoff:
		assist.cancel()
		status_message = "Takeoff"
	elif assist.active and (absf(input.pitch) > 0.15 or absf(input.roll) > 0.15 or absf(input.yaw) > 0.15 or absf(input.strafe) > 0.15 or absf(input.lift) > 0.15 or absf(input.throttle) > 0.15 or input.has("throttle_target")):
		assist.cancel()
		status_message = "Landing cancelled by pilot"
	if assist.active:
		# Do not move into an obstructed target or approach corridor.
		if _first_building_hit(old_position, assist.target) >= 0.0:
			assist.cancel()
			blocked_approach = true
			status_message = "Landing path obstructed"
		elif not _is_landing_clear(assist.target - assist.normal * Landing.CLEARANCE, assist.normal):
			assist.cancel()
			status_message = "Landing area obstructed"
		else:
			_level_for_landing(delta, false)
	super._physics_process(delta)
	if blocked_approach:
		# Fail closed if an obstacle is already in the approach corridor.
		flight.position = old_position
		flight.velocity = Vector3.ZERO
		flight.throttle = 0.0
		craft.position = old_position
	elif assist.landed and was_landed:
		# Ground reaction keeps a landed vehicle fixed until takeoff is requested.
		flight.position = old_position
		flight.velocity = Vector3.ZERO
		flight.throttle = 0.0
		flight.orientation = old_orientation
		flight.angular_velocity = Vector3.ZERO
		craft.quaternion = old_orientation
		craft.position = old_position
	else:
		# The same readiness and collision checks apply to assisted and manual
		# flight. Only actual contact can declare a successful touchdown.
		if flight.position.distance_squared_to(old_position) > 0.000001 and not _world_ready_at(flight.position):
			flight.position = old_position
			flight.velocity = Vector3.ZERO
			craft.position = flight.position
			status_message = "Waiting for nearby terrain" if seed_error.is_empty() else seed_error
		else:
			if status_message == "Waiting for nearby terrain":
				status_message = "L / B: land assist"
			_resolve_building_collision(old_position)
			_resolve_terrain_sweep(old_position)
		if not crashed and not assist.landed:
			_keep_above_surface()
	var pressed := false
	for id in Input.get_connected_joypads():
		pressed = pressed or Input.is_joy_button_pressed(id, JOY_BUTTON_B)
	if pressed and not previous_landing_button:
		_request_landing()
	previous_landing_button = pressed
	if not assist.active and not assist.landed and flight.position.length() > REBASE_DISTANCE:
		_rebase_to_craft()
	timer += delta
	if timer >= 0.25:
		timer = 0.0
		_update_world()
	else:
		_pump_world()
	readout.text += "\nWORLD SANDBOX · draft terrain · %s" % status_message

# Reframe the local scene near the aircraft. Geographic latitude, longitude
# and altitude remain scalar doubles; render nodes stay within local precision.
func _rebase_to_craft() -> void:
	var geo: Dictionary = Geo.from_local(flight.position, origin_lat, origin_lon, origin_height)
	if geo.ok:
		_rebase_to(geo.latitude, geo.longitude, geo.height)

func _rebase_to(latitude: float, longitude: float, height: float) -> void:
	var rotation: Basis = Geo.frame_rotation(origin_lat, origin_lon, latitude, longitude)
	var translation: Vector3 = Geo.to_local(origin_lat, origin_lon, origin_height, latitude, longitude, height)
	# Preserve streamed tiles and buildings rather than dropping collision data
	# and forcing the aircraft to wait for its immediate surroundings to reload.
	for list in buildings.values() + fading_buildings.values():
		for item in list:
			item.base = rotation * item.base + translation
			item.up = (rotation * item.up).normalized()
	for child in get_children():
		if child is Node3D and child != craft and child != stream and child != cloud_field and child != ground_detail and not child.is_queued_for_deletion():
			child.position = rotation * child.position + translation
			child.basis = rotation * child.basis
	for index in course_positions.size():
		course_positions[index] = rotation * course_positions[index] + translation
	flight.position = rotation * flight.position + translation
	flight.velocity = rotation * flight.velocity
	flight.orientation = (rotation.get_rotation_quaternion() * flight.orientation).normalized()
	craft.position = flight.position
	craft.quaternion = flight.orientation
	origin_lat = latitude
	origin_lon = longitude
	origin_height = height
	stream.rebase(latitude, longitude, height, rotation, translation)
	if cloud_field != null:
		cloud_field.set_origin(latitude, longitude, height)
	if ground_detail != null:
		ground_detail.set_origin(latitude, longitude, height)
	_update_world()

func _update_world() -> void:
	if stream == null:
		return
	var geo: Dictionary = Geo.from_local(flight.position, origin_lat, origin_lon, origin_height)
	if not geo.ok:
		return
	if cloud_field != null:
		cloud_field.update_field(geo.latitude, geo.longitude)
	if ground_detail != null:
		ground_detail.update_field(geo.latitude, geo.longitude)
	var footprint_tiles: Array[Vector2i] = []
	for offset in _readiness_offsets():
		var sample_geo: Dictionary = Geo.from_local(flight.position + offset, origin_lat, origin_lon, origin_height)
		if sample_geo.ok:
			var key: Vector2i = Tiles.tile_for(sample_geo.latitude, sample_geo.longitude)
			if not footprint_tiles.has(key):
				footprint_tiles.append(key)
	stream.plan(geo.latitude, geo.longitude, 2, footprint_tiles)
	_pump_world()

# Keep loading while a plan is stable, instead of waiting 250 ms per tile.
# Work is spread over rows but remains on the main thread; mesh upload and
# settlement generation can still hitch and need real-device profiling.
func _pump_world() -> void:
	if stream == null:
		return
	stream.build_incremental(8)
	for key in buildings.keys():
		if not stream.loaded.has(key):
			fading_buildings[key] = buildings[key]
			buildings.erase(key)
	if seed_error.is_empty():
		for key in stream.loaded:
			if not buildings.has(key):
				if fading_buildings.has(key):
					buildings[key] = fading_buildings[key]
					fading_buildings.erase(key)
				else:
					_build_settlement(key)

# Require all tiles touched by the craft footprint to have generated their
# structures. This is a fail-closed safeguard, not a substitute for profiling
# streaming under real hardware and high-speed travel.
func _readiness_offsets() -> Array[Vector3]:
	var r := READINESS_RADIUS
	# Use square corners rather than inscribed-circle samples so tile-corner
	# slivers cannot hide an overlapping building footprint.
	return [Vector3.ZERO, Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r), Vector3(r, 0, r), Vector3(r, 0, -r), Vector3(-r, 0, r), Vector3(-r, 0, -r)]

func _world_ready_at(position: Vector3) -> bool:
	if stream == null or not seed_error.is_empty():
		return false
	for offset in _readiness_offsets():
		var geo: Dictionary = Geo.from_local(position + offset, origin_lat, origin_lon, origin_height)
		if not geo.ok:
			return false
		var key: Vector2i = Tiles.tile_for(geo.latitude, geo.longitude)
		if not stream.loaded.has(key) or not buildings.has(key):
			return false
		# Do not let the craft encounter solid ground or buildings that are
		# still invisible during their initial visual fade.
		if float(stream.visuals.get(key, 0.0)) < 0.99:
			return false
		for item in buildings[key]:
			if float(item.get("alpha", 1.0)) < 0.99:
				return false
	return true

func _build_settlement(key: Vector2i) -> void:
	var sample := func(latitude: float, longitude: float): return _sample_settlement_terrain(latitude, longitude)
	# The fixed-area file is empty until the author supplies reserved zones.
	var is_reserved := func(latitude: float, longitude: float, radius: float): return reserved.contains(latitude, longitude, radius)
	var generated: Array[Dictionary] = Generator.generate(world_seed, key, sample, is_reserved, world_generator_version)
	var list: Array = []
	for spec in generated:
		var node := Node3D.new()
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(0.48, 0.42, 0.37, 0.0)
		var height: float = spec.building_height
		var body := MeshInstance3D.new()
		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(spec.radius * 1.4, height, spec.radius * 1.4)
		body.mesh = body_mesh
		body.material_override = material
		body.position.y = height * 0.5
		node.add_child(body)
		var collision_height := height
		# Distinct temporary silhouettes; legacy versions remain single boxes.
		var variant: int = spec.get("variant", 0)
		if variant > 0:
			var roof := MeshInstance3D.new()
			var roof_mesh := BoxMesh.new()
			var roof_height: float = height * (0.4 if variant == 1 else 0.15)
			roof_mesh.size = Vector3(spec.radius * 0.7, roof_height, spec.radius * 0.7)
			roof.mesh = roof_mesh
			roof.material_override = material
			roof.position.y = height + roof_height * 0.5
			node.add_child(roof)
			collision_height += roof_height
		var base: Vector3 = TileMesh.sample_surface(spec.latitude, spec.longitude, origin_lat, origin_lon, origin_height, terrain).point
		var up := _surface_up(spec.latitude, spec.longitude)
		node.position = base
		# Align box Y to local radial up, including on curved terrain.
		var frame := Basis.looking_at(Vector3.RIGHT if absf(up.dot(Vector3.FORWARD)) > 0.99 else Vector3.FORWARD, up)
		node.basis = frame.rotated(up, spec.rotation)
		add_child(node)
		list.append({"node": node, "base": base, "radius": float(spec.radius), "height": collision_height, "up": up, "latitude": float(spec.latitude), "longitude": float(spec.longitude), "variant": variant, "material": material, "alpha": 0.0})
	buildings[key] = list

# Visual fade is independent of collision membership: buildings become
# collision-active immediately, and cease to be active once their tile retires.
func _advance_building_fades(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	for key in buildings:
		for item in buildings[key]:
			_set_building_opacity(item, 1.0, delta)
	for key in fading_buildings.keys():
		var finished := true
		for item in fading_buildings[key]:
			_set_building_opacity(item, 0.0, delta)
			if float(item.get("alpha", 0.0)) > 0.0:
				finished = false
		if finished:
			for item in fading_buildings[key]:
				item.node.queue_free()
			fading_buildings.erase(key)

func _set_building_opacity(item: Dictionary, target: float, delta: float) -> void:
	var alpha: float = move_toward(float(item.get("alpha", 1.0)), target, delta / BUILDING_FADE_SECONDS)
	item.alpha = alpha
	var material = item.get("material")
	if material is BaseMaterial3D:
		material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if alpha >= 1.0 else BaseMaterial3D.TRANSPARENCY_ALPHA
		var color: Color = material.albedo_color
		color.a = alpha
		material.albedo_color = color

# Settlement clearance is evaluated against the same triangles that render.
# Four nearby samples conservatively cover the largest prototype footprint.
func _sample_settlement_terrain(latitude: float, longitude: float) -> Dictionary:
	if terrain == null:
		return {"land": true, "height": 0.0, "slope_degrees": 0.0}
	var center: Dictionary = terrain.sample(latitude, longitude)
	if not center.land:
		return center
	# Use a local frame anchored at the candidate itself. Placement must not
	# change when the aircraft rebases to a different render origin.
	var reference: Dictionary = TileMesh.sample_surface(latitude, longitude, latitude, longitude, 0.0, terrain)
	var up := Vector3.UP
	var maximum_slope := rad_to_deg(acos(clampf(reference.normal.dot(up), -1.0, 1.0)))
	var dlat := 14.0 / Geo.RADIUS_METERS
	var dlon := dlat / maxf(0.01, absf(cos(latitude)))
	for offset in [Vector2(dlat, 0), Vector2(-dlat, 0), Vector2(0, dlon), Vector2(0, -dlon)]:
		var lat: float = latitude + offset.x
		var lon: float = longitude + offset.y
		if not terrain.sample(lat, lon).land:
			return {"land": false}
		var surface: Dictionary = TileMesh.sample_surface(lat, lon, latitude, longitude, 0.0, terrain)
		if absf((surface.point - reference.point).dot(up)) > 2.0:
			return {"land": false}
		maximum_slope = maxf(maximum_slope, rad_to_deg(acos(clampf(surface.normal.dot(up), -1.0, 1.0))))
	return {"land": true, "height": center.height, "slope_degrees": maximum_slope}

func _surface_up(lat: float, lon: float) -> Vector3:
	var dlon := Geo.wrap_longitude(lon - origin_lon)
	return Vector3(cos(lat) * sin(dlon), sin(origin_lat) * sin(lat) + cos(origin_lat) * cos(lat) * cos(dlon), -(cos(origin_lat) * sin(lat) - sin(origin_lat) * cos(lat) * cos(dlon))).normalized()

# Cosmetic details use the same visible triangle surface as the collision query.
func _detail_ground_at(latitude: float, longitude: float) -> Dictionary:
	var surface: Dictionary = TileMesh.sample_surface(latitude, longitude, origin_lat, origin_lon, origin_height, terrain)
	return {"valid": true, "point": surface.point, "normal": surface.normal, "up": _surface_up(latitude, longitude)}

func _ground_at(position: Vector3) -> Dictionary:
	var geo: Dictionary = Geo.from_local(position, origin_lat, origin_lon, origin_height)
	if not geo.ok:
		return {"valid": false}
	var up := _surface_up(geo.latitude, geo.longitude)
	var surface: Dictionary = TileMesh.sample_surface(geo.latitude, geo.longitude, origin_lat, origin_lon, origin_height, terrain)
	var is_land: bool = terrain.is_land(geo.latitude, geo.longitude) if terrain != null else true
	return {"valid": true, "land": is_land, "point": surface.point, "normal": surface.normal, "up": up}

func _is_landing_clear(point: Vector3, up: Vector3) -> bool:
	# Only the tiles touched by the footprint need to be ready. Requiring the
	# entire nine-tile queue caused landing to abort when a tiny movement
	# replanned distant tiles on a boundary.
	if not _world_ready_at(point):
		return false
	# Check a conservative disk of terrain samples, not only its center. This
	# is still a prototype approximation, not a physics swept-volume query.
	var east := up.cross(Vector3.FORWARD)
	if east.length_squared() < 0.01:
		east = up.cross(Vector3.RIGHT)
	east = east.normalized()
	var north := up.cross(east).normalized()
	for offset in [Vector3.ZERO, east * SHIP_RADIUS, -east * SHIP_RADIUS, north * SHIP_RADIUS, -north * SHIP_RADIUS]:
		var surface: Dictionary = _ground_at(point + offset)
		if not surface.valid or not surface.land:
			return false
		if rad_to_deg(acos(clampf(surface.normal.dot(surface.up), -1.0, 1.0))) > Landing.MAX_SLOPE:
			return false
		if absf((surface.point - point).dot(up)) > 2.0:
			return false
	for list in buildings.values():
		for item in list:
			var difference: Vector3 = item.base - point
			var horizontal := difference - up * difference.dot(up)
			if horizontal.length() < float(item.radius) + SHIP_RADIUS:
				return false
	return true

# During assisted descent, verify clearance along each movement segment, not
# only at the destination. The collision sphere is checked against sampled
# triangle normals; this remains an approximation, not exact swept physics.
func _landing_path_clear(previous: Vector3, destination: Vector3) -> bool:
	var steps := maxi(1, ceili(previous.distance_to(destination) / 2.0))
	if steps > 128:
		return false
	for step in range(1, steps + 1):
		var candidate := previous.lerp(destination, float(step) / float(steps))
		var ground: Dictionary = _ground_at(candidate)
		if not ground.valid or not ground.land:
			return false
		if (candidate - ground.point).dot(ground.normal) < Landing.CLEARANCE - 0.08:
			return false
	return true

func _first_building_hit(previous: Vector3, destination: Vector3) -> float:
	var nearest := 1.0
	var collided := false
	for list in buildings.values():
		for item in list:
			var up: Vector3 = item.get("up", Vector3.UP)
			var hit: float = ObstacleCollision.first_hit(previous, destination, item.base, up, item.radius, item.get("height", 0.0), SHIP_RADIUS)
			if hit >= 0.0 and hit <= nearest:
				nearest = hit
				collided = true
	return nearest if collided else -1.0

func _resolve_building_collision(previous: Vector3) -> void:
	var hit := _first_building_hit(previous, flight.position)
	if hit >= 0.0:
		flight.position = previous.lerp(flight.position, maxf(0.0, hit - 0.001))
		flight.velocity = Vector3.ZERO
		flight.throttle = 0.0
		craft.position = flight.position
		status_message = "Obstacle contact"

func _request_landing() -> void:
	if assist.active:
		assist.cancel()
		status_message = "Landing cancelled"
		return
	if assist.landed:
		return
	var ground: Dictionary = _ground_at(flight.position)
	if not ground.get("land", false):
		status_message = "Cannot land on water"
		return
	var result: Dictionary = assist.request(flight.position, flight.velocity, ground, _is_landing_clear)
	status_message = "Landing assist active" if result.ok else str(result.reason)
	if result.ok:
		flight.throttle = 0.0

# Level the craft to the landing surface without inventing a new compass
# heading. The final snap is only after the assisted descent reaches target.
func _level_for_landing(delta: float, complete: bool) -> void:
	var up: Vector3 = assist.normal
	var forward: Vector3 = flight.orientation * Vector3.FORWARD
	forward -= up * forward.dot(up)
	if forward.length_squared() < 0.0001:
		forward = up.cross(flight.orientation * Vector3.RIGHT)
	if forward.length_squared() < 0.0001:
		return
	var target := Basis.looking_at(forward.normalized(), up).get_rotation_quaternion()
	var weight := 1.0 if complete else 1.0 - exp(-3.0 * maxf(0.0, delta))
	flight.orientation = flight.orientation.slerp(target, weight).normalized()
	craft.quaternion = flight.orientation

# Check the travel segment against the visible triangle surface. Bounding the
# sample interval reduces tunnelling at current flight speeds; it is not a
# continuous swept-volume physics solver for the whole aircraft.
func _resolve_terrain_sweep(previous: Vector3) -> void:
	var destination: Vector3 = flight.position
	var distance := previous.distance_to(destination)
	var steps := maxi(1, ceili(distance / 2.0))
	if steps > 128:
		flight.position = previous
		flight.velocity = Vector3.ZERO
		flight.throttle = 0.0
		craft.position = previous
		status_message = "Movement exceeds terrain safety limit"
		return
	var last_safe := previous
	for step in range(1, steps + 1):
		var candidate := previous.lerp(destination, float(step) / float(steps))
		var ground: Dictionary = _ground_at(candidate)
		if not ground.valid:
			flight.position = last_safe
			flight.velocity = Vector3.ZERO
			flight.throttle = 0.0
			craft.position = last_safe
			status_message = "Terrain contact unavailable"
			return
		if (candidate - ground.point).dot(ground.normal) < Landing.CLEARANCE:
			_handle_manual_contact(ground, last_safe)
			return
		last_safe = candidate

# Conservative footprint validation: all sampled ground must be clear land,
# with no surface steeper than the agreed 5 degrees.
func _manual_site_clear(ground: Dictionary) -> bool:
	if not ground.get("land", false) or not _is_landing_clear(ground.point, ground.normal):
		return false
	var up: Vector3 = ground.up
	var east := up.cross(Vector3.FORWARD)
	if east.length_squared() < 0.01:
		east = up.cross(Vector3.RIGHT)
	east = east.normalized()
	var north := up.cross(east).normalized()
	for offset in [Vector3.ZERO, east * SHIP_RADIUS, -east * SHIP_RADIUS, north * SHIP_RADIUS, -north * SHIP_RADIUS]:
		var sample: Dictionary = _ground_at(ground.point + offset)
		if not sample.get("valid", false) or not sample.get("land", false) or sample.normal.dot(sample.up) < cos(deg_to_rad(ManualLanding.MAX_SLOPE_DEGREES)):
			return false
	return true

func _handle_manual_contact(ground: Dictionary, last_safe: Vector3) -> void:
	var safe: bool = ManualLanding.safe(flight.velocity, flight.orientation, ground.up, ground.normal, _manual_site_clear(ground))
	flight.velocity = Vector3.ZERO
	flight.throttle = 0.0
	if safe:
		assist.cancel()
		assist.landed = true
		assist.normal = ground.normal.normalized()
		assist.target = ground.point + assist.normal * Landing.CLEARANCE
		flight.position = assist.target
		_level_for_landing(0.0, true)
		status_message = "Landed · increase throttle or lift to take off"
	else:
		flight.position = last_safe
		assist.cancel()
		crashed = true
		status_message = "Crash · restart flight"
		if is_instance_valid(crash_panel):
			crash_panel.visible = true
	craft.position = flight.position

func _keep_above_surface() -> void:
	var ground: Dictionary = _ground_at(flight.position)
	if not ground.valid:
		return
	var normal: Vector3 = ground.normal
	if normal.length_squared() < 0.5:
		# Degenerate pole triangles cannot establish a trustworthy contact.
		flight.velocity = Vector3.ZERO
		flight.throttle = 0.0
		status_message = "Terrain contact unavailable"
		return
	var distance: float = (flight.position - ground.point).dot(normal)
	if distance < Landing.CLEARANCE:
		flight.position += normal * (Landing.CLEARANCE - distance)
		if flight.velocity.dot(normal) < 0.0:
			flight.velocity -= normal * flight.velocity.dot(normal)
		craft.position = flight.position

func _unhandled_key_input(event: InputEvent) -> void:
	super._unhandled_key_input(event)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_L:
			_request_landing()
		elif event.physical_keycode == KEY_ESCAPE:
			_return_to_menu()

func _reset_flight() -> void:
	crashed = false
	if is_instance_valid(crash_panel):
		crash_panel.visible = false
	if stream != null:
		_rebase_to(spawn_lat, spawn_lon, spawn_height)
	super._reset_flight()
	assist.cancel()
	status_message = "L / B: land assist"

# Restore the geographic frame first so the craft never needs a giant
# planet-centered Vector3. The stored velocity and attitude are local to it.
func _restore_flight(saved: Dictionary) -> void:
	_rebase_to(saved.latitude, saved.longitude, saved.height)
	flight.position = Vector3.ZERO
	flight.orientation = saved.orientation
	flight.velocity = saved.velocity
	flight.throttle = saved.throttle
	craft.position = flight.position
	craft.quaternion = flight.orientation
	_update_world()

func _save_flight() -> Dictionary:
	if selected_slot.is_empty():
		return {"ok": true} # Legacy un-slotted sandbox does not persist flight.
	var geo: Dictionary = Geo.from_local(flight.position, origin_lat, origin_lon, origin_height)
	if not geo.ok:
		return {"ok": false, "error": "Cannot determine flight location"}
	var rotation: Basis = Geo.frame_rotation(origin_lat, origin_lon, geo.latitude, geo.longitude)
	var state := {
		"latitude": geo.latitude, "longitude": geo.longitude, "height": geo.height,
		"velocity": rotation * flight.velocity,
		"orientation": (rotation.get_rotation_quaternion() * flight.orientation).normalized(),
		"throttle": flight.throttle
	}
	return WorldSlots.new().save_flight(selected_slot, state)

func _return_to_menu() -> void:
	if crashed:
		status_message = "Restart flight before saving"
		return
	var result: Dictionary = _save_flight()
	if not result.ok:
		status_message = "Save failed: " + str(result.error)
		return
	get_tree().change_scene_to_file("res://world_test_menu.tscn")

func _build_world_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	crash_panel = PanelContainer.new()
	crash_panel.set_anchors_preset(Control.PRESET_CENTER)
	crash_panel.offset_left = -180
	crash_panel.offset_top = -80
	crash_panel.offset_right = 180
	crash_panel.offset_bottom = 80
	crash_panel.visible = false
	layer.add_child(crash_panel)
	var crash_contents := VBoxContainer.new()
	crash_panel.add_child(crash_contents)
	var crash_label := Label.new()
	crash_label.text = "CRASHED"
	crash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crash_label.add_theme_font_size_override("font_size", 30)
	crash_contents.add_child(crash_label)
	var restart := Button.new()
	restart.text = "RESTART FLIGHT"
	restart.custom_minimum_size = Vector2(300, 55)
	restart.pressed.connect(_reset_flight)
	crash_contents.add_child(restart)
	var menu_button := Button.new()
	menu_button.text = "SAVE & EXIT"
	menu_button.position = Vector2(1040, 76 if _touch_enabled() else 16)
	menu_button.custom_minimum_size = Vector2(170, 52)
	menu_button.pressed.connect(_return_to_menu)
	layer.add_child(menu_button)
	if not _touch_enabled():
		return
	var button := Button.new()
	button.text = "LAND / CANCEL"
	button.position = Vector2(1040, 16)
	button.custom_minimum_size = Vector2(170, 52)
	button.pressed.connect(_request_landing)
	layer.add_child(button)
