extends SceneTree
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var menu = load("res://world_test_menu.tscn").instantiate()
	root.add_child(menu)
	menu.slots.directory = "user://test_sandbox_menu"
	var path := ProjectSettings.globalize_path("user://test_sandbox_menu/sample.cfg")
	DirAccess.remove_absolute(path)
	_check(not menu._prepare_slot("sample", false).ok, "continue missing slot rejected")
	var created: Dictionary = menu._prepare_slot("sample", true)
	_check(created.ok, "new slot created")
	_check(not menu._prepare_slot("sample", true).ok, "existing slot not overwritten")
	var loaded: Dictionary = menu._prepare_slot("sample", false)
	_check(loaded.ok and loaded.seed == created.seed, "continue retains seed")
	_check(not menu._prepare_slot("../bad", true).ok, "unsafe slot rejected")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_sandbox_menu"))
	menu.queue_free()
	if not failed:
		print("Sandbox slot menu tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
