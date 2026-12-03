extends SceneTree
const Clouds = preload("res://scripts/cloud_field.gd")
var failed := false
func _initialize() -> void:
	var a: Array[Dictionary] = Clouds.specifications(0.1, PI - 0.000001)
	var b: Array[Dictionary] = Clouds.specifications(0.1, PI - 0.000001)
	_check(a.size() == 36 and a == b, "cloud placement is fixed and deterministic")
	_check(Clouds.specifications(-PI / 2.0, 0.0).size() == 36, "cloud neighborhood reflects at the pole")
	_check(Clouds.cell_for(0.1, -PI) == Clouds.cell_for(0.1, PI), "cloud cells wrap longitude")
	var next: Array[Dictionary] = Clouds.specifications(0.1, PI + deg_to_rad(0.001))
	var common := 0
	for cloud in a:
		if next.has(cloud):
			common += 1
	_check(common == 24, "shared clouds retain placement across cell and dateline")
	for cloud in a:
		_check(cloud.height >= 70.0 and cloud.model >= 0 and cloud.model < 6, "original cloud assets and altitude range")
	if not failed:
		print("Cloud field tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
