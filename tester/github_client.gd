extends Node
## GitHub App device sign-in. Persistence requires an explicitly supplied secure store.
signal message(text: String)
signal device_code_ready(code: String)
signal builds_ready(builds: Array)
signal authorized
signal refresh_completed
signal session_expired
signal persistence_error
signal session_rotated

const API := "https://api.github.com"
const REPOSITORY := "/repos/r12481t/Kyrven"
const LOGIN := "https://github.com/login"
const OWNER := "r12481t"
var access_token := ""
var _refresh_token := ""
var _client_id := ""
var _expires_at := 0
var _refreshing := false
var _generation := 0
var _refresh_issue := ""
# The host may inject an authenticated, encrypted store implementing
# read_session(), write_session(Dictionary) -> bool, and clear_session().
# No plain-file fallback is permitted.
var session_store: RefCounted
var _expires_unix := 0

func sign_out(forget_saved := false) -> bool:
	var forgotten := true
	if forget_saved and session_store != null:
		forgotten = bool(session_store.clear_session())
	_generation += 1
	access_token = ""
	_refresh_token = ""
	_client_id = ""
	_expires_at = 0
	_expires_unix = 0
	_refresh_issue = ""
	return forgotten

func _request(url: String, method: HTTPClient.Method, body := "", authenticated := false) -> Dictionary:
	# Never follow redirects with an Authorization header, and only send it to
	# the fixed GitHub API origin. Device requests go only to the login origin.
	if authenticated and not url.begins_with(API + REPOSITORY + "/"):
		return {"ok": false, "error": "Unexpected API address"}
	if not authenticated and not url.begins_with(LOGIN + "/"):
		return {"ok": false, "error": "Unexpected login address"}
	var request := HTTPRequest.new()
	request.timeout = 20.0
	request.max_redirects = 0
	request.body_size_limit = 1048576
	add_child(request)
	var headers := PackedStringArray(["Accept: application/json", "User-Agent: Kyrven-Test-Host", "X-GitHub-Api-Version: 2022-11-28"])
	if authenticated:
		if access_token.is_empty():
			request.queue_free()
			return {"ok": false, "error": "Not signed in"}
		headers.append("Authorization: Bearer " + access_token)
	else:
		headers.append("Content-Type: application/x-www-form-urlencoded")
	var error := request.request(url, headers, method, body)
	if error != OK:
		request.queue_free()
		return {"ok": false, "error": "Could not start network request", "network_result": HTTPRequest.RESULT_REQUEST_FAILED}
	var response: Array = await request.request_completed
	request.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "error": "Network request failed", "network_result": int(response[0])}
	var parsed: Variant = JSON.parse_string(response[3].get_string_from_utf8())
	if not parsed is Dictionary:
		return {"ok": false, "error": "Invalid GitHub response", "status": int(response[1])}
	return {"ok": true, "status": response[1], "data": parsed}

static func _device_error(result: Dictionary) -> String:
	# Display only fixed messages and numeric status, never response bodies,
	# device codes, client IDs, signed URLs, or tokens.
	var network_result: int = int(result.get("network_result", -1))
	match network_result:
		HTTPRequest.RESULT_CANT_RESOLVE:
			return "Cannot find github.com (DNS). Check your internet connection."
		HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CONNECTION_ERROR, HTTPRequest.RESULT_NO_RESPONSE:
			return "Cannot connect to GitHub. Check internet access or try another network."
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "Secure connection to GitHub failed. Check your phone date and network."
		HTTPRequest.RESULT_TIMEOUT:
			return "GitHub request timed out. Check internet access or try another network."
	var status: int = int(result.get("status", 0))
	if status == 404:
		return "GitHub returned 404. Check the Client ID and enable Device Flow in the GitHub App settings."
	if status == 403 or status == 429:
		return "GitHub refused the request (HTTP %d). Try again later and check App settings." % status
	if status > 0:
		return "GitHub returned HTTP %d. Check the Client ID and Device Flow setting." % status
	return "Could not start the network request. Check internet access and try again."

