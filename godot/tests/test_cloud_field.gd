extends SceneTree
const Clouds = preload("res://scripts/cloud_field.gd")
var failed := false
func _initialize() -> void:
	var a: Array[Dictionary] = Clouds.specifications(0.1, PI - 0.000001)
	var b: Array[Dictionary] = Clouds.specifications(0.1, PI - 0.000001)
	_check(a.size() == 72 and a == b, "cloud placement is fixed and deterministic")
	_check(Clouds.cell_for(0.1, -PI) == Clouds.cell_for(0.1, PI), "cloud cells wrap longitude")
	for cloud in a:
		_check(cloud.height >= 90.0 and cloud.model >= 0 and cloud.model < 6, "original cloud assets and altitude range")
	if not failed:
		print("Cloud field tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
