extends Node
## GitHub App device sign-in. Tokens remain in memory only; no shared secret.
signal message(text: String)
signal device_code_ready(code: String)
signal builds_ready(builds: Array)
signal authorized

const API := "https://api.github.com"
const REPOSITORY := "/repos/r12481t/Kyrven"
const LOGIN := "https://github.com/login"
const OWNER := "r12481t"
var access_token := ""
var _generation := 0

func sign_out() -> void:
	_generation += 1
	access_token = ""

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
		return {"ok": false, "error": "Could not start request"}
	var response: Array = await request.request_completed
	request.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "error": "Network request failed"}
	var parsed: Variant = JSON.parse_string(response[3].get_string_from_utf8())
	if not parsed is Dictionary:
		return {"ok": false, "error": "Invalid GitHub response"}
	return {"ok": true, "status": response[1], "data": parsed}

func start_sign_in(client_id: String) -> void:
	sign_out()
	var generation := _generation
	client_id = client_id.strip_edges()
	var regex := RegEx.new()
	regex.compile("^[A-Za-z0-9_]{8,100}$")
	if regex.search(client_id) == null:
		message.emit("Enter the GitHub App client ID (not a secret or token).")
		return
	message.emit("Requesting a GitHub device code…")
	var result: Dictionary = await _request(LOGIN + "/device/code", HTTPClient.METHOD_POST, "client_id=" + client_id.uri_encode())
	if generation != _generation:
		return
	if not result.ok or result.status != 200:
		message.emit("Could not start GitHub sign-in. Check the client ID and network.")
		return
	var data: Dictionary = result.data
	var device_code: String = str(data.get("device_code", ""))
	var user_code: String = str(data.get("user_code", ""))
	var duration := clampi(int(data.get("expires_in", 0)), 0, 1800)
	var interval := clampi(int(data.get("interval", 5)), 5, 60)
	if device_code.is_empty() or user_code.is_empty() or duration == 0:
		message.emit("GitHub returned an invalid device code.")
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

func refresh_builds() -> void:
	var generation := _generation
	var url := API + REPOSITORY + "/actions/workflows/test-pack.yml/runs?status=success&per_page=100"
	var result: Dictionary = await _request(url, HTTPClient.METHOD_GET, "", true)
	if generation != _generation:
		return
	if not result.ok or result.status != 200:
		message.emit("Unable to list builds. Check repository access and GitHub App permissions.")
		return
	var builds := approved_builds(result.data)
	builds_ready.emit(builds)
	message.emit("%d approved builds found (latest 100 runs)." % builds.size())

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
		builds.append({"branch": branch, "sha": sha, "id": id, "created_at": str(run.get("created_at", ""))})
	return builds
