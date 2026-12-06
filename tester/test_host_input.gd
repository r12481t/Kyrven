extends SceneTree
## Exercise the actual GUI hit-test and screen-touch-to-button path. This is
## not a substitute for testing a physical Android device.

func _tap(control: Control) -> void:
	var target := control.get_global_rect().get_center()
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = target
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await process_frame
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = target
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	await process_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var host = load("res://host.tscn").instantiate()
	host.settings_path = "user://test-host-input-ci.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(host.settings_path))
	root.size = Vector2i(480, 840)
	root.content_scale_size = Vector2i(480, 840)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.add_child(host)
	current_scene = host
	await process_frame
	await process_frame
	if not Input.is_emulating_mouse_from_touch():
		printerr("FAIL: host must translate touch input into GUI button presses")
		quit(1)
		return
	if host.sign_in_button.disabled or not host.sign_in_button.is_visible_in_tree():
		printerr("FAIL: sign-in button is not available")
		quit(1)
		return
	var calls := {"pressed": 0}
	host.sign_in_button.pressed.connect(func(): calls.pressed += 1)
	await _tap(host.sign_in_button)
	if calls.pressed != 1 or "client ID" not in host.status.text:
		printerr("FAIL: touching sign-in must invoke it and explain the missing client ID")
		quit(1)
		return
	for page in ["home", "builds", "recovery", "account"]:
		await _tap(host.nav_buttons[page])
		if host.current_page != page:
			printerr("FAIL: touch navigation did not open " + page)
			quit(1)
			return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(host.settings_path))
	print("Host sign-in touch, validation, and navigation passed")
	quit(0)
