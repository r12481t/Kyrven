extends SceneTree
const WorldMap = preload("res://scripts/world_map_prototype.gd")
var failed := false
func _initialize() -> void:
	var map = WorldMap.new()
	var draxen: Dictionary = map.sample(deg_to_rad(15.5), deg_to_rad(-61.3))
	var backside: Dictionary = map.sample(0.0, deg_to_rad(170.0))
	_check(draxen.land and draxen.height > 0.0, "Draxen reference sample is land")
	_check(map.is_land(deg_to_rad(15.5), deg_to_rad(-61.3)) == draxen.land, "fast land query matches full terrain sample")
	_check(map.is_land(0.0, deg_to_rad(170.0)) == backside.land, "fast water query matches full terrain sample")
	_check(not backside.land and backside.height == 0.0, "unspecified reverse hemisphere is ocean")
	_check(absf(map.height(0.0, -PI) - map.height(0.0, PI)) < 0.001, "longitude seam matches")
	var second = WorldMap.new()
	_check(map.height(0.0, 0.0) == second.height(0.0, 0.0), "terrain height is deterministic across instances")
	_check(is_equal_approx(map.height(deg_to_rad(15.5), deg_to_rad(-61.3)), second.height(deg_to_rad(15.5), deg_to_rad(-61.3))), "land detail is deterministic")
	_check(is_finite(draxen.slope_degrees), "slope is finite")
	if not failed:
		print("Prototype fixed map sampler tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
