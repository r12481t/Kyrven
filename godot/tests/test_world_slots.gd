extends SceneTree
const Slots = preload("res://scripts/world_slots.gd")
const Geo = preload("res://scripts/planet_coordinates.gd")
var failed := false
func _initialize() -> void:
	var store = Slots.new()
	# Isolate the test from normal and campaign saves.
	store.directory = "user://test_world_slot_records"
	var path1: String = ProjectSettings.globalize_path(store.directory.path_join("alpha.cfg"))
	var path2: String = ProjectSettings.globalize_path(store.directory.path_join("beta.cfg"))
	DirAccess.remove_absolute(path1)
	DirAccess.remove_absolute(path2)
	_check(not store.create("../bad", 1).ok, "invalid path rejected on create")
	_check(store.load_slot("../bad").get("error") == "Invalid slot name", "invalid path rejected before load")
	_check(store.create("alpha", 12345).ok and store.create("beta", 54321).ok, "create separate slots")
	_check(store.load_slot("alpha").seed == 12345 and store.load_slot("beta").seed == 54321, "each slot persists its seed")
	_check(not store.create("alpha", 7).ok and store.load_slot("alpha").seed == 12345, "existing slot not overwritten")
	var flight := {"latitude": 0.2, "longitude": -2.1, "height": 123.0, "orientation": Quaternion.IDENTITY, "velocity": Vector3(4, 2, 3), "throttle": 0.4}
	_check(store.save_flight("alpha", flight).ok, "save prototype flight state")
	var with_flight: Dictionary = store.load_slot("alpha")
	_check(with_flight.ok and with_flight.seed == 12345 and with_flight.flight == flight, "flight and original seed persist together")
	var invalid := flight.duplicate()
	invalid.latitude = NAN
	_check(not store.save_flight("alpha", invalid).ok and store.load_slot("alpha").flight == flight, "invalid position cannot overwrite valid save")
	invalid = flight.duplicate()
	invalid.height = -Geo.RADIUS_METERS
	_check(not store.save_flight("alpha", invalid).ok, "planet-center position is rejected")
	invalid.height = 1.0e100
	_check(not store.save_flight("alpha", invalid).ok, "unrepresentable distance is rejected")
	_check(not store.save_flight("missing", flight).ok, "missing slot cannot be created by saving")
	var corrupt := ConfigFile.new()
	corrupt.set_value("world", "format", 999)
	corrupt.set_value("world", "seed", 12345)
	corrupt.save(store.directory.path_join("alpha.cfg"))
	_check(not store.load_slot("alpha").ok and not store.create("alpha", 99).ok, "unsupported slot not silently replaced")
	corrupt.set_value("world", "format", 1)
	corrupt.set_value("world", "generator", 999)
	corrupt.save(store.directory.path_join("alpha.cfg"))
	_check(not store.load_slot("alpha").ok, "unsupported generator rejected")
	corrupt.set_value("world", "generator", 1)
	corrupt.save(store.directory.path_join("alpha.cfg"))
	_check(store.load_slot("alpha").generator == 1, "legacy generator version retained")
	corrupt.set_value("world", "terrain", 999)
	corrupt.save(store.directory.path_join("alpha.cfg"))
	_check(not store.load_slot("alpha").ok, "unsupported terrain version rejected")
	DirAccess.remove_absolute(path1)
	DirAccess.remove_absolute(path2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.directory))
	if not failed:
		print("World slot tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
