extends Node3D
## Cosmetic, fixed-geography ground-scale cues. These have no collision and do
## not affect landing, terrain, campaign zones, or settlement seeds.
const Geo = preload("res://scripts/planet_coordinates.gd")
const CELL_RADIANS := 35.0 / Geo.RADIUS_METERS
const GRID_RADIUS := 2
const SAMPLES_PER_CELL := 3
var origin_lat := 0.0
var origin_lon := 0.0
var origin_height := 0.0
var terrain = null
var sample_ground: Callable
var last_cell := Vector2i(-1, -1)
var batches: Array[MultiMesh] = []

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
				out.append({"latitude": lat, "longitude": Geo.wrap_longitude(lon), "kind": rng.randi_range(0, 1), "size": rng.randf_range(0.8, 2.8), "angle": rng.randf_range(0.0, TAU)})
	return out

func update_field(latitude: float, longitude: float) -> void:
	if terrain == null or not sample_ground.is_valid() or batches.size() != 2:
		return
	var cell := cell_for(latitude, longitude)
	if cell == last_cell:
		return
	last_cell = cell
	var transforms := [[], []]
	var colors := [[], []]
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
		# Vegetation is restricted to the draft green biome; other regions
		# keep rock cues instead. This is visual only, not an ecosystem.
		if kind == 1 and (base_color.g < base_color.r * 1.03 or base_color.b > 0.38):
			kind = 0
		var frame: Basis = Geo.frame_rotation(spec.latitude, spec.longitude, origin_lat, origin_lon) * Basis(Vector3.UP, spec.angle)
		var size: float = spec.size
		var scale := Vector3(size, size * (0.45 if kind == 0 else 0.85), size * 0.8)
		var basis: Basis = frame * Basis(Vector3(scale.x, 0, 0), Vector3(0, scale.y, 0), Vector3(0, 0, scale.z))
		transforms[kind].append(Transform3D(basis, ground.point + up * (scale.y * 0.35)))
		var tint := base_color.lerp(Color(0.48, 0.46, 0.40), 0.52) if kind == 0 else base_color.lerp(Color(0.13, 0.22, 0.10), 0.55)
		colors[kind].append(tint)
	for kind in range(2):
		var batch := batches[kind]
		batch.instance_count = transforms[kind].size()
		for i in transforms[kind].size():
			batch.set_instance_transform(i, transforms[kind][i])
			batch.set_instance_color(i, colors[kind][i])
