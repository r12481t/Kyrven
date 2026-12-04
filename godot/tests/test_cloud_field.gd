extends SceneTree
const Clouds = preload("res://scripts/cloud_field.gd")
var failed := false
func _initialize() -> void:
	var a: Array[Dictionary] = Clouds.specifications(0.1, PI - 0.000001)
	var b: Array[Dictionary] = Clouds.specifications(0.1, PI - 0.000001)
	_check(a.size() == 27 and a == b, "cloud placement is fixed and deterministic")
	_check(Clouds.specifications(-PI / 2.0, 0.0).size() == 27, "cloud neighborhood reflects at the pole")
	_check(Clouds.cell_for(0.1, -PI) == Clouds.cell_for(0.1, PI), "cloud cells wrap longitude")
	var next: Array[Dictionary] = Clouds.specifications(0.1, PI + deg_to_rad(0.001))
	var common := 0
	for cloud in a:
		if next.has(cloud):
			common += 1
	_check(common == 18, "shared clouds retain placement across cell and dateline")
	for cloud in a:
		_check(cloud.height >= 720.0 and cloud.height <= 4380.0 and cloud.size >= 60.0 and cloud.model >= 0 and cloud.model < 6, "original cloud assets and altitude range")
	var center := Clouds.cell_for(0.1, 0.2)
	for tier in [1, 2]:
		var aligned: Vector2i = Clouds.tier_center(center, tier)
		var distant: Array[Dictionary] = Clouds.distant_specifications(aligned, tier)
		_check(distant == Clouds.distant_specifications(aligned, tier), "distant clouds deterministic")
		_check(distant.size() > 27 and distant.size() < 2000, "bounded outer tier population")
		for spec in distant:
			_check(absf(spec.latitude) <= PI / 2.0 and absf(spec.longitude) <= PI, "distant positions stay geographic")
	var pole: Vector2i = Clouds.tier_center(Clouds.cell_for(PI / 2.0, PI), 2)
	for spec in Clouds.distant_specifications(pole, 2):
		_check(absf(spec.latitude) <= PI / 2.0 and absf(spec.longitude) <= PI, "distant tier reflects at pole")
	if not failed:
		print("Cloud field tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
