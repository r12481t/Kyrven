extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var scene = load("res://flight_test.tscn").instantiate()
	root.add_child(scene)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await create_timer(2.0).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.is_empty():
		printerr("FAIL: flight viewport capture is empty")
		quit(1)
		return
	image.convert(Image.FORMAT_RGB8)
	image.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	var err := image.save_jpg("/tmp/kyrven-flight-preview.jpg", 0.65)
	if err != OK:
		printerr("FAIL: saving flight viewport capture: ", err)
		quit(1)
		return
	print("Flight viewport captured")
	quit(0)
