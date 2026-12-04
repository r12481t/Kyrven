extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var host := load("res://host.tscn").instantiate()
	root.add_child(host)
	current_scene = host
	host._launch_pack(OS.get_environment("KYRVEN_TEST_PACK"))
	await process_frame
	await process_frame
	if current_scene == null or current_scene == host or not ("flight" in current_scene):
		printerr("FAIL: host did not launch the game pack")
		quit(1)
		return
	print("Reusable host launched the exported game pack")
	quit(0)
