extends Node3D
## Opt-in experimental streaming manager. Not attached to the gameplay scene.
## Caller supplies aircraft geography and an origin, and must rebase as needed.
const Tiles = preload("res://scripts/terrain_tiles.gd")
const Geo = preload("res://scripts/planet_coordinates.gd")
const TileMesh = preload("res://scripts/terrain_mesh.gd")
const FadeShader = preload("res://shaders/terrain_stream_fade.gdshader")
var origin_lat := 0.0
var origin_lon := 0.0
var origin_height := 0.0
var loaded := {}
# Retired tiles no longer count as collision-ready but remain visible until
# their fade completes. A replan can revive them without a visual jump.
var retiring := {}
var visuals := {}
var fade_materials := {}
const FADE_SECONDS := 1.0
var pending: Array[Vector2i] = []
var _desired := {}
var material: Material
var terrain = null
var active_job = null
var active_key := Vector2i(-1, -1)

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
	for instance in loaded.values() + retiring.values():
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
	if active_job != null and not _desired.has(active_key):
		active_job = null
		active_key = Vector2i(-1, -1)
	for key in loaded.keys():
		if not _desired.has(key):
			retiring[key] = loaded[key]
			loaded.erase(key)
	for key in desired:
		if retiring.has(key):
			loaded[key] = retiring[key]
			retiring.erase(key)
	pending.clear()
	for key in desired:
		if not loaded.has(key) and (active_job == null or key != active_key):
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
		add_child(instance)
		_register_tile(key, instance)
		built += 1
	return built

# Incremental CPU work is performed on the main thread in bounded row
# batches. A frame budget and final mesh upload still need device profiling.
func build_incremental(row_budget: int = 8) -> int:
	if row_budget <= 0:
		return 0
	if active_job == null:
		while not pending.is_empty():
			var key: Vector2i = pending.pop_front()
			if _desired.has(key) and not loaded.has(key):
				active_key = key
				active_job = TileMesh.BuildJob.new(key, origin_lat, origin_lon, origin_height, terrain)
				break
	if active_job == null or not active_job.advance(row_budget):
		return 0
	var instance := MeshInstance3D.new()
	instance.mesh = active_job.result
	# If a frame rebase occurred mid-build, bring its original-frame vertices
	# into the current frame without discarding completed work.
	instance.basis = Geo.frame_rotation(active_job.origin_lat, active_job.origin_lon, origin_lat, origin_lon)
	instance.position = Geo.to_local(active_job.origin_lat, active_job.origin_lon, active_job.origin_height, origin_lat, origin_lon, origin_height)
	add_child(instance)
	_register_tile(active_key, instance)
	active_job = null
	active_key = Vector2i(-1, -1)
	return 1

# Give each tile a separate opacity without changing the shared biome shader.
func _register_tile(key: Vector2i, instance: MeshInstance3D) -> void:
	var local_material: Material = material.duplicate() if material != null else StandardMaterial3D.new()
	if local_material is ShaderMaterial:
		local_material.shader = FadeShader
		local_material.set_shader_parameter("stream_fade", 0.0)
	elif local_material is BaseMaterial3D:
		local_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var color: Color = local_material.albedo_color
		color.a = 0.0
		local_material.albedo_color = color
	instance.material_override = local_material
	loaded[key] = instance
	visuals[key] = 0.0
	fade_materials[key] = local_material

func advance_fades(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	for key in visuals.keys():
		var target := 1.0 if loaded.has(key) else 0.0
		var alpha: float = move_toward(visuals[key], target, delta / FADE_SECONDS)
		visuals[key] = alpha
		var node: MeshInstance3D = loaded[key] if loaded.has(key) else retiring[key]
		var local_material: Material = fade_materials[key]
		# Fully visible terrain goes back to the original opaque material so
		# it writes depth normally; use the fade material only in transition.
		node.material_override = material if alpha >= 1.0 else local_material
		if local_material is ShaderMaterial:
			local_material.set_shader_parameter("stream_fade", alpha)
		elif local_material is BaseMaterial3D:
			var color: Color = local_material.albedo_color
			color.a = alpha
			local_material.albedo_color = color
		if target == 0.0 and alpha <= 0.0:
			node.queue_free()
			retiring.erase(key)
			visuals.erase(key)
			fade_materials.erase(key)

func _clear_tiles() -> void:
	for instance in loaded.values() + retiring.values():
		instance.queue_free()
	loaded.clear()
	retiring.clear()
	visuals.clear()
	fade_materials.clear()
	pending.clear()
	_desired.clear()
	active_job = null
	active_key = Vector2i(-1, -1)
