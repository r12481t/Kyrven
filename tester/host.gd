extends Control
## Experimental branch build browser and local pack loader.
## Loading a pack runs its scripts with this app's privileges: trusted builds only.

const SessionVault = preload("res://session_vault.gd")
const INK := Color(0.91, 0.93, 0.96)
const MUTED := Color(0.62, 0.67, 0.74)
const ACCENT := Color(0.96, 0.68, 0.40)
const BG := Color(0.045, 0.058, 0.08)
const CARD := Color(0.085, 0.103, 0.135)
const BORDER := Color(0.17, 0.20, 0.25)
var status: Label
var picker: FileDialog
var pack_loaded := false
var github: Node
var client_id_input: LineEdit
var client_id_label: Label
var account_title: Label
var account_hint: Label
var code_label: Label
var code_area: VBoxContainer
var build_list: ItemList
var launch_button: Button
var refresh_button: Button
var signout_button: Button
var sign_in_button: Button
var columns: GridContainer
var approved_builds: Array = []
var downloading := false
var signed_in := false
var recovery_phrase: LineEdit
var recovery_confirm: LineEdit
var recovery_status: Label
var create_recovery_button: Button
var import_recovery_button: Button
var retry_recovery_button: Button
var recovery_native: Object
var recovery_busy := false
var launcher_busy := false
var launcher_checked := false
var launcher_update_path := ""
var launcher_install_failed := false
var launcher_status: Label
var launcher_install_button: Button
var _prefetch_attempted := false
var cache_settings_path := "user://kyrven-pack-cache.cfg"
var recovery_dirty := false
var _backup_again := false
var _recovery_thread: Thread
var persistence_failed := false
var settings_path := "user://test_host_settings.cfg"

