extends Node3D
## Fixed geographic cloud positions streamed only at a safe horizontal distance.
## Clouds retain the same mesh and position as the aircraft approaches.
## Radius, density and mobile frame time are experimental.
const Geo = preload("res://scripts/planet_coordinates.gd")
const MODELS = [preload("res://assets/cloud-101.glb"), preload("res://assets/cloud-202.glb"), preload("res://assets/cloud-303.glb"), preload("res://assets/cloud-404.glb"), preload("res://assets/cloud-505.glb"), preload("res://assets/cloud-606.glb")]
const MID_MODELS = [preload("res://assets/cloud-101-mid.glb"), preload("res://assets/cloud-202-mid.glb"), preload("res://assets/cloud-303-mid.glb"), preload("res://assets/cloud-404-mid.glb"), preload("res://assets/cloud-505-mid.glb"), preload("res://assets/cloud-606-mid.glb")]
const FAR_MODELS = [preload("res://assets/cloud-101-far.glb"), preload("res://assets/cloud-202-far.glb"), preload("res://assets/cloud-303-far.glb"), preload("res://assets/cloud-404-far.glb"), preload("res://assets/cloud-505-far.glb"), preload("res://assets/cloud-606-far.glb")]
const LAT_ROWS := 90000
const LON_COLUMNS := 180000
# One faceted cluster in each of three altitude bands per cell.
# Placement and terrain are fixed, independent of the settlement seed.
const CLOUDS_PER_CELL := 3
const NEAR_RADIUS := 3
const LAYER_BASES := [900.0, 2200.0, 4200.0]
# Approx. 0.7, 4.5 and 20 km at the equator, before horizon clipping.
const STEPS := [1, 4, 12]
const RADII := [1, 20, 96]
const INNER := [-1, 4, 24]
var origin_lat := 0.0
var origin_lon := 0.0
var origin_height := 0.0
var terrain = null
var last_cells: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1)]
var batches: Array = []
# Keep departing instances alive until their fade finishes, including through
# replans and rebases. Updating alpha does not change their geographic shape.
const FADE_SECONDS := 1.25
# Measured horizontally along the surface, not by altitude: clouds cannot
# suddenly appear overhead. The margin accommodates their mesh extent and
# flight during the fade, even at the debug speed limit.
const LOAD_MIN_DISTANCE := 3500.0
const LOAD_MAX_DISTANCE := 9000.0
const UNLOAD_DISTANCE := 12000.0
const STREAM_STEP := 4
const STREAM_RADIUS := 48
var instances: Array = [{}, {}, {}]
var fading: Array = [{}, {}, {}]
var initial_field_created := false
# CPU-side diagnostics, not GPU timings. Candidate planning only changes
# when the aligned geographic grid changes; there is no camera-relative spawn.
var candidate_scans := 0
var rebuild_count := 0
var last_update_usec := 0
var max_update_usec := 0

func _ready() -> void:
	for models in [MODELS, MID_MODELS, FAR_MODELS]:
		var tier: Array[MultiMesh] = []
		for model in models:
			var instance: Node = model.instantiate()
			var mesh_node := _find_mesh(instance)
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = true
			if mesh_node != null:
				batch.mesh = mesh_node.mesh
			# A conservative box prevents whole batches dropping in and out
			# when rotating the camera across large geographic instances.
			batch.custom_aabb = AABB(Vector3(-40000, -15000, -40000), Vector3(80000, 30000, 80000))
			instance.free()
			var display := MultiMeshInstance3D.new()
			display.multimesh = batch
			if batch.mesh != null:
				var source_material := batch.mesh.surface_get_material(0)
				if source_material is BaseMaterial3D:
					var faded_material: BaseMaterial3D = source_material.duplicate()
					# Alpha hash keeps depth testing/writes while transitioning,
					# avoiding transparent cloud batches drawing through each other.
					faded_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
					faded_material.vertex_color_use_as_albedo = true
					# Soften the faceted shell around the camera instead of clipping
					# straight through giant opaque polygons; not volumetric fog.
					faded_material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
					faded_material.distance_fade_min_distance = 20.0
					faded_material.distance_fade_max_distance = 100.0
					display.material_override = faded_material
			display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(display)
			tier.append(batch)
		batches.append(tier)

