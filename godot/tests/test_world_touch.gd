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
	await process_frame
	var stick: Rect2 = scene.stick_control.get_global_rect()
	var slider: Rect2 = scene.throttle_control.get_global_rect()
	_check(stick.position.x >= 0 and stick.end.x < 400 and stick.end.y <= 720, "stick in left screen area")
	_check(slider.position.x > 900 and slider.end.x <= 1280 and slider.end.y <= 720, "throttle in right screen area")
	var yaw := _find_button(scene, "YAW ▶")
	_check(yaw != null and yaw.get_global_rect().position.x > 900, "yaw on right")
	var first := InputEventScreenTouch.new()
	first.index = 3
	first.pressed = true
	first.position = stick.get_center() + Vector2(35, 35)
	scene._input(first)
	var second := InputEventScreenTouch.new()
	second.index = 4
	second.pressed = true
	second.position = slider.position + Vector2(slider.size.x / 2.0, 20)
	scene._input(second)
	var third := InputEventScreenTouch.new()
	third.index = 5
	third.pressed = true
	third.position = yaw.get_global_rect().get_center()
	scene._input(third)
	var axes: Dictionary = scene._read_controls()
	_check(axes.pitch > 0.1 and axes.roll > 0.1, "pull back raises nose and right rolls right")
	_check(axes.throttle_target > 0.9 and axes.yaw == 1.0, "independent throttle and yaw fingers")
	scene._physics_process(0.1)
	_check(scene.flight.throttle > 0.9, "slider sets absolute throttle")
	second.pressed = false
	scene._input(second)
	third.pressed = false
	scene._input(third)
	_check(scene.stick_pointer == 3 and scene._read_controls().yaw == 0.0, "releasing other fingers keeps stick")
	first.pressed = false
	scene._input(first)
	_check(scene.stick_vector == Vector2.ZERO, "stick returns to center")
	scene.precision_button.pressed.emit()
	first.pressed = true
	first.position = stick.get_center() + Vector2(35, -35)
	scene._input(first)
	axes = scene._read_controls()
	_check(axes.strafe > 0.1 and axes.lift > 0.1 and axes.pitch == 0.0 and axes.roll == 0.0, "precision stick strafes and lifts")
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(scene.stick_pointer == -1 and scene.throttle_pointer == -1 and scene.stick_vector == Vector2.ZERO and scene.touch_values.is_empty(), "focus loss releases all controls")
	scene._reset_flight()
	for i in 200:
		scene._update_world()
	var button := _find_button(scene, "LAND / CANCEL")
	_check(button != null, "touch landing button exists")
	if button != null:
		button.pressed.emit()
		_check(scene.assist.active, "touch landing starts assist")
		button.pressed.emit()
		_check(not scene.assist.active, "touch landing cancels assist")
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
