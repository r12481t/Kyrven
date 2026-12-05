extends SceneTree

const Client = preload("res://github_client.gd")
const AndroidStore = preload("res://android_session_store.gd")

class FakeClient extends Client:
	var calls := 0
	var reply := {}
	func _request(_url: String, _method: HTTPClient.Method, _body := "", _authenticated := false) -> Dictionary:
		calls += 1
		return reply

class FakeNative extends RefCounted:
	var data := ""
	func saveSession(value: String) -> bool:
		data = value
		return true
	func readSession() -> String:
		return data
	func clearSession() -> bool:
		data = ""
		return true

class FakeStore extends RefCounted:
	var record := {}
	var fail_write := false
	func write_session(value: Dictionary) -> bool:
		if fail_write:
			return false
		record = value.duplicate(true)
		return true
	func read_session() -> Dictionary:
		return record.duplicate(true)
	func clear_session() -> bool:
		record = {}
		return true

class DelayedClient extends Client:
	signal respond
	var calls := 0
	func _request(_url: String, _method: HTTPClient.Method, _body := "", _authenticated := false) -> Dictionary:
		calls += 1
		await respond
		return {"ok": true, "status": 200, "data": {"access_token": "new-access", "refresh_token": "new-refresh", "expires_in": 3600}}

func _attempt(client: Node, output: Dictionary, name: String) -> void:
	output[name] = await client._ensure_access()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var client = FakeClient.new()
	root.add_child(client)
	client.access_token = "test-access"
	client._refresh_token = "test-refresh"
	client._client_id = "test-client"
	client._expires_at = Time.get_ticks_msec() + 60000
	if not await client._ensure_access() or client.calls != 0:
		printerr("FAIL: valid session should not refresh")
		quit(1)
		return
	client._expires_at = 1
	client.reply = {"ok": true, "status": 200, "data": {"access_token": "rotated-access", "refresh_token": "rotated-refresh", "expires_in": 3600}}
	if not await client._ensure_access() or client.calls != 1 or client.access_token != "rotated-access" or client._refresh_token != "rotated-refresh":
		printerr("FAIL: expired session did not rotate both tokens")
		quit(1)
		return
	client._expires_at = 1
	client.reply = {"ok": false}
	if await client._ensure_access() or not client.access_token.is_empty() or not client._refresh_token.is_empty():
		printerr("FAIL: failed refresh must discard the ambiguous session")
		quit(1)
		return
	client.access_token = "test-access"
	client._refresh_token = "test-refresh"
	client._client_id = "test-client"
	client.sign_out()
	if not client.access_token.is_empty() or not client._refresh_token.is_empty() or not client._client_id.is_empty():
		printerr("FAIL: sign-out left session credentials in the client")
		quit(1)
		return
	var native := FakeNative.new()
	var adapter := AndroidStore.new(native)
	if not adapter.write_session({"version": 1}) or adapter.read_session().get("version") != 1 or not adapter.clear_session() or not adapter.read_session().is_empty():
		printerr("FAIL: native storage adapter")
		quit(1)
		return
	adapter.write_session({"version": 1})
	if not adapter.set_recovery("content://provider/document/1", "strong recovery phrase"):
		printerr("FAIL: configure encrypted recovery metadata")
		quit(1)
		return
	var again := AndroidStore.new(native)
	if again.read_session().get("version") != 1 or again.recovery().get("uri") != "content://provider/document/1":
		printerr("FAIL: restore recovery metadata")
		quit(1)
		return
	again.write_session({"version": 1, "access_token": "rotated"})
	var after_rotate := AndroidStore.new(native)
	after_rotate.read_session()
	if after_rotate.recovery().get("phrase") != "strong recovery phrase":
		printerr("FAIL: token rotation must retain recovery metadata")
		quit(1)
		return
	native.data = "not valid json"
	if not adapter.read_session().is_empty():
		printerr("FAIL: native storage must reject malformed records")
		quit(1)
		return
	var store := FakeStore.new()
	var saved = FakeClient.new()
	root.add_child(saved)
	saved.session_store = store
	saved._client_id = "test-client"
	saved.access_token = "saved-access"
	saved._refresh_token = "saved-refresh"
	saved._set_expiry({"expires_in": 3600})
	if not saved._save_session():
		printerr("FAIL: save session")
		quit(1)
		return
	saved.sign_out()
	if not saved.restore_saved_session() or saved.access_token != "saved-access" or not await saved._ensure_access():
		printerr("FAIL: restore session without signing in")
		quit(1)
		return
	saved._expires_at = 1
	saved.reply = {"ok": true, "status": 200, "data": {"access_token": "new-access", "refresh_token": "new-refresh", "expires_in": 3600}}
	if not await saved._ensure_access() or store.record.get("refresh_token") != "new-refresh":
		printerr("FAIL: rotation must update saved credentials")
		quit(1)
		return
	saved._expires_at = 1
	store.fail_write = true
	if not await saved._ensure_access() or not store.record.is_empty():
		printerr("FAIL: failed rotation persistence must discard stale saved credentials")
		quit(1)
		return
	store.fail_write = false
	saved._save_session()
	saved._expires_at = 1
	saved.reply = {"ok": false, "network_result": HTTPRequest.RESULT_CANT_RESOLVE}
	if await saved._ensure_access() or store.record.is_empty() or saved._refresh_issue != "offline" or saved._refresh_token.is_empty():
		printerr("FAIL: offline refresh must preserve saved session for retry")
		quit(1)
		return
	saved.reply = {"ok": false}
	if await saved._ensure_access() or not store.record.is_empty():
		printerr("FAIL: ambiguous refresh must discard saved stale credentials")
		quit(1)
		return
	saved._client_id = "test-client"
	saved.access_token = "saved-access"
	saved._refresh_token = "saved-refresh"
	saved._set_expiry({"expires_in": 3600})
	saved._save_session()
	saved.sign_out(true)
	if not store.record.is_empty():
		printerr("FAIL: explicit sign out must forget saved credentials")
		quit(1)
		return
	var recovered = FakeClient.new()
	root.add_child(recovered)
	recovered.reply = {"ok": true, "status": 200, "data": {"access_token": "recovered-access", "refresh_token": "recovered-refresh", "expires_in": 3600}}
	if not await recovered.restore_recovery({"client_id": "test-client", "refresh_token": "old-refresh"}) or recovered._refresh_token != "recovered-refresh":
		printerr("FAIL: restore recovery and rotate refresh token")
		quit(1)
		return
	var concurrent = DelayedClient.new()
	root.add_child(concurrent)
	concurrent.access_token = "test-access"
	concurrent._refresh_token = "test-refresh"
	concurrent._client_id = "test-client"
	concurrent._expires_at = 1
	var output := {}
	_attempt(concurrent, output, "first")
	_attempt(concurrent, output, "second")
	if concurrent.calls != 1:
		printerr("FAIL: concurrent requests must share a refresh")
		quit(1)
		return
	concurrent.respond.emit()
	await process_frame
	if not output.get("first", false) or not output.get("second", false) or concurrent.calls != 1:
		printerr("FAIL: shared refresh did not resume all waiters")
		quit(1)
		return
	concurrent._expires_at = 1
	_attempt(concurrent, output, "cancelled")
	concurrent.sign_out()
	concurrent.respond.emit()
	await process_frame
	if output.get("cancelled", true) or not concurrent.access_token.is_empty() or not concurrent._refresh_token.is_empty():
		printerr("FAIL: sign-out must not be undone by a pending refresh")
		quit(1)
		return
	print("In-memory session refresh tests passed")
	quit(0)
