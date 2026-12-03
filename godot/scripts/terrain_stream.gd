extends Node3D
## Opt-in experimental streaming manager. Not attached to the gameplay scene.
## Caller supplies aircraft geography and an origin, and must rebase as needed.
const Tiles = preload("res://scripts/terrain_tiles.gd")
const TileMesh = preload("res://scripts/terrain_mesh.gd")
var origin_lat := 0.0
var origin_lon := 0.0
var origin_height := 0.0
var loaded := {}
var pending: Array[Vector2i] = []
var _desired := {}
var material: Material
var terrain = null

func set_origin(latitude: float, longitude: float, height: float = 0.0) -> void:
	origin_lat = latitude
	origin_lon = longitude
	origin_height = height
	_clear_tiles()

# Preserve already loaded geometry during a frame change. Existing meshes are
# kept in their original local vertex frame, with their node transforms rebased;
# new meshes use the new origin. This avoids a visible blank world at every
# rebase. Repeated transforms are still single-precision and require profiling.
func rebase(latitude: float, longitude: float, height: float, rotation: Basis, translation: Vector3) -> void:
	for instance in loaded.values():
		instance.position = rotation * instance.position + translation
		instance.basis = rotation * instance.basis
	origin_lat = latitude
	origin_lon = longitude
	origin_height = height

# The radius is in tiles, not meters. Replans when the aircraft changes tile.
# A caller can invoke this each frame; existing tiles are retained.
func plan(latitude: float, longitude: float, radius: int = 1, additional_centers: Array[Vector2i] = []) -> void:
	var center: Vector2i = Tiles.tile_for(latitude, longitude)
	var desired: Array[Vector2i] = Tiles.neighborhood(center, radius)
	for extra in additional_centers:
		for key in Tiles.neighborhood(extra, radius):
			if not desired.has(key):
				desired.append(key)
	desired.sort_custom(func(a: Vector2i, b: Vector2i):
		var ax := mini(posmod(a.x - center.x, Tiles.LON_COLUMNS), posmod(center.x - a.x, Tiles.LON_COLUMNS))
		var bx := mini(posmod(b.x - center.x, Tiles.LON_COLUMNS), posmod(center.x - b.x, Tiles.LON_COLUMNS))
		var da := ax * ax + (a.y - center.y) * (a.y - center.y)
		var db := bx * bx + (b.y - center.y) * (b.y - center.y)
		return da < db)
	_desired.clear()
	for key in desired:
		_desired[key] = true
	for key in loaded.keys():
		if not _desired.has(key):
			loaded[key].queue_free()
			loaded.erase(key)
	pending.clear()
	for key in desired:
		if not loaded.has(key):
			pending.append(key)

# Bounded count per invocation, not a guaranteed time budget. Mesh creation is
# synchronous; profile on target hardware before connecting this to gameplay.
func build_pending(max_tiles: int = 1) -> int:
	var built := 0
	while not pending.is_empty() and built < maxi(0, max_tiles):
		var key: Vector2i = pending.pop_front()
		if not _desired.has(key) or loaded.has(key):
			continue
		var instance := MeshInstance3D.new()
		instance.mesh = TileMesh.build(key, origin_lat, origin_lon, origin_height, terrain)
		instance.material_override = material
		add_child(instance)
		loaded[key] = instance
		built += 1
	return built

func _clear_tiles() -> void:
	for instance in loaded.values():
		instance.queue_free()
	loaded.clear()
	pending.clear()
	_desired.clear()
