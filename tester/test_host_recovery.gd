extends SceneTree
const Client = preload("res://github_client.gd")
const Store = preload("res://android_session_store.gd")

class FakeNative extends RefCounted:
	var local := ""
	var external := ""
	var fail_write := false
	func saveSession(value: String) -> bool:
		local = value
		return true
	func readSession() -> String:
		return local
	func clearSession() -> bool:
		local = ""
		return true
	func writeRecovery(_uri: String, value: String) -> bool:
		if fail_write:
			return false
		external = value
		return true
	func readRecovery(_uri: String) -> String:
		return external
	func installedVersion() -> int:
		return 0

class FakeClient extends Client:
	func _request(_url: String, _method: HTTPClient.Method, _body := "", _authenticated := false) -> Dictionary:
		return {"ok": true, "status": 200, "data": {"access_token": "new-access", "refresh_token": "new-refresh", "expires_in": 3600}}
	func refresh_builds() -> void:
		pass

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var host = load("res://host.tscn").instantiate()
	host.settings_path = "user://recovery-test-settings.cfg"
	root.add_child(host)
	var old: Node = host.github
	var fake := FakeClient.new()
	host.add_child(fake)
	for signal_name in ["message", "device_code_ready", "authorized", "builds_ready", "session_rotated", "session_expired", "persistence_error"]:
		for connection in old.get_signal_connection_list(signal_name):
			fake.connect(signal_name, connection.callable)
	old.queue_free()
	var native := FakeNative.new()
	fake.session_store = Store.new(native)
	host.github = fake
	host.recovery_native = native
	fake._client_id = "public-client-id"
	fake.access_token = "old-access"
	fake._refresh_token = "old-refresh"
	fake._set_expiry({"expires_in": 3600})
	fake._save_session()
	fake.authorized.emit()
	host.recovery_phrase.text = "correct long recovery phrase"
	host._recovery_document_selected("create", "content://example/backup")
	if not host.recovery_busy or not host.launch_button.disabled:
		printerr("FAIL: recovery update must block launch")
		quit(1)
		return
	while host.recovery_busy:
		await create_timer(0.1).timeout
	if host.recovery_dirty or native.external.is_empty() or Marshalls.base64_to_raw(native.external).get_string_from_utf8().contains("old-refresh"):
		printerr("FAIL: write encrypted recovery file")
		quit(1)
		return
	var first := native.external
	native.fail_write = true
	host._schedule_backup()
	while host.recovery_busy:
		await create_timer(0.1).timeout
	if not host.recovery_dirty or not host.launch_button.disabled or native.external != first:
		printerr("FAIL: failed provider update must block launch and warn")
		quit(1)
		return
	native.fail_write = false
	host._schedule_backup()
	while host.recovery_busy:
		await create_timer(0.1).timeout
	if host.recovery_dirty or native.external == first:
		printerr("FAIL: retry recovery update")
		quit(1)
		return
	first = native.external
	host._sign_out()
	if not native.local.is_empty():
		printerr("FAIL: sign out must remove local session")
		quit(1)
		return
	host.recovery_phrase.text = "wrong long recovery phrase"
	await host._recovery_document_selected("open", "content://example/backup")
	if host.signed_in or native.external != first:
		printerr("FAIL: wrong recovery phrase must not restore or overwrite")
		quit(1)
		return
	host.recovery_phrase.text = "correct long recovery phrase"
	await host._recovery_document_selected("open", "content://example/backup")
	while host.recovery_busy:
		await create_timer(0.1).timeout
	if not host.signed_in or fake._refresh_token != "new-refresh" or host.recovery_dirty or native.external == first:
		printerr("FAIL: restore must rotate and rewrite recovery file")
		quit(1)
		return
	var vault = load("res://session_vault.gd")
	var opened: Dictionary = vault.open("correct long recovery phrase", Marshalls.base64_to_raw(native.external))
	if not opened.get("ok", false) or opened.record.refresh_token != "new-refresh":
		printerr("FAIL: recovery file must contain rotated token")
		quit(1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(host.settings_path))
	print("Experimental recovery flow passed with simulated GitHub and document provider")
	quit(0)
