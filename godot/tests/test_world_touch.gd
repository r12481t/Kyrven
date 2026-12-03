extends SceneTree
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	OS.set_environment("KYRVEN_FORCE_TOUCH", "1")
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	for i in 40:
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