func _ready() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 18)
	scroll.add_child(layout)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	layout.add_child(top)
	var mark := Label.new()
	mark.text = "K"
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.custom_minimum_size = Vector2(42, 42)
	mark.add_theme_color_override("font_color", BG)
	mark.add_theme_font_size_override("font_size", 24)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", _box(ACCENT, ACCENT, 9))
	badge.add_child(mark)
	top.add_child(badge)
	var brand := VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation", 0)
	brand.add_child(_label("KYRVEN", 19, INK))
	brand.add_child(_label("TEST CONSOLE", 12, MUTED))
	top.add_child(brand)
	var experimental := _label("EXPERIMENTAL", 12, ACCENT)
	experimental.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(experimental)

	var intro := VBoxContainer.new()
	intro.add_theme_constant_override("separation", 4)
	intro.add_child(_label("Your builds, ready to fly.", 30, INK))
	intro.add_child(_label("Connect your GitHub account and launch a trusted test build.", 17, MUTED, true))
	layout.add_child(intro)

	var status_box := PanelContainer.new()
	status_box.add_theme_stylebox_override("panel", _box(Color(0.11, 0.13, 0.16), BORDER, 10, 14))
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 12)
	var status_title := _label("STATUS", 12, ACCENT)
	status_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_row.add_child(status_title)
	status = _label("Sign in to see available builds.", 17, INK, true)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(status)
	status_box.add_child(status_row)
	layout.add_child(status_box)

	columns = GridContainer.new()
	columns.add_theme_constant_override("h_separation", 16)
	columns.add_theme_constant_override("v_separation", 16)
	layout.add_child(columns)
	var account := _card()
	columns.add_child(account)
	var account_content := _card_content(account)
	account_content.add_child(_label("01   CONNECTION", 12, ACCENT))
	account_title = _label("Connect to GitHub", 23, INK)
	account_content.add_child(account_title)
	account_hint = _label("Enter your GitHub App client ID, then sign in with a device code.", 17, MUTED, true)
	account_content.add_child(account_hint)
	client_id_label = _label("CLIENT ID", 12, MUTED)
	account_content.add_child(client_id_label)
	client_id_input = LineEdit.new()
	client_id_input.placeholder_text = "GitHub App client ID"
	client_id_input.custom_minimum_size.y = 48
	client_id_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	client_id_input.add_theme_font_size_override("font_size", 18)
	client_id_input.add_theme_color_override("font_color", INK)
	client_id_input.add_theme_color_override("font_placeholder_color", MUTED)
	client_id_input.add_theme_stylebox_override("normal", _box(BG, BORDER, 8, 12))
	client_id_input.add_theme_stylebox_override("focus", _box(BG, ACCENT, 8, 12))
	account_content.add_child(client_id_input)
	_load_client_id()
	sign_in_button = _button("SIGN IN WITH GITHUB", true)
	sign_in_button.pressed.connect(_start_sign_in)
	client_id_input.text_submitted.connect(func(_text: String): _start_sign_in())
	account_content.add_child(sign_in_button)

	code_area = VBoxContainer.new()
	code_area.add_theme_constant_override("separation", 6)
	code_area.visible = false
	code_area.add_child(_label("ENTER THIS CODE ON GITHUB", 12, MUTED))
	code_label = _label("", 27, ACCENT)
	code_area.add_child(code_label)
	var open_login := _button("OPEN GITHUB DEVICE PAGE")
	open_login.pressed.connect(func(): OS.shell_open("https://github.com/login/device"))
	code_area.add_child(open_login)
	account_content.add_child(code_area)
	signout_button = _button("SIGN OUT")
	signout_button.visible = false
	signout_button.pressed.connect(_sign_out)
	account_content.add_child(signout_button)
	account_content.add_child(_label("Sign-in is saved only when secure device storage is available.", 15, MUTED, true))

	var builds_card := _card()
	columns.add_child(builds_card)
	var builds_content := _card_content(builds_card)
	builds_content.add_child(_label("02   SELECT A BUILD", 12, ACCENT))
	builds_content.add_child(_label("Ready to test", 23, INK))
	builds_content.add_child(_label("The latest available owner-built revision is selected automatically.", 17, MUTED, true))
	build_list = ItemList.new()
	build_list.custom_minimum_size = Vector2(0, 138)
	build_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_list.add_theme_font_size_override("font_size", 16)
	build_list.add_theme_color_override("font_color", INK)
	build_list.add_theme_color_override("font_selected_color", INK)
	build_list.add_theme_stylebox_override("panel", _box(BG, BORDER, 8, 8))
	build_list.add_theme_stylebox_override("selected", _box(Color(0.22, 0.23, 0.24), ACCENT, 5, 8))
	build_list.item_selected.connect(func(_index: int): _update_actions())
	builds_content.add_child(build_list)
	launch_button = _button("DOWNLOAD & LAUNCH", true)
	launch_button.pressed.connect(_download_selected)
	builds_content.add_child(launch_button)
	refresh_button = _button("REFRESH BUILDS")
	refresh_button.pressed.connect(func():
		launcher_checked = false
		_prefetch_attempted = false
		github.refresh_builds()
	)
	builds_content.add_child(refresh_button)
	var local_button := _button("OPEN A LOCAL TEST PACK")
	local_button.pressed.connect(_open_picker)
	builds_content.add_child(local_button)
	builds_content.add_child(_label("Only run builds you trust. Restart the host to switch builds.", 15, MUTED, true))
	launcher_status = _label("Launcher updates are checked when connected.", 15, MUTED, true)
	builds_content.add_child(launcher_status)
	launcher_install_button = _button("INSTALL LAUNCHER UPDATE")
	launcher_install_button.pressed.connect(_install_launcher_update)
	launcher_install_button.visible = false
	builds_content.add_child(launcher_install_button)

	var recovery_card := _card()
	columns.add_child(recovery_card)
	var recovery_content := _card_content(recovery_card)
	recovery_content.add_child(_label("03   REINSTALL RECOVERY", 12, ACCENT))
	recovery_content.add_child(_label("Encrypted recovery file", 23, INK))
	recovery_content.add_child(_label("Choose a file outside the app. Keep the recovery phrase safe and separate from the file.", 16, MUTED, true))
	recovery_phrase = LineEdit.new()
	recovery_phrase.secret = true
	recovery_phrase.placeholder_text = "Recovery phrase · at least 16 characters"
	recovery_phrase.custom_minimum_size.y = 48
	recovery_phrase.add_theme_font_size_override("font_size", 17)
	recovery_content.add_child(recovery_phrase)
	recovery_confirm = LineEdit.new()
	recovery_confirm.secret = true
	recovery_confirm.placeholder_text = "Repeat phrase when creating a backup"
	recovery_confirm.custom_minimum_size.y = 48
	recovery_confirm.add_theme_font_size_override("font_size", 17)
	recovery_content.add_child(recovery_confirm)
	create_recovery_button = _button("CREATE RECOVERY FILE")
	create_recovery_button.pressed.connect(_choose_recovery_create)
	recovery_content.add_child(create_recovery_button)
	import_recovery_button = _button("RESTORE RECOVERY FILE")
	import_recovery_button.pressed.connect(_choose_recovery_open)
	recovery_content.add_child(import_recovery_button)
	retry_recovery_button = _button("RETRY BACKUP UPDATE")
	retry_recovery_button.pressed.connect(_schedule_backup)
	recovery_content.add_child(retry_recovery_button)
	recovery_status = _label("Recovery is optional. A backup can become invalid if GitHub revokes the session or an update fails.", 15, MUTED, true)
	recovery_content.add_child(recovery_status)

	picker = FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.add_filter("*.pck", "Godot test pack")
	picker.file_selected.connect(_launch_pack)
	add_child(picker)

	github = load("res://github_client.gd").new()
	add_child(github)
	if Engine.has_singleton("KyrvenSecureSession"):
		recovery_native = Engine.get_singleton("KyrvenSecureSession")
		github.session_store = load("res://android_session_store.gd").new(recovery_native)
		recovery_native.recoveryDocumentSelected.connect(_recovery_document_selected)
		recovery_native.launcherInstallerFailed.connect(func():
			launcher_install_failed = true
			launcher_status.text = "Android could not open the installer or installation settings."
		)
	github.message.connect(func(text: String): status.text = text)
	github.device_code_ready.connect(func(code: String):
		code_label.text = code
		code_area.visible = true
	)
	github.authorized.connect(func():
		_remember_client_id(github._client_id)
		signed_in = true
		code_label.text = ""
		code_area.visible = false
		signout_button.visible = true
		sign_in_button.visible = false
		client_id_input.visible = false
		client_id_label.visible = false
		account_title.text = "GitHub connected"
		account_hint.text = "Could not save login securely; it may not survive restart." if persistence_failed else "Your session is ready. Choose a build to launch."
		_update_actions()
	)
	github.builds_ready.connect(_show_builds)
	github.session_rotated.connect(_schedule_backup)
	github.persistence_error.connect(func():
		persistence_failed = true
		account_hint.text = "Could not save login securely. This session may not survive restart."
	)
	github.session_expired.connect(func():
		_sign_out()
		status.text = "Sign-in expired or could not be refreshed. Sign in again."
	)
	var update_timer := Timer.new()
	update_timer.wait_time = 300.0
	update_timer.autostart = true
	update_timer.timeout.connect(func():
		if signed_in and not downloading and not launcher_busy and not recovery_busy and not recovery_dirty and launcher_update_path.is_empty():
			launcher_checked = false
			_prefetch_attempted = false
			github.refresh_builds()
	)
	add_child(update_timer)
	resized.connect(_update_columns)
	_update_columns()
	_update_actions()
	if github.restore_saved_session():
		github.authorized.emit()
		if not github.session_store.recovery().is_empty():
			_schedule_backup()
		status.text = "Restoring saved session and checking builds…"
		github.refresh_builds()

