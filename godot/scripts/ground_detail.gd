extends Node3D
## Cosmetic, fixed-geography ground-scale cues. These have no collision and do
## not affect landing, terrain, campaign zones, or settlement seeds.
const Geo = preload("res://scripts/planet_coordinates.gd")
const CELL_RADIANS := 45.0 / Geo.RADIUS_METERS
const GRID_RADIUS := 3
const SAMPLES_PER_CELL := 3
var origin_lat := 0.0
var origin_lon := 0.0
var origin_height := 0.0
var terrain = null
var sample_ground: Callable
var last_cell := Vector2i(-1, -1)
var batches: Array[MultiMesh] = []
const FADE_SECONDS := 1.0
var instances := {}

func _ready() -> void:
	for kind in range(2):
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = 7
		mesh.rings = 3
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 1.0
		mesh.material = material
		batch.mesh = mesh
		var display := MultiMeshInstance3D.new()
		display.multimesh = batch
		display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(display)
		batches.append(batch)

func set_origin(latitude: float, longitude: float, height: float) -> void:
	origin_lat = latitude
	origin_lon = longitude
	origin_height = height
	last_cell = Vector2i(-1, -1)

static func cell_for(latitude: float, longitude: float) -> Vector2i:
	return Vector2i(floori((Geo.wrap_longitude(longitude) + PI) / CELL_RADIANS), floori((latitude + PI / 2.0) / CELL_RADIANS))

static func candidates(latitude: float, longitude: float) -> Array[Dictionary]:
	var center := cell_for(latitude, longitude)
	var out: Array[Dictionary] = []
	for dy in range(-GRID_RADIUS, GRID_RADIUS + 1):
		for dx in range(-GRID_RADIUS, GRID_RADIUS + 1):
			var col := center.x + dx
			var row := center.y + dy
			var rng := RandomNumberGenerator.new()
			rng.seed = 19319 ^ (col * 73856093) ^ (row * 19349663)
			for index in SAMPLES_PER_CELL:
				var lat := -PI / 2.0 + (float(row) + rng.randf()) * CELL_RADIANS
				var lon := -PI + (float(col) + rng.randf()) * CELL_RADIANS
				# Prototype coverage stops at the pole instead of inventing a
				# polar distribution. Longitudes are wrapped for ground queries.
				if absf(lat) >= PI / 2.0:
					continue
				out.append({"id": "%d:%d:%d" % [col, row, index], "latitude": lat, "longitude": Geo.wrap_longitude(lon), "kind": rng.randi_range(0, 1), "size": rng.randf_range(0.8, 2.8), "angle": rng.randf_range(0.0, TAU)})
	return out

func update_field(latitude: float, longitude: float) -> void:
	if terrain == null or not sample_ground.is_valid() or batches.size() != 2:
		return
	var cell := cell_for(latitude, longitude)
	if cell == last_cell:
		return
	last_cell = cell
	for record in instances.values():
		record.target = 0.0
	for spec in candidates(latitude, longitude):
		if not terrain.is_land(spec.latitude, spec.longitude):
			continue
		var ground: Dictionary = sample_ground.call(spec.latitude, spec.longitude)
		if not ground.get("valid", false):
			continue
		var normal: Vector3 = ground.normal
		var up: Vector3 = ground.up
		if normal.dot(up) < 0.8:
			continue
		var base_color: Color = terrain.color(spec.latitude, spec.longitude)
		var kind: int = spec.kind
		if kind == 1 and (base_color.g < base_color.r * 1.03 or base_color.b > 0.38):
			kind = 0
		var frame: Basis = Geo.frame_rotation(spec.latitude, spec.longitude, origin_lat, origin_lon) * Basis(Vector3.UP, spec.angle)
		var size: float = spec.size
		var scale := Vector3(size, size * (0.45 if kind == 0 else 0.85), size * 0.8)
		var basis: Basis = frame * Basis(Vector3(scale.x, 0, 0), Vector3(0, scale.y, 0), Vector3(0, 0, scale.z))
		var transform := Transform3D(basis, ground.point + up * (scale.y * 0.35))
		var tint := base_color.lerp(Color(0.48, 0.46, 0.40), 0.52) if kind == 0 else base_color.lerp(Color(0.13, 0.22, 0.10), 0.55)
		if not instances.has(spec.id):
			instances[spec.id] = {"alpha": 0.0, "target": 1.0}
		var record: Dictionary = instances[spec.id]
		record.target = 1.0
		record.kind = kind
		record.transform = transform
		record.tint = tint
		record.spec = spec
	# Retiring detail still needs its transform rebased if the origin changed.
	# Store geographic data so it can be recomputed without changing its alpha.
	for record in instances.values():
		if record.target == 0.0 and record.has("spec"):
			var spec: Dictionary = record.spec
			var ground: Dictionary = sample_ground.call(spec.latitude, spec.longitude)
			if ground.get("valid", false):
				var frame: Basis = Geo.frame_rotation(spec.latitude, spec.longitude, origin_lat, origin_lon) * Basis(Vector3.UP, spec.angle)
				var size: float = spec.size
				var scale := Vector3(size, size * (0.45 if record.kind == 0 else 0.85), size * 0.8)
				record.transform = Transform3D(frame * Basis(Vector3(scale.x, 0, 0), Vector3(0, scale.y, 0), Vector3(0, 0, scale.z)), ground.point + ground.up * (scale.y * 0.35))
	_rebuild()

func _rebuild() -> void:
	var groups := [[], []]
	for record in instances.values():
		groups[record.kind].append(record)
	for kind in range(2):
		var batch := batches[kind]
		batch.instance_count = groups[kind].size()
		for i in groups[kind].size():
			var record: Dictionary = groups[kind][i]
			record.index = i
			batch.set_instance_transform(i, record.transform)
			var color: Color = record.tint
			color.a = record.alpha
			batch.set_instance_color(i, color)

func advance_fades(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta) or batches.size() != 2:
		return
	var expired := []
	for key in instances:
		var record: Dictionary = instances[key]
		var alpha: float = move_toward(record.alpha, record.target, delta / FADE_SECONDS)
		if not is_equal_approx(alpha, record.alpha):
			record.alpha = alpha
			var color: Color = record.tint
			color.a = alpha
			batches[record.kind].set_instance_color(record.index, color)
		if record.target == 0.0 and alpha <= 0.0:
			expired.append(key)
	if not expired.is_empty():
		for key in expired:
			instances.erase(key)
		_rebuild()