func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found := _find_mesh(child)
		if found != null:
			return found
	return null

func set_origin(latitude: float, longitude: float, height: float) -> void:
	origin_lat = latitude
	origin_lon = longitude
	origin_height = height
	# Rebasing changes only render coordinates, never cloud placement or alpha.
	if batches.size() == 3:
		for tier in range(3):
			_rebuild_tier(tier)

static func cell_for(latitude: float, longitude: float) -> Vector2i:
	var x := posmod(floori((fposmod(longitude + PI, TAU) / TAU) * LON_COLUMNS), LON_COLUMNS)
	var y := clampi(floori((clampf(latitude, -PI / 2.0, PI / 2.0) + PI / 2.0) / PI * LAT_ROWS), 0, LAT_ROWS - 1)
	return Vector2i(x, y)

static func _append_cell(specs: Array[Dictionary], col: int, row: int) -> void:
	if row < 0:
		row = -row - 1
		col += LON_COLUMNS / 2
	elif row >= LAT_ROWS:
		row = 2 * LAT_ROWS - row - 1
		col += LON_COLUMNS / 2
	col = posmod(col, LON_COLUMNS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 60391 ^ (col * 73856093) ^ (row * 19349663)
	for n in CLOUDS_PER_CELL:
		var lat := -PI / 2.0 + PI * (float(row) + rng.randf()) / float(LAT_ROWS)
		var lon := -PI + TAU * (float(col) + rng.randf()) / float(LON_COLUMNS)
		specs.append({"id": "%d:%d:%d" % [col, row, n], "latitude": lat, "longitude": lon, "model": rng.randi_range(0, MODELS.size() - 1), "height": LAYER_BASES[n] + rng.randf_range(-180.0, 180.0), "angle": rng.randf_range(0.0, TAU), "size": rng.randf_range(60.0, 145.0)})

static func specifications(latitude: float, longitude: float) -> Array[Dictionary]:
	var center := cell_for(latitude, longitude)
	var specs: Array[Dictionary] = []
	for dy in range(-NEAR_RADIUS, NEAR_RADIUS + 1):
		for dx in range(-NEAR_RADIUS, NEAR_RADIUS + 1):
			_append_cell(specs, center.x + dx, center.y + dy)
	return specs

# Aligned coarse grids keep distant geographic placements stable as the craft
# moves. They deliberately sample fewer clouds than the near tier.
static func tier_center(cell: Vector2i, tier: int) -> Vector2i:
	var step: int = STEPS[tier]
	return Vector2i(floori(float(cell.x) / step) * step, floori(float(cell.y) / step) * step)

static func distant_specifications(center: Vector2i, tier: int) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	var step: int = STEPS[tier]
	var radius: int = RADII[tier]
	var inner: int = INNER[tier]
	for dy in range(-radius, radius + 1, step):
		for dx in range(-radius, radius + 1, step):
			if maxi(absi(dx), absi(dy)) <= inner:
				continue
			_append_cell(specs, center.x + dx, center.y + dy)
	return specs

# Great-circle distance is stable across the dateline and near the poles.
static func horizontal_distance(lat_a: float, lon_a: float, lat_b: float, lon_b: float) -> float:
	var h := pow(sin((lat_b - lat_a) * 0.5), 2) + cos(lat_a) * cos(lat_b) * pow(sin(Geo.wrap_longitude(lon_b - lon_a) * 0.5), 2)
	return 2.0 * Geo.RADIUS_METERS * asin(sqrt(clampf(h, 0.0, 1.0)))

func update_field(latitude: float, longitude: float) -> void:
	if batches.size() != 3:
		return
	var cell := cell_for(latitude, longitude)
	if cell == last_cells[0]:
		return
	last_cells[0] = cell
	var started := Time.get_ticks_usec()
	var changed := false
	# One consistent mesh per cloud, rather than separate near/mid/far
	# samples that previously appeared or changed shape above the aircraft.
	var records: Dictionary = instances[0]
	var pending: Dictionary = fading[0]
	# Initial field is allowed nearby and overhead; only later additions must
	# be distant. It is installed fully visible, before the first rendered frame.
	if not initial_field_created:
		for spec in specifications(latitude, longitude):
			records[spec.id] = {"spec": spec, "alpha": 1.0, "target": 1.0, "batch_index": -1}
		initial_field_created = true
		changed = true
	for key in records:
		var record: Dictionary = records[key]
		var spec: Dictionary = record.spec
		var distance := horizontal_distance(latitude, longitude, spec.latitude, spec.longitude)
		record.target = 0.0 if distance > UNLOAD_DISTANCE else 1.0
		if not is_equal_approx(record.alpha, record.target):
			pending[key] = true
		else:
			pending.erase(key)
	var center := tier_center(cell, 1)
	# Reusing an aligned grid avoids regenerating thousands of deterministic
	# candidate records every 200 m. A new cloud still must pass the distance
	# gate using the actual player location when the next grid is examined.
	if center != last_cells[1]:
		last_cells[1] = center
		candidate_scans += 1
		var specs: Array[Dictionary] = []
		for dy in range(-STREAM_RADIUS, STREAM_RADIUS + 1, STREAM_STEP):
			for dx in range(-STREAM_RADIUS, STREAM_RADIUS + 1, STREAM_STEP):
				_append_cell(specs, center.x + dx, center.y + dy)
		for spec in specs:
			var key: String = spec.id
			if records.has(key):
				continue
			var distance := horizontal_distance(latitude, longitude, spec.latitude, spec.longitude)
			if distance < LOAD_MIN_DISTANCE or distance > LOAD_MAX_DISTANCE:
				continue
			records[key] = {"spec": spec, "alpha": 0.0, "target": 1.0, "batch_index": -1}
			pending[key] = true
			changed = true
	if changed:
		_rebuild_tier(0)
	last_update_usec = Time.get_ticks_usec() - started
	max_update_usec = maxi(max_update_usec, last_update_usec)

func _rebuild_tier(tier: int) -> void:
	rebuild_count += 1
	var by_model: Array = []
	for i in MODELS.size():
		by_model.append([])
	for record in instances[tier].values():
		by_model[record.spec.model].append(record)
	for i in MODELS.size():
		var batch: MultiMesh = batches[tier][i]
		batch.instance_count = by_model[i].size()
		for index in by_model[i].size():
			var record: Dictionary = by_model[i][index]
			var spec: Dictionary = record.spec
			record.batch_index = index
			if not record.has("land_height"):
				record.land_height = terrain.height(spec.latitude, spec.longitude) if terrain != null else 0.0
			var land_height: float = record.land_height
			var p: Vector3 = Geo.to_local(spec.latitude, spec.longitude, land_height + spec.height, origin_lat, origin_lon, origin_height)
			var basis: Basis = Geo.frame_rotation(spec.latitude, spec.longitude, origin_lat, origin_lon) * Basis(Vector3.UP, spec.angle)
			basis = basis * Basis(Vector3(spec.size * 1.4, 0, 0), Vector3(0, spec.size * 0.65, 0), Vector3(0, 0, spec.size * 1.15))
			batch.set_instance_transform(index, Transform3D(basis, p))
			batch.set_instance_color(index, Color(1.0, 1.0, 1.0, record.alpha))

func advance_fades(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta) or batches.size() != 3:
		return
	for tier in range(3):
		var records: Dictionary = instances[tier]
		var pending: Dictionary = fading[tier]
		var finished: Array = []
		var removed := false
		for key in pending:
			var record: Dictionary = records[key]
			var alpha: float = move_toward(record.alpha, record.target, delta / FADE_SECONDS)
			record.alpha = alpha
			var batch: MultiMesh = batches[tier][record.spec.model]
			batch.set_instance_color(record.batch_index, Color(1.0, 1.0, 1.0, alpha))
			if is_equal_approx(alpha, record.target):
				finished.append(key)
				if record.target == 0.0:
					records.erase(key)
					removed = true
		for key in finished:
			pending.erase(key)
		if removed:
			_rebuild_tier(tier)
