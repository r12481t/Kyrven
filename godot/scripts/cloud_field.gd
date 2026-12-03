extends Node3D
## Prototype streaming placement for the original six faceted cloud meshes.
## Fixed geographic cells and seeds are independent of settlement seed.
## Mesh appearance is reused, not redesigned. Pole coverage and performance
## still need device testing.
const Geo = preload("res://scripts/planet_coordinates.gd")
const MODELS = [preload("res://assets/cloud-101.glb"), preload("res://assets/cloud-202.glb"), preload("res://assets/cloud-303.glb"), preload("res://assets/cloud-404.glb"), preload("res://assets/cloud-505.glb"), preload("res://assets/cloud-606.glb")]
const LAT_ROWS := 90000
const LON_COLUMNS := 180000
const CLOUDS_PER_CELL := 4
var origin_lat := 0.0
var origin_lon := 0.0
var origin_height := 0.0
var terrain = null
var last_cell := Vector2i(-1, -1)
var batches: Array[MultiMesh] = []

func _ready() -> void:
	for model in MODELS:
		var instance: Node = model.instantiate()
		var mesh_node := _find_mesh(instance)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		if mesh_node != null:
			batch.mesh = mesh_node.mesh
		instance.free()
		var display := MultiMeshInstance3D.new()
		display.multimesh = batch
		add_child(display)
		batches.append(batch)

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
	last_cell = Vector2i(-1, -1)

static func cell_for(latitude: float, longitude: float) -> Vector2i:
	var x := posmod(floori((fposmod(longitude + PI, TAU) / TAU) * LON_COLUMNS), LON_COLUMNS)
	var y := clampi(floori((clampf(latitude, -PI / 2.0, PI / 2.0) + PI / 2.0) / PI * LAT_ROWS), 0, LAT_ROWS - 1)
	return Vector2i(x, y)

static func specifications(latitude: float, longitude: float) -> Array[Dictionary]:
	var center := cell_for(latitude, longitude)
	var specs: Array[Dictionary] = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var row := center.y + dy
			var col := center.x + dx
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
				specs.append({"latitude": lat, "longitude": lon, "model": rng.randi_range(0, MODELS.size() - 1), "height": rng.randf_range(70.0, 170.0), "angle": rng.randf_range(0.0, TAU), "size": rng.randf_range(3.2, 8.4)})
	return specs

func update_field(latitude: float, longitude: float) -> void:
	var cell := cell_for(latitude, longitude)
	if cell == last_cell or batches.size() != MODELS.size():
		return
	last_cell = cell
	var transforms: Array = []
	for i in MODELS.size():
		transforms.append([])
	for spec in specifications(latitude, longitude):
		var land_height: float = terrain.height(spec.latitude, spec.longitude) if terrain != null else 0.0
		var p: Vector3 = Geo.to_local(spec.latitude, spec.longitude, land_height + spec.height, origin_lat, origin_lon, origin_height)
		var basis: Basis = Geo.frame_rotation(spec.latitude, spec.longitude, origin_lat, origin_lon) * Basis(Vector3.UP, spec.angle)
		basis = basis * Basis(Vector3(spec.size * 1.4, 0, 0), Vector3(0, spec.size * 0.65, 0), Vector3(0, 0, spec.size * 1.15))
		transforms[spec.model].append(Transform3D(basis, p))
	for i in batches.size():
		batches[i].instance_count = transforms[i].size()
		for index in transforms[i].size():
			batches[i].set_instance_transform(index, transforms[i][index])
