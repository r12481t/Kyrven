extends SceneTree
func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var scene = load("res://cloud_lab.tscn").instantiate()
	root.add_child(scene)
	var controls: HBoxContainer = scene.hud.get_child(0)
	if controls.get_child_count() != 4:
		printerr("FAIL: cloud-lab controls missing")
		quit(1)
		return
	(controls.get_child(1) as Button).pressed.emit()
	if scene.camera.position.y < 3000.0:
		printerr("FAIL: cloud-lab above view button")
		quit(1)
		return
	scene.hud.visible = false
	for view in ["below", "above", "inside"]:
		scene.set_view(view)
		await create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image.is_empty():
			printerr("FAIL: empty cloud-lab viewport: ", view)
			quit(1)
			return
		image.convert(Image.FORMAT_RGB8)
		image.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		if image.save_jpg("/tmp/kyrven-cloud-" + view + ".jpg", 0.7) != OK:
			printerr("FAIL: saving cloud-lab viewport: ", view)
			quit(1)
			return
	print("Cloud lab viewpoints captured")
	quit(0)
