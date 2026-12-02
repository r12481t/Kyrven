extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://flight_test.tscn").instantiate()
	root.add_child(scene)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SHIFT
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	for i in 60:
		scene._physics_process(1.0 / 60.0)
	var release := InputEventKey.new()
	release.physical_keycode = KEY_SHIFT
	release.pressed = false
	Input.parse_input_event(release)
	if scene.flight.throttle <= 0.0 or scene.craft.position.z >= 0.0:
		printerr("FAIL: keyboard throttle did not move scene forward")
		quit(1)
		return
	scene.touch_values["roll"] = 1.0
	var before: Quaternion = scene.craft.quaternion
	scene._physics_process(0.1)
	if scene.craft.quaternion.is_equal_approx(before):
		printerr("FAIL: touch roll did not rotate craft")
		quit(1)
		return
	print("Flight scene input tests passed")
	scene.queue_free()
	quit(0)