func start_sign_in(client_id: String) -> void:
	sign_out()
	var generation := _generation
	client_id = client_id.strip_edges()
	var regex := RegEx.new()
	regex.compile("^[A-Za-z0-9_.-]{8,100}$")
	if regex.search(client_id) == null:
		message.emit("Enter the GitHub App client ID (not a secret or token).")
		return
	message.emit("Requesting a GitHub device code…")
	var result: Dictionary = await _request(LOGIN + "/device/code", HTTPClient.METHOD_POST, "client_id=" + client_id.uri_encode())
	if generation != _generation:
		return
	if not result.ok or result.status != 200:
		message.emit(_device_error(result))
		return
	var data: Dictionary = result.data
	var device_code: String = str(data.get("device_code", ""))
	var user_code: String = str(data.get("user_code", ""))
	var duration := clampi(int(data.get("expires_in", 0)), 0, 1800)
	var interval := clampi(int(data.get("interval", 5)), 5, 60)
	if device_code.is_empty() or user_code.is_empty() or duration == 0:
		message.emit("GitHub did not return a device code. Check that Device Flow is enabled for this app.")
		return
	device_code_ready.emit(user_code)
	message.emit("Open github.com/login/device and enter the displayed code.")
	var deadline := Time.get_ticks_msec() + duration * 1000
	while generation == _generation and Time.get_ticks_msec() < deadline:
		await get_tree().create_timer(interval).timeout
		if generation != _generation:
			return
		var payload := "client_id=" + client_id.uri_encode() + "&device_code=" + device_code.uri_encode() + "&grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Adevice_code"
		result = await _request(LOGIN + "/oauth/access_token", HTTPClient.METHOD_POST, payload)
		if generation != _generation:
			return
		if not result.ok or result.status != 200:
			message.emit("GitHub sign-in failed; please try again.")
			return
		data = result.data
		var token: String = str(data.get("access_token", ""))
		if not token.is_empty():
			access_token = token
			_refresh_token = str(data.get("refresh_token", ""))
			_client_id = client_id
			_set_expiry(data)
			_save_session()
			message.emit("Signed in. Loading approved builds…")
			authorized.emit()
			refresh_builds()
			return
		var reason: String = str(data.get("error", ""))
		if reason == "slow_down":
			interval = mini(interval + 5, 60)
		elif reason != "authorization_pending":
			message.emit("Sign-in was declined or expired. Try again.")
			return
	message.emit("The device code expired. Try again.")

# GitHub App device-flow tokens can be refreshed without a client secret.
# Expiry is tracked against monotonic time while running and wall time only
# for restart recovery. A restart with a changed clock can cause a token to be
# treated as expired early; GitHub remains the authority on validity.
func _set_expiry(data: Dictionary) -> void:
	var seconds := int(data.get("expires_in", 0))
	var usable := clampi(seconds - 60, 0, 86400)
	_expires_at = Time.get_ticks_msec() + usable * 1000 if seconds > 0 else 0
	_expires_unix = int(Time.get_unix_time_from_system()) + usable if seconds > 0 else 0

func _save_session() -> bool:
	if session_store == null:
		return false
	if _client_id.is_empty() or access_token.is_empty():
		return false
	var record := {"version": 1, "client_id": _client_id, "access_token": access_token,
		"refresh_token": _refresh_token, "expires_unix": _expires_unix}
	if not session_store.write_session(record):
		# An older saved refresh token may have been invalidated by rotation.
		session_store.clear_session()
		persistence_error.emit()
		return false
	return true

# Restore locally without contacting GitHub. On the next API request, an
# expired token is refreshed through the normal serialized rotation path.
func restore_saved_session() -> bool:
	if session_store == null:
		return false
	var record: Variant = session_store.read_session()
	if not record is Dictionary or record.get("version") != 1:
		return false
	if not record.get("client_id") is String or not record.get("access_token") is String or not record.get("refresh_token") is String:
		return false
	var expiry = record.get("expires_unix")
	if not (expiry is int or expiry is float) or expiry < 0:
		return false
	if record.client_id.is_empty() or record.access_token.is_empty():
		return false
	sign_out()
	_client_id = record.client_id
	access_token = record.access_token
	_refresh_token = record.refresh_token
	_expires_unix = int(expiry)
	if _expires_unix == 0:
		_expires_at = 0
	else:
		var remaining := clampi(_expires_unix - int(Time.get_unix_time_from_system()), 0, 86400)
		_expires_at = Time.get_ticks_msec() + remaining * 1000
		# Tick zero is reserved for a token with no expiry.
		if _expires_at == 0:
			_expires_at = 1
	return true

