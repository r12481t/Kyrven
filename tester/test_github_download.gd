extends SceneTree

const Client = preload("res://github_client.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var client = Client.new()
	root.add_child(client)
	client.access_token = OS.get_environment("GH_TOKEN")
	if client.access_token.is_empty():
		printerr("FAIL: no GitHub Actions read token in CI")
		quit(1)
		return
	var result: Dictionary = await client._request(Client.API + Client.REPOSITORY + "/actions/workflows/test-pack.yml/runs?status=success&per_page=100", HTTPClient.METHOD_GET, "", true)
	if not result.ok or result.status != 200:
		printerr("FAIL: unable to list completed test builds")
		quit(1)
		return
	var builds := Client.approved_builds(result.data)
	var path := ""
	for build in builds.slice(0, 5):
		path = await client.download_build(build)
		if not path.is_empty():
			break
	if path.is_empty():
		printerr("FAIL: no completed Android artifact could be downloaded and verified")
		quit(1)
		return
	client.sign_out()
	if FileAccess.get_file_as_bytes(path).is_empty():
		printerr("FAIL: downloaded test pack is empty")
		quit(1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Private Actions artifact download and verification passed")
	quit(0)
