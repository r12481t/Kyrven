extends SceneTree
const Tiles = preload("res://scripts/terrain_tiles.gd")
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	for i in 200:
		scene._update_world()
	_check(not scene._world_ready_at(Vector3.ZERO), "invisible new ground cannot be entered")
	scene._advance_stream_visuals(1.1)
	_check(scene._world_ready_at(Vector3.ZERO), "fully visible ground allows flight")
	var key: Vector2i = Tiles.tile_for(scene.origin_lat, scene.origin_lon)
	var original: Array = scene.buildings[key]
	var node := Node3D.new()
	scene.add_child(node)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.5, 0.4, 0.3, 0.0)
	var item := {"node": node, "base": Vector3.ZERO, "up": Vector3.UP, "radius": 1.0, "height": 2.0, "material": material, "alpha": 0.0}
	scene.buildings[key] = [item]
	_check(not scene._world_ready_at(Vector3.ZERO), "invisible solid building blocks flight")
	scene._advance_building_fades(0.5)
	_check(absf(item.alpha - 0.5) < 0.001 and absf(material.albedo_color.a - 0.5) < 0.001, "building fades in")
	scene._advance_building_fades(0.5)
	_check(scene._world_ready_at(Vector3.ZERO), "visible building allows flight")
	scene.buildings[key] = original
	scene.fading_buildings[key] = [item]
	scene._advance_building_fades(0.5)
	_check(absf(item.alpha - 0.5) < 0.001 and not node.is_queued_for_deletion(), "retired building fades rather than popping away")
	scene._advance_building_fades(0.5)
	_check(not scene.fading_buildings.has(key) and node.is_queued_for_deletion(), "finished building fade cleans up")
	scene.queue_free()
	if not failed:
		print("Visual streaming fade tests passed (device performance not established)")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