func _ensure_access() -> bool:
	var generation := _generation
	if access_token.is_empty() and _refresh_token.is_empty():
		return false
	# Zero means the access token has no supplied expiry.
	if not access_token.is_empty() and (_expires_at == 0 or Time.get_ticks_msec() < _expires_at):
		return true
	if _refreshing:
		await refresh_completed
		return generation == _generation and not access_token.is_empty() and (_expires_at == 0 or Time.get_ticks_msec() < _expires_at)
	if _refresh_token.is_empty() or _client_id.is_empty():
		access_token = ""
		return false
	_refreshing = true
	_refresh_issue = ""
	var payload := "client_id=" + _client_id.uri_encode() + "&grant_type=refresh_token&refresh_token=" + _refresh_token.uri_encode()
	var result: Dictionary = await _request(LOGIN + "/oauth/access_token", HTTPClient.METHOD_POST, payload)
	var success := false
	if generation == _generation:
		if result.ok and result.status == 200:
			var data: Dictionary = result.data
			var new_access: String = str(data.get("access_token", ""))
			var new_refresh: String = str(data.get("refresh_token", ""))
			if not new_access.is_empty() and not new_refresh.is_empty():
				access_token = new_access
				_refresh_token = new_refresh
				_set_expiry(data)
				_save_session()
				success = true
				session_rotated.emit()
		if not success:
			# Failures before any connection/request was made cannot have consumed
			# the refresh token. Preserve the session for an offline retry. A
			# timeout or other ambiguous failure can have rotated it remotely.
			var network_result := int(result.get("network_result", -1))
			if not result.ok and network_result in [HTTPRequest.RESULT_CANT_RESOLVE, HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR, HTTPRequest.RESULT_REQUEST_FAILED]:
				_refresh_issue = "offline"
			else:
				_refresh_issue = "invalid"
				access_token = ""
				_refresh_token = ""
				if session_store != null:
					session_store.clear_session()
	_refreshing = false
	refresh_completed.emit()
	return success

# Called only after an authenticated recovery envelope has been opened.
func restore_recovery(record: Dictionary) -> bool:
	if not record.get("client_id") is String or not record.get("refresh_token") is String:
		return false
	if record.client_id.is_empty() or record.refresh_token.is_empty():
		return false
	sign_out()
	var generation := _generation
	_client_id = record.client_id
	_refresh_token = record.refresh_token
	_expires_at = 1
	if not await _ensure_access() or generation != _generation:
		return false
	authorized.emit()
	refresh_builds()
	return true

func _report_access_failure(generation: int) -> void:
	if generation != _generation:
		return
	if _refresh_issue == "offline":
		message.emit("Cannot reach GitHub. Your saved login is kept; reconnect and retry.")
	else:
		session_expired.emit()

func refresh_builds() -> void:
	var generation := _generation
	if not await _ensure_access():
		_report_access_failure(generation)
		return
	if generation != _generation:
		return
	var url := API + REPOSITORY + "/actions/workflows/test-pack.yml/runs?status=success&per_page=100"
	var result: Dictionary = await _request(url, HTTPClient.METHOD_GET, "", true)
	if generation != _generation:
		return
	if not result.ok or result.status != 200:
		message.emit("Unable to list builds. Check repository access and GitHub App permissions.")
		return
	var builds := approved_builds(result.data)
	builds_ready.emit(builds)
	message.emit("%d approved builds found. Latest selected; tap Download and launch." % builds.size())

static func approved_builds(data: Dictionary) -> Array:
	var builds: Array = []
	var runs: Variant = data.get("workflow_runs", [])
	if not runs is Array:
		return builds
	for run in runs:
		if not run is Dictionary or run.get("conclusion") != "success":
			continue
		var actor: Variant = run.get("actor", {})
		if not actor is Dictionary or str(actor.get("login", "")).to_lower() != OWNER.to_lower():
			continue
		var branch: String = str(run.get("head_branch", ""))
		var sha: String = str(run.get("head_sha", ""))
		var id: int = int(run.get("id", 0))
		var sha_pattern := RegEx.new()
		sha_pattern.compile("^[0-9a-f]{40}$")
		if branch.is_empty() or sha_pattern.search(sha) == null or id <= 0:
			continue
		builds.append({"branch": branch, "sha": sha, "id": id, "run_number": int(run.get("run_number", 0)), "created_at": str(run.get("created_at", ""))})
	builds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.created_at == b.created_at:
			return a.id > b.id
		return a.created_at > b.created_at
	)
	return builds

