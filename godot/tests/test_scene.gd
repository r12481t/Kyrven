extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://flight_test.tscn").instantiate()
	root.add_child(scene)
	if not InputMap.has_action("flight_shift") or InputMap.action_get_events("flight_shift").is_empty():
		printerr("FAIL: throttle keyboard binding missing")
		quit(1)
		return
	Input.action_press("flight_shift")
	for i in 60:
		scene._physics_process(1.0 / 60.0)
	Input.action_release("flight_shift")
	if scene.flight.throttle <= 0.0 or scene.craft.position.z >= 0.0:
		printerr("FAIL: throttle input action did not move scene forward")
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
