extends SceneTree
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	OS.set_environment("KYRVEN_MAP_PROTOTYPE", "1")
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	for list in scene.buildings.values():
		for item in list:
			item.node.queue_free()
	scene.buildings.clear()
	scene.origin_lat = deg_to_rad(89.99999)
	scene.origin_lon = 0.0
	scene.origin_height = 20.0
	scene.flight.position = Vector3.ZERO
	scene.stream.set_origin(scene.origin_lat, scene.origin_lon, scene.origin_height)
	scene.cloud_field.set_origin(scene.origin_lat, scene.origin_lon, scene.origin_height)
	var start_us := Time.get_ticks_usec()
	for i in 1200:
		scene._update_world()
	scene._advance_stream_visuals(1.1)
	print("::notice::Polar sandbox tile-loading CPU time on CI: %.1f ms (not a mobile performance result)" % (float(Time.get_ticks_usec() - start_us) / 1000.0))
	_check(scene.stream.pending.is_empty() and scene.stream.active_job == null, "polar footprint tiles eventually load")
	_check(scene.stream.loaded.size() > 9, "polar footprint accounts for convergent longitude cells")
	_check(scene._world_ready_at(Vector3.ZERO), "flight footprint is ready near pole")
	scene.queue_free()
	OS.unset_environment("KYRVEN_MAP_PROTOTYPE")
	if not failed:
		print("Polar streaming test passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
