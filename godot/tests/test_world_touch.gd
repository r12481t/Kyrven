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
	var left := _find_button(scene, "Roll left")
	var right := _find_button(scene, "Roll right")
	_check(left != null and right != null, "directional touch buttons exist")
	if left != null and right != null:
		left.button_down.emit()
		_check(scene.touch_values.get("roll") == -1.0, "left touch signal applies roll")
		right.button_down.emit()
		_check(scene.touch_values.get("roll") == 0.0, "opposed touch signals cancel")
		left.button_up.emit()
		_check(scene.touch_values.get("roll") == 1.0, "releasing one direction retains the other")
		scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_check(scene.touch_values.is_empty() and scene.touch_held.is_empty(), "focus loss clears held controls")
		right.button_up.emit()
		# Inject separate screen contacts, rather than only button signals.
		await process_frame
		var first := InputEventScreenTouch.new()
		first.index = 3
		first.pressed = true
		first.position = left.get_global_rect().get_center()
		scene._input(first)
		var second := InputEventScreenTouch.new()
		second.index = 4
		second.pressed = true
		second.position = right.get_global_rect().get_center()
		scene._input(second)
		_check(scene.touch_values.get("roll") == 0.0, "independent screen contacts cancel opposing roll")
		first.pressed = false
		scene._input(first)
		_check(scene.touch_values.get("roll") == 1.0, "releasing one finger preserves the other")
		second.pressed = false
		scene._input(second)
		_check(scene.touch_values.get("roll") == 0.0, "releasing both fingers clears roll")
		first.pressed = true
		first.position = left.get_global_rect().get_center()
		scene._input(first)
		var drag := InputEventScreenDrag.new()
		drag.index = first.index
		drag.position = Vector2(10, 10)
		scene._input(drag)
		_check(scene.touch_values.get("roll") == 0.0, "dragging off control releases its axis")
		drag.position = right.get_global_rect().get_center()
		scene._input(drag)
		_check(scene.touch_values.get("roll") == 1.0, "dragging back onto control restores input")
		first.pressed = false
		scene._input(first)
		var throttle := _find_button(scene, "More speed")
		var lift := _find_button(scene, "Lift")
		first.pressed = true
		first.position = throttle.get_global_rect().get_center()
		scene._input(first)
		second.pressed = true
		second.position = lift.get_global_rect().get_center()
		scene._input(second)
		_check(scene.touch_values.get("throttle") == 1.0 and scene.touch_values.get("lift") == 1.0, "two fingers control separate axes")
		scene._physics_process(0.1)
		_check(scene.flight.throttle > 0.0 and scene.flight.position.y > 0.0, "simultaneous touch axes reach flight model")
		scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_check(scene.touch_pointers.is_empty() and scene.touch_captured.is_empty() and scene.touch_values.is_empty(), "focus loss clears all fingers")
		scene._reset_flight()
		for i in 200:
			scene._update_world()
	var button := _find_landing(scene)
	_check(button != null, "touch landing button exists")
	if button != null:
		button.pressed.emit()
		_check(scene.assist.active, "touch landing starts assist")
		button.pressed.emit()
		_check(not scene.assist.active, "touch landing cancels assist")
	scene.queue_free()
	OS.unset_environment("KYRVEN_FORCE_TOUCH")
	if not failed:
		print("World touch signal tests passed (not a physical device test)")
	quit(1 if failed else 0)
func _find_button(node: Node, text: String) -> Button:
	if node is Button and node.text == text:
		return node
	for child in node.get_children():
		var result := _find_button(child, text)
		if result != null:
			return result
	return null
func _find_landing(node: Node) -> Button:
	if node is Button and node.text == "LAND / CANCEL":
		return node
	for child in node.get_children():
		var result := _find_landing(child)
		if result != null:
			return result
	return null
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
