extends SceneTree
const Client = preload("res://github_client.gd")

class FakeClient extends Client:
	var archive: PackedByteArray
	var sha := "a".repeat(40)
	var leaked := false
	func _request(_url: String, _method: HTTPClient.Method, _body := "", authenticated := false) -> Dictionary:
		if not authenticated:
			return {"ok": false}
		return {"ok": true, "status": 200, "data": {"artifacts": [{"name": "kyrven-host-update-" + sha, "expired": false, "id": 123}]}}
	func _raw_request(url: String, authenticated: bool) -> Dictionary:
		if authenticated:
			return {"ok": true, "status": 302, "headers": ["Location: https://fixture.blob.core.windows.net/update"]}
		if not url.begins_with("https://fixture.blob.core.windows.net/"):
			leaked = true
			return {"ok": false}
		return {"ok": true, "status": 200, "body": archive}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var fake := FakeClient.new()
	root.add_child(fake)
	fake.access_token = "test-token"
	var apk_path := "user://fixture.apk"
	var file := FileAccess.open(apk_path, FileAccess.WRITE)
	file.store_buffer("fake signed package fixture".to_utf8_buffer())
	file.close()
	var digest := FileAccess.get_sha256(apk_path)
	var zip_path := "user://fixture-update.zip"
	var zip := ZIPPacker.new()
	if zip.open(zip_path) != OK:
		quit(1)
		return
	var contents := {
		"kyrven-test-host-arm64.apk": FileAccess.get_file_as_bytes(apk_path),
		"SHA256SUMS.txt": (digest + "  kyrven-test-host-arm64.apk\n").to_utf8_buffer(),
		"revision.txt": ("branch\n" + fake.sha + "\n").to_utf8_buffer(),
	}
	for name in contents:
		zip.start_file(name)
		zip.write_file(contents[name])
		zip.close_file()
	zip.close()
	fake.archive = FileAccess.get_file_as_bytes(zip_path)
	var result := await fake.download_launcher_update({"id": 100, "sha": fake.sha})
	if result.is_empty() or fake.leaked or FileAccess.get_sha256(result) != digest:
		printerr("FAIL: launcher artifact download and checksum")
		quit(1)
		return
	# Revision mismatch must not install even if the artifact name matches.
	fake.sha = "b".repeat(40)
	if not (await fake.download_launcher_update({"id": 100, "sha": fake.sha})).is_empty():
		printerr("FAIL: launcher revision mismatch")
		quit(1)
		return
	for path in [apk_path, zip_path, result]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Launcher update artifact tests passed")
	quit(0)
