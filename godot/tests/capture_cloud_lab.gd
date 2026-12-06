extends SceneTree
func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var scene = load("res://cloud_lab.tscn").instantiate()
	root.add_child(scene)
	var controls: HBoxContainer = scene.hud.get_child(0)
	if controls.get_child_count() != 6:
		printerr("FAIL: cloud-lab controls missing")
		quit(1)
		return
	(controls.get_child(1) as Button).pressed.emit()
	if scene.camera.position.y < 3000.0:
		printerr("FAIL: cloud-lab above view button")
		quit(1)
		return
	var quality := controls.get_child(5) as OptionButton
	for index in range(3):
		quality.select(index)
		quality.item_selected.emit(index)
		if int(scene.volume_material.get_shader_parameter("quality_level")) != index:
			printerr("FAIL: cloud-lab quality selector: ", index)
			quit(1)
			return
	quality.select(1)
	quality.item_selected.emit(1)
	(controls.get_child(3) as Button).pressed.emit()
	scene._process(9.0)
	if absf(scene.camera.position.z - (scene.FLY_START.z + scene.FLY_END.z) / 2.0) > 1.0:
		printerr("FAIL: cloud-lab fly-through path")
		quit(1)
		return
	scene._process(9.0)
	if scene.fly_elapsed >= 0.0 or not scene.camera.position.is_equal_approx(scene.FLY_END):
		printerr("FAIL: cloud-lab fly-through completion")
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
	# Look along the same ray one metre across the proxy boundary. Reversing
	# front/back face selection must not introduce an obvious full-screen pop.
	var boundary_images: Array[Image] = []
	for z in [-599.5, -600.5]:
		scene.camera.position = Vector3(0.0, 1200.0, z)
		scene.camera.look_at(scene.camera.position + Vector3.FORWARD, Vector3.UP)
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.resize(80, 45, Image.INTERPOLATE_LANCZOS)
		boundary_images.append(image)
	var difference := 0.0
	for y in 45:
		for x in 80:
			var before := boundary_images[0].get_pixel(x, y)
			var after := boundary_images[1].get_pixel(x, y)
			difference += (absf(before.r - after.r) + absf(before.g - after.g) + absf(before.b - after.b)) / 3.0
	difference /= 80.0 * 45.0
	if difference > 0.08:
		printerr("FAIL: cloud proxy boundary produces a visible discontinuity: ", difference)
		quit(1)
		return
	print("Cloud lab views, quality selector, path and proxy boundary passed")
	quit(0)