func _update_columns() -> void:
	if is_instance_valid(columns):
		columns.columns = 2 if size.x >= 800.0 else 1

func _box(color: Color, border: Color, radius: int, padding: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

func _label(text: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _button(text: String, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16)
	var normal := ACCENT if primary else Color(0.13, 0.15, 0.19)
	var foreground := BG if primary else INK
	button.add_theme_color_override("font_color", foreground)
	button.add_theme_color_override("font_hover_color", foreground)
	button.add_theme_color_override("font_pressed_color", foreground)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("normal", _box(normal, normal if primary else BORDER, 8, 10))
	button.add_theme_stylebox_override("hover", _box(normal.lightened(0.1), ACCENT, 8, 10))
	button.add_theme_stylebox_override("pressed", _box(normal.darkened(0.12), ACCENT, 8, 10))
	button.add_theme_stylebox_override("disabled", _box(Color(0.12, 0.13, 0.15), BORDER, 8, 10))
	button.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), ACCENT, 8))
	return button

func _card() -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _box(CARD, BORDER, 14, 20))
	return card

func _card_content(card: PanelContainer) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	return box

# Only the public client ID is saved, and only after successful authentication.
# Never store a token, device code, client secret or other credential here.
func _remember_client_id(client_id: String) -> void:
	if client_id.is_empty():
		return
	var config := ConfigFile.new()
	config.set_value("github_app", "client_id", client_id)
	config.save(settings_path)

func _load_client_id() -> void:
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return
	var value = config.get_value("github_app", "client_id", "")
	if value is String and value.length() <= 100:
		client_id_input.text = value

