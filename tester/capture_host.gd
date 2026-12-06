extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var host = load("res://host.tscn").instantiate()
	DisplayServer.window_set_size(Vector2i(480, 840))
	root.size = Vector2i(480, 840)
	root.content_scale_size = Vector2i(480, 840)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.add_child(host)
	# This is a mock display state; never put real credentials in previews.
	host.github.authorized.emit()
	host._show_builds([
		{"branch": "main", "sha": "a".repeat(40), "created_at": "2026-01-15"},
		{"branch": "cloud-visuals", "sha": "b".repeat(40), "created_at": "2026-01-14"}
	])
	host.status.text = "2 owner-built revisions found. Latest selected."
	await create_timer(2.0).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.is_empty():
		printerr("FAIL: tester viewport is empty")
		quit(1)
		return
	image.convert(Image.FORMAT_RGB8)
	if image.get_width() * 840 != image.get_height() * 480:
		printerr("FAIL: preview viewport is not portrait: ", image.get_size())
		quit(1)
		return
	image.resize(360, 630, Image.INTERPOLATE_LANCZOS)
	if image.save_jpg("/tmp/kyrven-host-preview.jpg", 0.7) != OK:
		printerr("FAIL: tester viewport capture failed")
		quit(1)
		return
	print("Test host viewport captured")
	quit(0)
