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
		world.flight.position = Vector3(300, 75, -250)
		world.flight.orientation = Quaternion(Vector3.UP, 0.3)
		world.flight.velocity = Vector3(1, 2, -3)
		world.flight.throttle = 0.4
		var Geo = load("res://scripts/planet_coordinates.gd")
		var expected: Dictionary = Geo.from_local(world.flight.position, world.origin_lat, world.origin_lon, world.origin_height)
		world._return_to_menu()
		await process_frame
		await process_frame
		_check(current_scene != null and current_scene.has_method("_prepare_slot"), "return to slot menu")
		if current_scene != null and current_scene.has_method("_prepare_slot"):
			var record: Dictionary = store.load_slot(slot)
			_check(record.ok and record.has("flight"), "save and exit persists flight")
			if record.ok and record.has("flight"):
				_check(absf(record.flight.latitude - expected.latitude) < 0.000000000001 and absf(record.flight.longitude - expected.longitude) < 0.000000000001 and absf(record.flight.height - expected.height) < 0.000001, "save preserves geographic coordinate precision")
			current_scene.slot_input.text = slot
			current_scene._open_slot(false)
			await process_frame
			await process_frame
			var restored = current_scene
			if restored != null and restored.has_method("_ground_at"):
				var actual: Dictionary = Geo.from_local(restored.flight.position, restored.origin_lat, restored.origin_lon, restored.origin_height)
				var displacement: Vector3 = Geo.to_local(actual.latitude, actual.longitude, actual.height, expected.latitude, expected.longitude, expected.height)
				_check(displacement.length() < 2.0, "continue restores flight within expected movement during scene startup")
				_check(absf(restored.flight.throttle - 0.4) < 0.001, "continue restores throttle")
			else:
				_check(false, "continue reopens world sandbox")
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