func _start_sign_in() -> void:
	persistence_failed = false
	launcher_checked = false
	_prefetch_attempted = false
	signed_in = false
	code_label.text = ""
	code_area.visible = false
	build_list.clear()
	approved_builds.clear()
	signout_button.visible = false
	sign_in_button.visible = true
	client_id_input.visible = true
	client_id_label.visible = true
	account_title.text = "Connect to GitHub"
	account_hint.text = "Enter your GitHub App client ID, then sign in with a device code."
	_update_actions()
	github.start_sign_in(client_id_input.text)

func _sign_out(forget_saved := true) -> void:
	var forgotten: bool = github.sign_out(forget_saved)
	recovery_dirty = false
	_backup_again = false
	launcher_checked = false
	_prefetch_attempted = false
	launcher_update_path = ""
	launcher_install_button.visible = false
	recovery_phrase.clear()
	recovery_confirm.clear()
	signed_in = false
	build_list.clear()
	approved_builds.clear()
	code_label.text = ""
	code_area.visible = false
	signout_button.visible = false
	sign_in_button.visible = true
	client_id_input.visible = true
	client_id_label.visible = true
	account_title.text = "Connect to GitHub"
	account_hint.text = "Enter your GitHub App client ID, then sign in with a device code."
	status.text = "Signed out." if forgotten else "Signed out of this session, but secure storage could not be cleared."
	_update_actions()

func _update_actions() -> void:
	if not is_instance_valid(launch_button) or not is_instance_valid(refresh_button):
		return
	refresh_button.disabled = not signed_in or downloading or recovery_busy or launcher_busy
	launch_button.disabled = not signed_in or downloading or recovery_busy or recovery_dirty or launcher_busy or build_list.get_selected_items().is_empty()
	create_recovery_button.disabled = not signed_in or recovery_native == null or downloading or recovery_busy or launcher_busy
	import_recovery_button.disabled = signed_in or recovery_native == null or downloading or recovery_busy or launcher_busy
	retry_recovery_button.disabled = not signed_in or not recovery_dirty or recovery_busy
	signout_button.disabled = recovery_busy or launcher_busy
	launcher_install_button.disabled = launcher_busy or recovery_busy or recovery_dirty or launcher_update_path.is_empty()

func _open_picker() -> void:
	picker.popup_centered_ratio(0.85)

func _launch_pack(path: String) -> void:
	if recovery_busy or recovery_dirty or launcher_busy:
		status.text = "Finish the current update before launching."
		return
	if pack_loaded:
		status.text = "Restart the host before loading a different pack."
		return
	# Clear login state before mounting any executable game resources.
	github.sign_out()
	if not ProjectSettings.load_resource_pack(path, false):
		# A bad pack must not delete a valid saved login.
		if github.restore_saved_session():
			github.authorized.emit()
			if not github.session_store.recovery().is_empty():
				_schedule_backup()
			github.refresh_builds()
		else:
			_sign_out(false)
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
		build_list.add_item("%s  ·  %s  ·  %s" % [build.branch, build.sha.left(10), build.created_at])
	if not builds.is_empty():
		build_list.select(0)
	_update_actions()
	_maybe_check_launcher_update()

func _download_selected() -> void:
	if downloading or launcher_busy or recovery_busy or recovery_dirty or pack_loaded or not signed_in:
		return
	var selected := build_list.get_selected_items()
	if selected.is_empty() or selected[0] >= approved_builds.size():
		status.text = "Select a build first."
		return
	downloading = true
	_update_actions()
	var selected_build: Dictionary = approved_builds[selected[0]]
	var path := _cached_pack(selected_build)
	if path.is_empty():
		path = await github.download_build(selected_build)
		if not path.is_empty():
			_remember_pack(selected_build, path)
	downloading = false
	_update_actions()
	if not path.is_empty():
		if recovery_busy or recovery_dirty:
			status.text = "Build downloaded. Update the recovery file before launching."
		else:
			_launch_pack(path)

func _choose_recovery_create() -> void:
	if recovery_phrase.text.length() < 16 or recovery_phrase.text.length() > 256 or recovery_phrase.text != recovery_confirm.text:
		recovery_status.text = "Enter the same recovery phrase twice; use at least 16 characters."
		return
	if github._refresh_token.is_empty():
		recovery_status.text = "This GitHub session has no refresh token and cannot use a recovery file."
		return
	if not recovery_native.selectRecoveryDocument(true):
		recovery_status.text = "Could not open the Android file picker."

