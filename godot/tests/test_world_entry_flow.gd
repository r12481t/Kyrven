extends SceneTree
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var flight = load("res://flight_test.tscn").instantiate()
	root.add_child(flight)
	current_scene = flight
	var entry := _find_button(flight, "WORLD PROTOTYPE")
	_check(entry != null, "flight test exposes world prototype")
	if entry != null:
		entry.pressed.emit()
		await process_frame
		await process_frame
		_check(current_scene != null and current_scene.has_method("_prepare_slot"), "world entry opens slot menu")
		if current_scene != null:
			var back := _find_button(current_scene, "BACK TO FLIGHT TEST")
			_check(back != null, "slot menu exposes return button")
			if back != null:
				back.pressed.emit()
				await process_frame
				await process_frame
				_check(current_scene != null and current_scene.get_script().resource_path == "res://scripts/flight_scene.gd", "return button opens flight test")
	if not failed:
		print("World entry and return flow passed")
	quit(1 if failed else 0)

func _find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var result := _find_button(child, caption)
		if result != null:
			return result
	return null

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
