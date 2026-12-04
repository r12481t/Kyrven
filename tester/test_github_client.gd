extends SceneTree

const Client = preload("res://github_client.gd")

func _initialize() -> void:
	var sha := "a".repeat(40)
	var values := Client.approved_builds({"workflow_runs": [
		{"actor": {"login": "r12481t"}, "conclusion": "success", "head_branch": "test", "head_sha": sha, "id": 42},
		{"actor": {"login": "someone-else"}, "conclusion": "success", "head_branch": "test", "head_sha": sha, "id": 43},
		{"actor": {"login": "r12481t"}, "conclusion": "failure", "head_branch": "test", "head_sha": sha, "id": 44},
		{"actor": {"login": "r12481t"}, "conclusion": "success", "head_branch": "test", "head_sha": "invalid", "id": 45},
	]})
	if values.size() != 1 or values[0].id != 42:
		printerr("FAIL: approved build filtering")
		quit(1)
		return
	if not Client.approved_builds({"workflow_runs": "bad"}).is_empty():
		printerr("FAIL: invalid run list")
		quit(1)
		return
	print("GitHub build filtering tests passed")
	quit(0)