func _choose_recovery_open() -> void:
	if recovery_phrase.text.length() < 16 or recovery_phrase.text.length() > 256:
		recovery_status.text = "Enter your recovery phrase before selecting your file."
		return
	if not recovery_native.selectRecoveryDocument(false):
		recovery_status.text = "Could not open the Android file picker."

func _recovery_document_selected(mode: String, uri: String) -> void:
	if uri.is_empty():
		recovery_status.text = "No writable recovery file selected, or its provider does not support persistent access."
		return
	var phrase := recovery_phrase.text
	if mode == "create":
		if not signed_in or not github.session_store.set_recovery(uri, phrase):
			recovery_status.text = "Could not securely configure recovery. Try again."
			return
		recovery_phrase.clear()
		recovery_confirm.clear()
		_schedule_backup()
	elif mode == "open" and not signed_in:
		recovery_busy = true
		_update_actions()
		recovery_status.text = "Reading and unlocking the recovery file…"
		var native := recovery_native
		var thread := Thread.new()
		var task := func():
			var encoded: String = native.readRecovery(uri)
			if encoded.is_empty():
				return {"ok": false}
			return SessionVault.open(phrase, Marshalls.base64_to_raw(encoded))
		if thread.start(task) != OK:
			recovery_busy = false
			recovery_status.text = "Could not start recovery."
			_update_actions()
			return
		while thread.is_alive():
			await get_tree().create_timer(0.15).timeout
		var result: Dictionary = thread.wait_to_finish()
		if not result.get("ok", false):
			recovery_busy = false
			recovery_status.text = "Could not unlock the recovery file. Check the phrase and file."
			_update_actions()
			return
		recovery_status.text = "Checking the recovered session with GitHub…"
		if not await github.restore_recovery(result.record):
			recovery_busy = false
			recovery_status.text = "Cannot reach GitHub. Reconnect and retry; the recovery file was not changed." if github._refresh_issue == "offline" else "GitHub could not restore this session. It may have expired or been revoked. Sign in again."
			_update_actions()
			return
		if not github.session_store.set_recovery(uri, phrase):
			recovery_busy = false
			recovery_status.text = "Signed in, but recovery could not be saved. The old file may no longer work."
			_update_actions()
			return
		recovery_phrase.clear()
		recovery_confirm.clear()
		recovery_busy = false
		_schedule_backup()

func _schedule_backup() -> void:
	if github.session_store == null or recovery_native == null:
		return
	var metadata: Dictionary = github.session_store.recovery()
	if metadata.is_empty():
		return
	recovery_dirty = true
	if recovery_busy:
		_backup_again = true
		_update_actions()
		return
	_run_backup(metadata)

func _run_backup(metadata: Dictionary) -> void:
	var record := {"client_id": github._client_id, "refresh_token": github._refresh_token}
	if record.client_id.is_empty() or record.refresh_token.is_empty():
		recovery_status.text = "Cannot update the recovery file without a refresh token."
		_update_actions()
		return
	recovery_busy = true
	_backup_again = false
	recovery_status.text = "Encrypting and updating your recovery file… Keep the app open."
	_update_actions()
	var native := recovery_native
	var generation: int = github._generation
	var thread := Thread.new()
	_recovery_thread = thread
	var task := func():
		var sealed: Dictionary = SessionVault.seal(metadata.phrase, record)
		if not sealed.get("ok", false):
			return false
		return native.writeRecovery(metadata.uri, Marshalls.raw_to_base64(sealed.bytes))
	if thread.start(task) != OK:
		recovery_busy = false
		recovery_status.text = "Could not start the recovery backup. Tap retry."
		_update_actions()
		return
	while thread.is_alive():
		await get_tree().create_timer(0.15).timeout
	var success: bool = thread.wait_to_finish()
	_recovery_thread = null
	recovery_busy = false
	if generation != github._generation or not signed_in:
		recovery_dirty = false
		recovery_status.text = "Session changed during backup; the recovery file may no longer be valid."
		_update_actions()
		return
	if _backup_again:
		_schedule_backup()
		return
	recovery_dirty = not success
	recovery_status.text = "Recovery file updated. Keep it and your phrase safe." if success else "Recovery update failed. The file may be unusable or out of date; tap retry or choose another location."
	_update_actions()
	if success:
		if not launcher_update_path.is_empty():
			_install_launcher_update()
		else:
			_maybe_check_launcher_update()

