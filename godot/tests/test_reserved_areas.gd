extends SceneTree
const Areas = preload("res://scripts/reserved_areas.gd")
var failed := false
func _initialize() -> void:
	var zones = Areas.new()
	_check(zones.load_file().ok and zones.areas.is_empty(), "no invented reserved areas")
	zones.areas.append({"latitude": 0.0, "longitude": deg_to_rad(179.999), "radius": 100.0})
	_check(zones.contains(0.0, deg_to_rad(179.999), 0.0), "center excluded")
	_check(zones.contains(0.0, deg_to_rad(-179.999), 150.0), "footprint overlaps across dateline")
	_check(not zones.contains(0.0, deg_to_rad(-179.999), 0.0), "outside boundary permitted")
	_check(zones.contains(NAN, 0.0, 1.0), "invalid coordinates rejected")
	var p := "user://test_reserved_areas.json"
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string('{"format":1,"areas":[{"latitude_degrees":91,"longitude_degrees":0,"radius_m":10}]}')
	f.close()
	_check(not zones.load_file(p).ok, "invalid area fails closed")
	_check(zones.areas.size() == 1, "failed load does not overwrite existing areas")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if not failed:
		print("Reserved-area tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