# Download a private Actions artifact without forwarding GitHub credentials to
# the signed storage URL. Each session only accepts owner-triggered runs from
# approved_builds; the pack itself still executes arbitrary trusted code.
func download_build(build: Dictionary) -> String:
	return await _download_artifact(build, false)

func download_launcher_update(build: Dictionary) -> String:
	return await _download_artifact(build, true)

func _download_artifact(build: Dictionary, launcher: bool) -> String:
	var main_file := "kyrven-test-host-arm64.apk" if launcher else "kyrven-android-test.pck"
	var artifact_prefix := "kyrven-host-update-" if launcher else "kyrven-android-pack-"
	var generation := _generation
	if not await _ensure_access():
		_report_access_failure(generation)
		return ""
	if generation != _generation:
		return ""
	var run_id: int = int(build.get("id", 0))
	var sha: String = str(build.get("sha", ""))
	if run_id <= 0 or not _valid_sha(sha):
		message.emit("Invalid build selection.")
		return ""
	message.emit("Finding the launcher update…" if launcher else "Finding the Android build artifact…")
	var result: Dictionary = await _request(API + REPOSITORY + "/actions/runs/%d/artifacts?per_page=100" % run_id, HTTPClient.METHOD_GET, "", true)
	if generation != _generation:
		return ""
	if not result.ok or result.status != 200 or not result.data.get("artifacts", []) is Array:
		message.emit("Could not list this build's artifacts.")
		return ""
	var artifact_id := 0
	for artifact in result.data.artifacts:
		if artifact is Dictionary and artifact.get("name") == artifact_prefix + sha and not artifact.get("expired", true):
			artifact_id = int(artifact.get("id", 0))
			break
	if artifact_id <= 0:
		message.emit("No stable-signed launcher update is available for that build." if launcher else "No Android pack is available for that build (it may have expired).")
		return ""
	var redirect: Dictionary = await _raw_request(API + REPOSITORY + "/actions/artifacts/%d/zip" % artifact_id, true)
	if generation != _generation:
		return ""
	var location := ""
	if redirect.ok and redirect.status == 302:
		for header in redirect.headers:
			var line: String = header
			if line.to_lower().begins_with("location:"):
				location = line.substr(9).strip_edges()
				break
	if not _safe_storage_url(location):
		message.emit("GitHub returned an untrusted download address.")
		return ""
	message.emit("Downloading launcher update…" if launcher else "Downloading the selected build…")
	var download: Dictionary = await _raw_request(location, false)
	if generation != _generation:
		return ""
	if not download.ok or download.status != 200:
		message.emit("Could not download the build.")
		return ""
	var bytes: PackedByteArray = download.body
	if not _safe_archive(bytes, main_file):
		message.emit("Build archive failed safety checks.")
		return ""
	var zip_path := "user://kyrven-host-download.zip" if launcher else "user://kyrven-download.zip"
	var file := FileAccess.open(zip_path, FileAccess.WRITE)
	if file == null:
		message.emit("Could not save the download.")
		return ""
	file.store_buffer(bytes)
	file.close()
	var reader := ZIPReader.new()
	if reader.open(zip_path) != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(zip_path))
		message.emit("Could not open the build archive.")
		return ""
	var files := reader.get_files()
	if files.size() != 3 or not files.has(main_file) or not files.has("SHA256SUMS.txt") or not files.has("revision.txt"):
		reader.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(zip_path))
		message.emit("Unexpected build archive contents.")
		return ""
	var revision := reader.read_file("revision.txt").get_string_from_utf8().split("\n")
	var sums := reader.read_file("SHA256SUMS.txt").get_string_from_utf8().strip_edges()
	var pack := reader.read_file(main_file)
	reader.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(zip_path))
	if revision.size() < 2 or revision[1] != sha or pack.is_empty():
		message.emit("Build revision did not match the selected commit.")
		return ""
	var pack_path := "user://kyrven-host-update.apk" if launcher else "user://kyrven-downloaded.pck"
	file = FileAccess.open(pack_path, FileAccess.WRITE)
	if file == null:
		message.emit("Could not save the test pack.")
		return ""
	file.store_buffer(pack)
	file.close()
	var expected := sums.split(" ", false)
	if expected.size() != 2 or expected[1] != main_file or FileAccess.get_sha256(pack_path) != expected[0]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(pack_path))
		message.emit("The downloaded pack failed its checksum.")
		return ""
	message.emit("Launcher update downloaded and verified." if launcher else "Game build downloaded and verified.")
	return pack_path