static func _newer_launcher_build(builds: Array, installed: int) -> Dictionary:
	if installed <= 0:
		return {}
	var newest: Dictionary = {}
	for build in builds:
		var number := int(build.get("run_number", 0))
		if number > 0 and number < 2100000000 and number + 1 > installed and (newest.is_empty() or number > int(newest.run_number)):
			newest = build
	return newest

func _maybe_check_launcher_update() -> void:
	if launcher_checked or launcher_busy or recovery_busy or recovery_dirty or not signed_in or recovery_native == null:
		return
	var installed: int = int(recovery_native.installedVersion())
	var candidate := _newer_launcher_build(approved_builds, installed)
	if candidate.is_empty():
		launcher_checked = true
		launcher_status.text = "Launcher is up to date." if installed > 0 else "Unable to check the installed launcher version."
		_maybe_prefetch_latest()
		return
	launcher_checked = true
	launcher_busy = true
	launcher_status.text = "Checking for a launcher update…"
	_update_actions()
	var path: String = await github.download_launcher_update(candidate)
	launcher_busy = false
	if not signed_in:
		_update_actions()
		return
	if path.is_empty():
		launcher_status.text = "No compatible launcher update available. Game builds remain available."
		_update_actions()
		_maybe_prefetch_latest()
		return
	launcher_update_path = path
	launcher_install_button.visible = true
	launcher_status.text = "A launcher update is ready. Android will ask you to approve installation."
	_update_actions()
	_install_launcher_update()

func _install_launcher_update() -> void:
	if launcher_update_path.is_empty() or recovery_busy or recovery_dirty or launcher_busy:
		return
	launcher_busy = true
	launcher_install_failed = false
	_update_actions()
	launcher_status.text = "Checking launcher signature and opening Android installer…"
	var native := recovery_native
	var path := ProjectSettings.globalize_path(launcher_update_path)
	var thread := Thread.new()
	if thread.start(func(): return native.installLauncherUpdate(path)) != OK:
		launcher_busy = false
		launcher_status.text = "Could not start the installer. Try again."
		_update_actions()
		return
	while thread.is_alive():
		await get_tree().create_timer(0.15).timeout
	var result: String = thread.wait_to_finish()
	launcher_busy = false
	if launcher_install_failed:
		launcher_status.text = "Android could not open the installer or installation settings."
		_update_actions()
		return
	match result:
		"installer_opened":
			launcher_status.text = "Approve the update in Android's installer. Your app data is retained by an in-place update."
		"permission_required":
			launcher_status.text = "Allow installs from this app in Android settings, return here, then tap Install launcher update."
		"wrong_signer":
			launcher_status.text = "This update has a different signing key. It cannot be installed over this launcher."
		"not_newer":
			launcher_status.text = "The downloaded launcher is not newer than the installed version."
		_:
			launcher_status.text = "Android could not open the launcher update. Try again."
	_update_actions()

func _cached_pack(build: Dictionary) -> String:
	var config := ConfigFile.new()
	var path := "user://kyrven-downloaded.pck"
	if config.load(cache_settings_path) != OK or not FileAccess.file_exists(path):
		return ""
	if int(config.get_value("pack", "run_id", 0)) != int(build.get("id", 0)) or str(config.get_value("pack", "revision", "")) != str(build.get("sha", "")):
		return ""
	var expected: String = str(config.get_value("pack", "sha256", ""))
	if expected.length() != 64 or FileAccess.get_sha256(path) != expected:
		return ""
	return path

func _remember_pack(build: Dictionary, path: String) -> void:
	var hash := FileAccess.get_sha256(path)
	if hash.length() != 64:
		return
	var config := ConfigFile.new()
	config.set_value("pack", "run_id", int(build.get("id", 0)))
	config.set_value("pack", "revision", str(build.get("sha", "")))
	config.set_value("pack", "sha256", hash)
	config.save(cache_settings_path)

func _maybe_prefetch_latest() -> void:
	if _prefetch_attempted or downloading or launcher_busy or recovery_busy or recovery_dirty or not signed_in or recovery_native == null or approved_builds.is_empty():
		return
	_prefetch_attempted = true
	var latest: Dictionary = approved_builds[0]
	if not _cached_pack(latest).is_empty():
		return
	downloading = true
	_update_actions()
	var path: String = await github.download_build(latest)
	downloading = false
	if signed_in and not path.is_empty():
		_remember_pack(latest, path)
		status.text = "Latest game build is ready. Tap Download & Launch to play."
	_update_actions()
