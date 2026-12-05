extends SceneTree

const Client = preload("res://github_client.gd")

class FakeClient extends Client:
	var calls := 0
	var reply := {}
	func _request(_url: String, _method: HTTPClient.Method, _body := "", _authenticated := false) -> Dictionary:
		calls += 1
		return reply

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
	print("In-memory session refresh tests passed")
	quit(0)
