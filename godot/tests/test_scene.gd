extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://flight_test.tscn").instantiate()
	root.add_child(scene)
	if scene.craft.get_child_count() < 2 or scene.CLOUD_MODELS.size() != 6:
		printerr("FAIL: original cockpit or cloud models missing")
		quit(1)
		return
	var launch_button := _find_button(scene, "WORLD PROTOTYPE")
	if launch_button == null:
		printerr("FAIL: world prototype entry button missing")
		quit(1)
		return
	var rect: Rect2 = launch_button.get_global_rect()
	if rect.position.x < 0 or rect.end.x > 1280:
		printerr("FAIL: world entry button outside viewport")
		quit(1)
		return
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
	scene.touch_values.clear()
	for point in scene.course_positions:
		scene.flight.position = point
		scene.flight.velocity = Vector3.ZERO
		scene.flight.throttle = 0.0
		scene._physics_process(1.0 / 60.0)
	if scene.checkpoint != scene.course_positions.size():
		printerr("FAIL: course gates did not advance to completion")
		quit(1)
		return
	scene._reset_flight()
	if scene.checkpoint != 0 or scene.flight.position != Vector3.ZERO or not scene.course_nodes[0].visible:
		printerr("FAIL: reset did not restore the course")
		quit(1)
		return
	print("Flight scene input tests passed")
	scene.queue_free()
	quit(0)

func _find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var result := _find_button(child, caption)
		if result != null:
			return result
	return null
