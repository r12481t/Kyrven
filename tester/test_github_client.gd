extends SceneTree

const Client = preload("res://github_client.gd")

func _initialize() -> void:
	if "DNS" not in Client._device_error({"network_result": HTTPRequest.RESULT_CANT_RESOLVE}) or "404" not in Client._device_error({"status": 404}) or "timed out" not in Client._device_error({"network_result": HTTPRequest.RESULT_TIMEOUT}):
		printerr("FAIL: safe device sign-in diagnostics")
		quit(1)
		return
	var sha := "a".repeat(40)
	var values := Client.approved_builds({"workflow_runs": [
		{"actor": {"login": "r12481t"}, "conclusion": "success", "head_branch": "test", "head_sha": sha, "id": 42, "created_at": "2026-01-01"},
		{"actor": {"login": "r12481t"}, "conclusion": "success", "head_branch": "newer", "head_sha": sha, "id": 46, "created_at": "2026-02-01"},
		{"actor": {"login": "someone-else"}, "conclusion": "success", "head_branch": "test", "head_sha": sha, "id": 43},
		{"actor": {"login": "r12481t"}, "conclusion": "failure", "head_branch": "test", "head_sha": sha, "id": 44},
		{"actor": {"login": "r12481t"}, "conclusion": "success", "head_branch": "test", "head_sha": "invalid", "id": 45},
	]})
	if values.size() != 2 or values[0].id != 46 or values[1].id != 42:
		printerr("FAIL: approved build filtering")
		quit(1)
		return
	if not Client.approved_builds({"workflow_runs": "bad"}).is_empty():
		printerr("FAIL: invalid run list")
		quit(1)
		return
	if not Client._safe_storage_url("https://example.blob.core.windows.net/a?sig=x") or Client._safe_storage_url("https://example.blob.core.windows.net.evil.com/a") or Client._safe_storage_url("https://example.blob.core.windows.net@evil.com/a"):
		printerr("FAIL: artifact storage host validation")
		quit(1)
		return
	if not Client._raw_response_ok(HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED, 302, true) or Client._raw_response_ok(HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED, 302, false):
		printerr("FAIL: secure redirect handling")
		quit(1)
		return
	var zip := ZIPPacker.new()
	var path := "user://test-archive.zip"
	if zip.open(path) != OK:
		quit(1)
		return
	for name in ["kyrven-android-test.pck", "SHA256SUMS.txt", "revision.txt"]:
		zip.start_file(name)
		zip.write_file("sample".to_utf8_buffer())
		zip.close_file()
	zip.close()
	var bytes := FileAccess.get_file_as_bytes(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not Client._safe_archive(bytes) or Client._safe_archive(bytes, "kyrven-test-host-arm64.apk") or Client._safe_archive(PackedByteArray([1, 2, 3])):
		printerr("FAIL: archive validation")
		quit(1)
		return
	if zip.open(path) != OK:
		quit(1)
		return
	for name in ["kyrven-test-host-arm64.apk", "SHA256SUMS.txt", "revision.txt"]:
		zip.start_file(name)
		zip.write_file("sample".to_utf8_buffer())
		zip.close_file()
	zip.close()
	bytes = FileAccess.get_file_as_bytes(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not Client._safe_archive(bytes, "kyrven-test-host-arm64.apk") or Client._safe_archive(bytes):
		printerr("FAIL: launcher update archive validation")
		quit(1)
		return
	print("GitHub build filtering and archive checks passed")
	quit(0)
