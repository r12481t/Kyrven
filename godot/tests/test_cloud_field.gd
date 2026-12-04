extends SceneTree
const Clouds = preload("res://scripts/cloud_field.gd")
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var a: Array[Dictionary] = Clouds.specifications(0.1, PI - 0.000001)
	var b: Array[Dictionary] = Clouds.specifications(0.1, PI - 0.000001)
	_check(a.size() == 147 and a == b, "cloud placement is fixed and deterministic")
	_check(Clouds.specifications(-PI / 2.0, 0.0).size() == 147, "cloud neighborhood reflects at the pole")
	_check(Clouds.cell_for(0.1, -PI) == Clouds.cell_for(0.1, PI), "cloud cells wrap longitude")
	var next: Array[Dictionary] = Clouds.specifications(0.1, PI + deg_to_rad(0.001))
	var common := 0
	for cloud in a:
		if next.has(cloud):
			common += 1
	_check(common == 126, "shared clouds retain placement across cell and dateline")
	for cloud in a:
		_check(cloud.height >= 720.0 and cloud.height <= 4380.0 and cloud.size >= 60.0 and cloud.model >= 0 and cloud.model < 6, "original cloud assets and altitude range")
	var center := Clouds.cell_for(0.1, 0.2)
	for tier in [1, 2]:
		var aligned: Vector2i = Clouds.tier_center(center, tier)
		var distant: Array[Dictionary] = Clouds.distant_specifications(aligned, tier)
		_check(distant == Clouds.distant_specifications(aligned, tier), "distant clouds deterministic")
		_check(distant.size() > 147 and distant.size() < 2000, "bounded outer tier population")
		for spec in distant:
			_check(absf(spec.latitude) <= PI / 2.0 and absf(spec.longitude) <= PI, "distant positions stay geographic")
	var pole: Vector2i = Clouds.tier_center(Clouds.cell_for(PI / 2.0, PI), 2)
	for spec in Clouds.distant_specifications(pole, 2):
		_check(absf(spec.latitude) <= PI / 2.0 and absf(spec.longitude) <= PI, "distant tier reflects at pole")
	var field = Clouds.new()
	root.add_child(field)
	field.set_origin(0.1, 0.2, 0.0)
	field.update_field(0.1, 0.2)
	var keys: Array = field.instances[0].keys()
	var retained_id: String = keys[0]
	_check(field.instances[0][retained_id].alpha == 1.0, "near clouds are present at startup")
	_check(field.fading[0].is_empty(), "stable near clouds need no per-frame fade work")
	var material: BaseMaterial3D = field.get_child(0).material_override
	_check(material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH, "cloud transitions use depth-writing alpha hash")
	_check(material.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER, "near-camera shell fade is enabled")
	# Jump by several cells: old clouds remain while fading out rather than
	# disappearing immediately; newly streamed clouds start transparent.
	field.update_field(0.1 + deg_to_rad(0.02), 0.2)
	var added_id := ""
	for key in field.instances[0]:
		if field.instances[0][key].target == 1.0 and field.instances[0][key].alpha == 0.0:
			added_id = key
			break
	_check(not added_id.is_empty(), "new outer near clouds fade in ahead of movement")
	_check(field.instances[0].has(retained_id) and field.instances[0][retained_id].target == 0.0, "departing cloud retained for fade")
	field.advance_fades(Clouds.FADE_SECONDS * 0.5)
	_check(absf(field.instances[0][retained_id].alpha - 0.5) < 0.001 and absf(field.instances[0][added_id].alpha - 0.5) < 0.001, "departing and incoming clouds fade gradually")
	field.advance_fades(Clouds.FADE_SECONDS)
	_check(not field.instances[0].has(retained_id), "fully faded cloud removed")
	field.queue_free()
	if not failed:
		print("Cloud field tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
