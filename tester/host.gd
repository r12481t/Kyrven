extends Control
## Experimental branch build browser and local pack loader.
## Loading a pack runs its scripts with this app's privileges: trusted builds only.

var status: Label
var picker: FileDialog
var pack_loaded := false
var github: Node
var client_id_input: LineEdit
var code_label: Label
var build_list: ItemList
var approved_builds: Array = []
var downloading := false

func _ready() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)
	var scroll := ScrollContainer.new()
	margin.add_child(scroll)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(layout)
	var title := Label.new()
	title.text = "KYRVEN TEST HOST"
	title.add_theme_font_size_override("font_size", 30)
	layout.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Private branch builds · Experimental"
	subtitle.add_theme_color_override("font_color", Color(0.70, 0.78, 0.9))
	layout.add_child(subtitle)
	status = Label.new()
	status.text = "Load a trusted Godot 4.4.1 test pack. Restart to switch builds."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(status)
	github = load("res://github_client.gd").new()
	add_child(github)
	github.message.connect(func(text: String): status.text = text)
	github.device_code_ready.connect(func(code: String): code_label.text = "Device code: " + code)
	github.authorized.connect(func(): code_label.text = "")
	github.builds_ready.connect(_show_builds)
	client_id_input = LineEdit.new()
	client_id_input.placeholder_text = "GitHub App client ID (not a token)"
	layout.add_child(client_id_input)
	var sign_in := Button.new()
	sign_in.text = "Sign in with GitHub"
	sign_in.pressed.connect(func():
		code_label.text = ""
		build_list.clear()
		approved_builds.clear()
		github.start_sign_in(client_id_input.text)
	)
	layout.add_child(sign_in)
	code_label = Label.new()
	code_label.add_theme_font_size_override("font_size", 28)
	code_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.50))
	layout.add_child(code_label)
	var open_login := Button.new()
	open_login.text = "Open GitHub device sign-in"
	open_login.pressed.connect(func(): OS.shell_open("https://github.com/login/device"))
	layout.add_child(open_login)
	var refresh := Button.new()
	refresh.text = "Refresh approved builds"
	refresh.pressed.connect(func(): github.refresh_builds())
	layout.add_child(refresh)
	build_list = ItemList.new()
	build_list.custom_minimum_size = Vector2(0, 160)
	layout.add_child(build_list)
	var launch := Button.new()
	launch.text = "Download and launch selected build"
	launch.pressed.connect(_download_selected)
	layout.add_child(launch)
	var logout := Button.new()
	logout.text = "Sign out"
	logout.pressed.connect(func():
		github.sign_out()
		build_list.clear()
		approved_builds.clear()
		code_label.text = ""
		status.text = "Signed out."
	)
	layout.add_child(logout)
	var button := Button.new()
	button.text = "Select local test pack"
	button.pressed.connect(_open_picker)
	layout.add_child(button)
	picker = FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.add_filter("*.pck", "Godot test pack")
	picker.file_selected.connect(_launch_pack)
	add_child(picker)

func _open_picker() -> void:
	picker.popup_centered_ratio(0.85)

func _launch_pack(path: String) -> void:
	if pack_loaded:
		status.text = "Restart the host before loading a different pack."
		return
	# Clear login state before mounting any executable game resources.
	github.sign_out()
	if not ProjectSettings.load_resource_pack(path, false):
		status.text = "Could not load this pack. Check the engine version and file."
		return
	pack_loaded = true
	# A failed pack cannot be unloaded safely. Do not load another in this process.
	var packed := load("res://flight_test.tscn") as PackedScene
	if packed == null:
		status.text = "This pack has no compatible flight scene. Restart the host."
		return
	var result := get_tree().change_scene_to_packed(packed)
	if result != OK:
		status.text = "Unable to launch this build. Restart the host."

func _show_builds(builds: Array) -> void:
	build_list.clear()
	approved_builds = builds
	for build in builds:
		build_list.add_item("%s · %s · %s" % [build.branch, build.sha.left(10), build.created_at])
	if not builds.is_empty():
		build_list.select(0)

func _download_selected() -> void:
	if downloading or pack_loaded:
		return
	var selected := build_list.get_selected_items()
	if selected.is_empty() or selected[0] >= approved_builds.size():
		status.text = "Select a build first."
		return
	downloading = true
	var path: String = await github.download_build(approved_builds[selected[0]])
	downloading = false
	if not path.is_empty():
		_launch_pack(path)