func _raw_request(url: String, authenticated: bool) -> Dictionary:
	if (authenticated and not url.begins_with(API + REPOSITORY + "/actions/artifacts/")) or (not authenticated and not _safe_storage_url(url)):
		return {"ok": false}
	var request := HTTPRequest.new()
	request.max_redirects = 0
	request.timeout = 60.0
	request.body_size_limit = 67108864
	add_child(request)
	var headers := PackedStringArray(["User-Agent: Kyrven-Test-Host"])
	if authenticated:
		if access_token.is_empty():
			request.queue_free()
			return {"ok": false}
		headers.append("Authorization: Bearer " + access_token)
		headers.append("Accept: application/vnd.github+json")
	var err := request.request(url, headers)
	if err != OK:
		request.queue_free()
		return {"ok": false}
	var response: Array = await request.request_completed
	request.queue_free()
	return {"ok": _raw_response_ok(int(response[0]), int(response[1]), authenticated), "status": response[1], "headers": response[2], "body": response[3]}

static func _raw_response_ok(result: int, status: int, authenticated: bool) -> bool:
	# With max_redirects=0 Godot returns REDIRECT_LIMIT_REACHED for a 302.
	return result == HTTPRequest.RESULT_SUCCESS or (authenticated and status == 302 and result == HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED)

static func _valid_sha(sha: String) -> bool:
	var pattern := RegEx.new()
	pattern.compile("^[0-9a-f]{40}$")
	return pattern.search(sha) != null

static func _safe_storage_url(url: String) -> bool:
	var pattern := RegEx.new()
	pattern.compile("^https://[a-zA-Z0-9-]+\\.blob\\.core\\.windows\\.net/")
	return pattern.search(url) != null

# Reject ZIP64, unexpected paths, duplicate files and large uncompressed data
# before ZIPReader allocates it. This is not a sandbox for malicious game code.
static func _safe_archive(bytes: PackedByteArray, main_file := "kyrven-android-test.pck") -> bool:
	if main_file not in ["kyrven-android-test.pck", "kyrven-test-host-arm64.apk"]:
		return false
	if bytes.size() < 22 or bytes.size() > 67108864:
		return false
	var eocd := -1
	for pos in range(bytes.size() - 22, maxi(-1, bytes.size() - 65558), -1):
		if bytes.decode_u32(pos) == 0x06054b50 and pos + 22 + bytes.decode_u16(pos + 20) == bytes.size():
			eocd = pos
			break
	if eocd < 0 or bytes.decode_u16(eocd + 4) != 0 or bytes.decode_u16(eocd + 6) != 0:
		return false
	if bytes.decode_u16(eocd + 8) != 3 or bytes.decode_u16(eocd + 10) != 3:
		return false
	var directory_size := bytes.decode_u32(eocd + 12)
	var offset := bytes.decode_u32(eocd + 16)
	if offset + directory_size != eocd:
		return false
	var seen := {}
	var total := 0
	for i in 3:
		if offset + 46 > eocd or bytes.decode_u32(offset) != 0x02014b50:
			return false
		var uncompressed := bytes.decode_u32(offset + 24)
		var name_size := bytes.decode_u16(offset + 28)
		var extra_size := bytes.decode_u16(offset + 30)
		var comment_size := bytes.decode_u16(offset + 32)
		var end := offset + 46 + name_size + extra_size + comment_size
		if end > eocd or uncompressed == 0xffffffff:
			return false
		var name := bytes.slice(offset + 46, offset + 46 + name_size).get_string_from_utf8()
		if name not in [main_file, "SHA256SUMS.txt", "revision.txt"] or seen.has(name):
			return false
		seen[name] = true
		total += uncompressed
		if total > 100 * 1024 * 1024 or (name != main_file and uncompressed > 4096):
			return false
		offset = end
	return offset == eocd
