extends SceneTree
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var slot := "ci_menu_flow"
	var path := ProjectSettings.globalize_path("user://world_slots/" + slot + ".cfg")
	DirAccess.remove_absolute(path)
	var menu = load("res://world_test_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	menu.slot_input.text = slot
	menu._open_slot(true)
	await process_frame
	await process_frame
	var world = current_scene
	_check(world != null and world.has_method("_request_landing"), "menu opens world sandbox")
	if world != null and world.has_method("_request_landing"):
		var store = load("res://scripts/world_slots.gd").new()
		var saved: Dictionary = store.load_slot(slot)
		_check(saved.ok and saved.seed == world.world_seed and saved.generator == world.world_generator_version, "world uses chosen saved seed and version")
		world._return_to_menu()
		await process_frame
		await process_frame
		_check(current_scene != null and current_scene.has_method("_prepare_slot"), "return to slot menu")
	DirAccess.remove_absolute(path)
	Engine.remove_meta("kyrven_world_slot")
	Engine.remove_meta("kyrven_map_prototype")
	if not failed:
		print("Sandbox slot menu flow tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
