extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var host = load("res://host.tscn").instantiate()
	var candidate: Dictionary = host._newer_launcher_build([{"run_number": 3}, {"run_number": 8}, {"run_number": 4}], 5)
	if candidate.get("run_number") != 8 or not host._newer_launcher_build([{"run_number": 3}], 4).is_empty() or not host._newer_launcher_build([{"run_number": 2100000000}], 1).is_empty():
		printerr("FAIL: launcher version selection")
		quit(1)
		return
	host.settings_path = "user://test-host-ci.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(host.settings_path))
	host.cache_settings_path = "user://test-pack-cache.cfg"
	var cache_path := "user://kyrven-downloaded.pck"
	var cached_file := FileAccess.open(cache_path, FileAccess.WRITE)
	cached_file.store_buffer("test cache".to_utf8_buffer())
	cached_file.close()
	var cached_build := {"id": 123, "sha": "a".repeat(40)}
	host._remember_pack(cached_build, cache_path)
	if host._cached_pack(cached_build) != cache_path or not host._cached_pack({"id": 124, "sha": "a".repeat(40)}).is_empty():
		printerr("FAIL: cached pack revision check")
		quit(1)
		return
	cached_file = FileAccess.open(cache_path, FileAccess.WRITE)
	cached_file.store_buffer("tampered".to_utf8_buffer())
	cached_file.close()
	if not host._cached_pack(cached_build).is_empty():
		printerr("FAIL: cached pack checksum")
		quit(1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(host.cache_settings_path))
	root.add_child(host)
	current_scene = host
	if not host.launch_button.disabled or not host.refresh_button.disabled or host.code_area.visible:
		printerr("FAIL: unauthenticated host controls")
		quit(1)
		return
	host.github.device_code_ready.emit("TEST-CODE")
	if not host.code_area.visible or host.code_label.text != "TEST-CODE":
		printerr("FAIL: device code display")
		quit(1)
		return
	host.github._client_id = "public-test-client-id"
	host.github.authorized.emit()
	var remembered := ConfigFile.new()
	if remembered.load(host.settings_path) != OK or remembered.get_value("github_app", "client_id", "") != "public-test-client-id" or remembered.get_section_keys("github_app").size() != 1:
		printerr("FAIL: only public client ID should be remembered")
		quit(1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(host.settings_path))
	if host.code_area.visible or not host.code_label.text.is_empty() or not host.signed_in or host.refresh_button.disabled or host.client_id_input.visible:
		printerr("FAIL: authenticated host controls")
		quit(1)
		return
	host._show_builds([{"branch": "latest", "sha": "a".repeat(40), "created_at": "2026-01-01"}, {"branch": "older", "sha": "b".repeat(40), "created_at": "2025-01-01"}])
	if host.launch_button.disabled:
		printerr("FAIL: selected authenticated build should be launchable")
		quit(1)
		return
	if host.build_list.get_selected_items() != PackedInt32Array([0]):
		printerr("FAIL: latest build not selected")
		quit(1)
		return
	host.github.session_expired.emit()
	if "expired" not in host.status.text:
		printerr("FAIL: expired session should explain how to recover")
		quit(1)
		return
	if host.signed_in or not host.launch_button.disabled or not host.refresh_button.disabled or not host.approved_builds.is_empty() or not host.client_id_input.visible:
		printerr("FAIL: sign-out should clear build UI")
		quit(1)
		return
	host.size.x = 700
	host._update_columns()
	if host.columns.columns != 1:
		printerr("FAIL: narrow layout should use one column")
		quit(1)
		return
	host.size.x = 1280
	host._update_columns()
	if host.columns.columns != 2:
		printerr("FAIL: wide layout should use two columns")
		quit(1)
		return
	host._launch_pack(OS.get_environment("KYRVEN_TEST_PACK"))
	await process_frame
	await process_frame
	if current_scene == null or current_scene == host or not ("flight" in current_scene):
		printerr("FAIL: host did not launch the game pack")
		quit(1)
		return
	if not ResourceLoader.exists("res://cloud_lab.tscn"):
		printerr("FAIL: exported pack does not contain cloud lab")
		quit(1)
		return
	current_scene.execute_debug_command("cloudlab")
	await process_frame
	await process_frame
	if current_scene == null or current_scene.scene_file_path != "res://cloud_lab.tscn":
		printerr("FAIL: cloud lab did not open from exported game")
		quit(1)
		return
	var bar: HBoxContainer = current_scene.hud.get_child(0)
	(bar.get_child(3) as Button).pressed.emit()
	await process_frame
	await process_frame
	if current_scene == null or not ("flight" in current_scene):
		printerr("FAIL: cloud lab did not return to flight")
		quit(1)
		return
	print("Reusable host launched the exported game pack and cloud lab")
	quit(0)
