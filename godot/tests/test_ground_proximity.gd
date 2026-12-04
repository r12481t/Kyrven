extends SceneTree
const Ground = preload("res://scripts/ground_proximity.gd")
var failed := false
func _initialize() -> void:
	var ground := {"valid": true, "point": Vector3(0, 10, 0), "up": Vector3.UP}
	var high: Dictionary = Ground.calculate(Vector3(0, 1010, 0), Vector3(30, -20, 0), ground)
	_check(high.valid and absf(high.height - 1000.0) < 0.001 and absf(high.vertical_speed + 20.0) < 0.001 and not high.warning, "distance and vertical speed above local terrain")
	var sinking: Dictionary = Ground.calculate(Vector3(0, 80, 0), Vector3(0, -10, 0), ground)
	_check(sinking.warning and sinking.height == 70.0, "warning activates for low descent")
	_check(not Ground.calculate(Vector3(0, 80, 0), Vector3(0, 5, 0), ground).warning, "climbing does not warn")
	_check(not Ground.calculate(Vector3(0, 80, 0), Vector3(0, -10, 0), ground, true).warning, "landing assist can suppress alarm")
	_check(Ground.calculate(Vector3(0, 300, 0), Vector3(0, -80, 0), ground).warning, "fast descent gives extra time")
	_check(not Ground.calculate(Vector3.ZERO, Vector3.ZERO, {"valid": false}).valid, "unknown ground is not reported as zero height")
	_check(not Ground.calculate(Vector3.ZERO, Vector3.ZERO, {"valid": true, "point": Vector3.ZERO, "up": Vector3.ZERO}).valid, "invalid surface up rejected")
	var rotated := {"valid": true, "point": Vector3(3, 0, 0), "up": Vector3.RIGHT}
	var local: Dictionary = Ground.calculate(Vector3(103, 0, 0), Vector3(-7, 50, 0), rotated)
	_check(absf(local.height - 100.0) < 0.01 and absf(local.vertical_speed + 7.0) < 0.01, "uses local up rather than global Y")
	if not failed:
		print("Ground proximity tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
