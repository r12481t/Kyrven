extends SceneTree
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	OS.set_environment("KYRVEN_MAP_PROTOTYPE", "1")
	OS.set_environment("KYRVEN_WORLD_SLOT", "ci_map_sandbox")
	var slot_path := ProjectSettings.globalize_path("user://world_slots/ci_map_sandbox.cfg")
	DirAccess.remove_absolute(slot_path)
	var test_store = load("res://scripts/world_slots.gd").new()
	_check(test_store.create("ci_map_sandbox", 1234).ok, "fixed test slot created")
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	_check(scene.terrain != null, "map sampler attached")
	var start_us := Time.get_ticks_usec()
	var max_step_us := 0
	for i in 200:
		var step_start := Time.get_ticks_usec()
		scene._update_world()
		max_step_us = maxi(max_step_us, Time.get_ticks_usec() - step_start)
	scene._advance_stream_visuals(1.1)
	var elapsed_ms := float(Time.get_ticks_usec() - start_us) / 1000.0
	print("::notice::Sandbox streaming on CI: %.1f ms total, %.1f ms longest step (not a mobile performance result)" % [elapsed_ms, float(max_step_us) / 1000.0])
	_check(scene.stream.pending.is_empty() and scene.stream.active_job == null and scene.stream.loaded.size() >= 9, "nearby terrain tiles load")
	# Find a real clear mapped surface meeting the manual 5-degree limit;
	# the former fixed test point can be steeper than the permitted touchdown.
	var suitable_ground: Dictionary = {}
	for x in range(-600, 601, 100):
		for z in range(-600, 601, 100):
			var candidate: Dictionary = scene._ground_at(Vector3(x, -180, z))
			if candidate.get("valid", false) and candidate.get("land", false) and candidate.normal.dot(candidate.up) >= cos(deg_to_rad(5.0)) and scene._manual_site_clear(candidate):
				suitable_ground = candidate
				break
		if not suitable_ground.is_empty():
			break
	_check(not suitable_ground.is_empty(), "found clear, gentle mapped landing site")
	if not suitable_ground.is_empty():
		scene.flight.position = suitable_ground.point + suitable_ground.normal * 16.0
		scene.flight.velocity = Vector3.ZERO
		scene._request_landing()
		_check(scene.assist.active, "landing starts on the mapped test site: " + scene.status_message)
		for i in 300:
			scene._physics_process(0.1)
			if scene.assist.landed or scene.crashed:
				break
		_check(scene.assist.landed, "landing completes on mapped terrain: status=%s active=%s pos=%s" % [scene.status_message, scene.assist.active, scene.flight.position])
		if scene.assist.landed:
			var landed_ground: Dictionary = scene._ground_at(scene.flight.position)
			var clearance: float = (scene.flight.position - landed_ground.point).dot(landed_ground.normal)
			_check(absf(clearance - 6.0) < 0.1, "landed craft clears mapped surface")
	scene._reset_flight()
	for i in 200:
		scene._update_world()
	scene._advance_stream_visuals(1.1)
	_check((scene.craft.get_child(0) as Camera3D).far >= 20000.0, "camera reaches nearby terrain tiles")
	var slot_seed: int = scene.world_seed
	var slots = load("res://scripts/world_slots.gd").new()
	_check(slots.load_slot("ci_map_sandbox").seed == slot_seed, "sandbox uses persisted slot seed")
	_check(scene._ground_at(Vector3.ZERO).valid, "test spawn is on mapped land")
	_check("cloud drawing hidden" in scene.execute_debug_command("clouds hide").to_lower() and not scene.cloud_field.visible, "cloud render isolation command hides draws")
	_check("cpu" in scene.execute_debug_command("clouds stats").to_lower(), "cloud diagnostics identify CPU rather than GPU time")
	_check("restored" in scene.execute_debug_command("clouds show").to_lower() and scene.cloud_field.visible, "cloud render isolation command restores draws")
	_check(scene.cloud_field != null and scene.cloud_field.batches.size() == 3, "three faceted cloud detail tiers are streamed")
	for tier in range(3):
		var cloud_count := 0
		for batch in scene.cloud_field.batches[tier]:
			_check(batch.mesh != null, "cloud tier mesh available")
			cloud_count += batch.instance_count
		# Departing clouds stay alive briefly for their fade-out after a rebase.
		_check(cloud_count > 0 if tier == 0 else cloud_count == 0, "fixed cloud field uses one consistent detail tier")
	_check(scene._sample_settlement_terrain(0.0, deg_to_rad(170.0)).land == false, "settlement sites reject ocean")
	_check(scene._sample_settlement_terrain(scene.origin_lat, scene.origin_lon).land, "mapped spawn supports terrain site sampling")
	var site_lat: float = scene.origin_lat
	var site_lon: float = scene.origin_lon
	var original_site: Dictionary = scene._sample_settlement_terrain(site_lat, site_lon)
	scene.origin_lat += deg_to_rad(0.01)
	scene.origin_lon += deg_to_rad(0.01)
	var reframed_site: Dictionary = scene._sample_settlement_terrain(site_lat, site_lon)
	scene.origin_lat = site_lat
	scene.origin_lon = site_lon
	_check(original_site == reframed_site, "site suitability is independent of render origin")
	_check(absf(scene._ground_at(Vector3.ZERO).point.y + 200.0) < 0.1, "terrain height matches spawn")
	var ground: Dictionary = scene._ground_at(Vector3.ZERO)
	_check(ground.normal.dot(ground.up) > 0.5, "surface normal faces outward")
	var key: Vector2i = scene.stream.loaded.keys()[0]
	for item in scene.buildings.get(key, []):
		item.node.queue_free()
	scene.buildings.erase(key)
	scene.world_generator_version = 3
	var generated := false
	for candidate_seed in 100:
		scene.world_seed = candidate_seed
		scene._build_settlement(key)
		if not scene.buildings[key].is_empty():
			generated = true
			break
		scene.buildings.erase(key)
	_check(generated, "mapped land can create a settlement")
	if generated:
		var original: Array[Vector3] = []
		for item in scene.buildings[key]:
			original.append(item.base)
			_check(item.node.get_child_count() >= 1 and item.height > 0.0, "generated building has geometry and collision height")
			item.node.queue_free()
		scene.buildings.erase(key)
		scene._build_settlement(key)
		var regenerated: Array[Vector3] = []
		for item in scene.buildings[key]:
			regenerated.append(item.base)
		_check(original == regenerated, "same slot seed reproduces settlement geometry")
		var identities: Array[Dictionary] = []
		for item in scene.buildings[key]:
			identities.append({"latitude": item.latitude, "longitude": item.longitude, "height": item.height, "variant": item.variant})
		scene.flight.position = Vector3(100000, 0, 0)
		scene._update_world()
		_check(not scene.buildings.has(key), "distant settlement unloads")
		scene.flight.position = Vector3.ZERO
		for i in 200:
			scene._update_world()
		_check(scene.buildings.has(key), "settlement reloads when returning")
		if scene.buildings.has(key):
			var revisited: Array[Dictionary] = []
			for item in scene.buildings[key]:
				revisited.append({"latitude": item.latitude, "longitude": item.longitude, "height": item.height, "variant": item.variant})
			_check(identities == revisited, "backtracking preserves seeded settlement identity")
	var tile = scene.stream.loaded.values()[0]
	var arrays: Array = tile.mesh.surface_get_arrays(0)
	_check(arrays[Mesh.ARRAY_VERTEX].size() > 0, "mapped terrain mesh generated")
	_check(arrays[Mesh.ARRAY_TEX_UV].size() == arrays[Mesh.ARRAY_VERTEX].size(), "terrain has fixed geographic material coordinates")
	var MeshBuilder = load("res://scripts/terrain_mesh.gd")
	var Tiles = load("res://scripts/terrain_tiles.gd")
	var tile_key: Vector2i = scene.stream.loaded.keys()[0]
	var grid: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var subdivisions: int = MeshBuilder.SUBDIVISIONS
	var stride := subdivisions + 1
	var ix := 10
	var iy := 10
	var latitude: float = -PI / 2.0 + PI * (float(tile_key.y) + (float(iy) + 0.25) / subdivisions) / Tiles.LAT_ROWS
	var longitude: float = -PI + TAU * (float(tile_key.x) + (float(ix) + 0.25) / subdivisions) / Tiles.LON_COLUMNS
	var expected: Vector3 = grid[iy * stride + ix] * 0.5 + grid[(iy + 1) * stride + ix] * 0.25 + grid[iy * stride + ix + 1] * 0.25
	var sampled: Dictionary = MeshBuilder.sample_surface(latitude, longitude, scene.origin_lat, scene.origin_lon, scene.origin_height, scene.terrain)
	_check(sampled.point.distance_to(expected) < 0.02, "ground collision query matches rendered triangle")
	scene.queue_free()
	OS.unset_environment("KYRVEN_MAP_PROTOTYPE")
	OS.unset_environment("KYRVEN_WORLD_SLOT")
	DirAccess.remove_absolute(slot_path)
	if not failed:
		print("Mapped sandbox tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
