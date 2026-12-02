extends SceneTree
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	OS.set_environment("KYRVEN_MAP_PROTOTYPE", "1")
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	_check(scene.terrain != null, "map sampler attached")
	_check(scene._ground_at(Vector3.ZERO).valid, "test spawn is on mapped land")
	_check(absf(scene._ground_at(Vector3.ZERO).point.y + 20.0) < 0.1, "terrain height matches spawn")
	var ground: Dictionary = scene._ground_at(Vector3.ZERO)
	_check(ground.normal.dot(ground.up) > 0.5, "surface normal faces outward")
	var tile = scene.stream.loaded.values()[0]
	var arrays: Array = tile.mesh.surface_get_arrays(0)
	_check(arrays[Mesh.ARRAY_VERTEX].size() > 0, "mapped terrain mesh generated")
	scene.queue_free()
	OS.unset_environment("KYRVEN_MAP_PROTOTYPE")
	if not failed:
		print("Mapped sandbox tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
