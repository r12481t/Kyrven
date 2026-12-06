extends SceneTree
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	OS.set_environment("KYRVEN_FORCE_TOUCH", "1")
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	for i in 200:
		scene._update_world()
	scene._advance_stream_visuals(1.1)
	await process_frame
	var hover: Button = _find_button(scene, "HOVER: OFF")
	_check(hover != null and not scene.flight.hover_assist, "hover toggle is visible and off by default")
	if hover != null:
		hover.pressed.emit()
		hover.set_pressed(true)
		_check(scene.flight.hover_assist and hover.text == "HOVER: ON", "hover toggle enables assist")
		hover.set_pressed(false)
		_check(not scene.flight.hover_assist, "hover toggle disables assist")
	var zone: Rect2 = scene.touch_zone.get_global_rect()
	var right: Rect2 = scene.right_stick_control.get_global_rect()
	var slider: Rect2 = scene.throttle_control.get_global_rect()
	_check(zone.position.x > 0 and zone.end.x < 640 and zone.position.y < 400, "floating stick activation area sits inset and higher")
	_check(right.position.x > 800 and right.end.x < slider.position.x, "right stick and throttle are separate")
	_check(not scene.stick_control.visible and _find_button(scene, "PRECISION: OFF") == null, "floating stick hidden until touch and no precision toggle")
	var first := InputEventScreenTouch.new()
	first.index = 3
	first.pressed = true
	first.position = zone.get_center()
	scene._input(first)
	_check(scene.stick_control.visible and scene.stick_vector == Vector2.ZERO, "left stick starts under touch with zero input")
	var drag := InputEventScreenDrag.new()
	drag.index = first.index
	drag.position = first.position + Vector2(35, 35)
	scene._input(drag)
	var second := InputEventScreenTouch.new()
	second.index = 4
	second.pressed = true
	second.position = right.get_center() + Vector2(35, -35)
	scene._input(second)
	var third := InputEventScreenTouch.new()
	third.index = 5
	third.pressed = true
	third.position = slider.position + Vector2(slider.size.x / 2.0, 20)
	scene._input(third)
	var axes: Dictionary = scene._read_controls()
	_check(axes.pitch > 0.1 and axes.yaw > 0.1, "left stick controls pitch and yaw")
	_check(axes.roll > 0.1 and axes.lift > 0.1 and axes.strafe == 0.0, "right stick controls roll and lift")
	_check(axes.throttle_target > 0.9, "third finger controls throttle")
	scene._physics_process(0.1)
	_check(scene.flight.throttle > 0.9, "slider sets throttle")
	third.pressed = false
	scene._input(third)
	second.pressed = false
	scene._input(second)
	_check(scene.stick_pointer == 3 and scene.right_stick_vector == Vector2.ZERO, "releasing other fingers keeps floating stick")
	first.pressed = false
	scene._input(first)
	_check(scene.stick_vector == Vector2.ZERO and not scene.stick_control.visible, "floating stick disappears on release")
	first.pressed = true
	first.position = zone.position + Vector2(35, 45)
	scene._input(first)
	_check(scene.stick_origin == first.position and scene.stick_vector == Vector2.ZERO, "new touch sets a new origin")
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(scene.stick_pointer == -1 and scene.right_stick_pointer == -1 and scene.throttle_pointer == -1 and not scene.stick_control.visible, "focus loss releases all controls")
	scene._reset_flight()
	for i in 200:
		scene._update_world()
	scene._advance_stream_visuals(1.1)
	var button := _find_button(scene, "LAND / CANCEL")
	_check(button != null, "touch landing button exists")
	if button != null:
		button.pressed.emit()
		_check(scene.assist.active, "touch landing starts assist")
		button.pressed.emit()
		_check(not scene.assist.active, "touch landing cancels assist")
	# On the ground the view and craft are locked together in all axes.
	# Taking off restores free rotation.
	scene.assist.landed = true
	scene.assist.normal = Vector3.UP
	scene.flight.orientation = Quaternion.IDENTITY
	scene.touch_values["pitch"] = -1.0
	scene.touch_values["yaw"] = 1.0
	scene.touch_values["roll"] = 1.0
	scene._physics_process(0.1)
	_check(scene.flight.orientation.is_equal_approx(Quaternion.IDENTITY), "landed craft cannot rotate on any axis")
	_check(scene.craft.quaternion.is_equal_approx(scene.flight.orientation), "landed camera mount follows craft orientation")
	scene.touch_values["pitch"] = 1.0
	scene._physics_process(0.1)
	_check(scene.flight.orientation.is_equal_approx(Quaternion.IDENTITY), "landed craft cannot look upward independently")
	scene.touch_values["pitch"] = -1.0
	scene.touch_values["lift"] = 1.0
	scene._physics_process(0.1)
	_check(not scene.assist.landed and not scene.flight.orientation.is_equal_approx(Quaternion.IDENTITY), "takeoff restores free aircraft rotation")
	scene._physics_process(0.1)
	_check(scene.craft.quaternion.is_equal_approx(scene.flight.orientation), "camera mount follows aircraft after takeoff")
	scene.queue_free()
	OS.unset_environment("KYRVEN_FORCE_TOUCH")
	if not failed:
		print("World touch tests passed (simulated, not a physical device test)")
	quit(1 if failed else 0)
func _find_button(node: Node, text: String) -> Button:
	if node is Button and node.text == text:
		return node
	for child in node.get_children():
		var result := _find_button(child, text)
		if result != null:
			return result
	return null
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
