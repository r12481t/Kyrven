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
	_check(field.instances[0].size() > 0, "clouds stream in the distance at startup")
	var initial_near := 0
	var initial_far := 0
	for record in field.instances[0].values():
		var spec: Dictionary = record.spec
		if Clouds.horizontal_distance(0.1, 0.2, spec.latitude, spec.longitude) < Clouds.LOAD_MIN_DISTANCE:
			initial_near += 1
			_check(record.alpha == 1.0, "initial nearby clouds are already visible")
		else:
			initial_far += 1
	_check(initial_near > 0 and initial_far > 0, "initial field includes both nearby and distant clouds")
	_check(field.instances[1].is_empty() and field.instances[2].is_empty(), "no nearby detail swaps or duplicated tiers")
	var material: BaseMaterial3D = field.get_child(0).material_override
	_check(material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH, "cloud transitions use depth-writing alpha hash")
	field.advance_fades(Clouds.FADE_SECONDS)
	# Moving between cells in the same aligned region should not rebuild all
	# clouds or regenerate the full set of distant candidates.
	var prior_cell: Vector2i = Clouds.cell_for(0.1, 0.2)
	var neighbor_row: int = prior_cell.y + (1 if prior_cell.y % Clouds.STREAM_STEP < Clouds.STREAM_STEP - 1 else -1)
	var neighbor_lat: float = -PI / 2.0 + PI * (float(neighbor_row) + 0.5) / float(Clouds.LAT_ROWS)
	var scans: int = field.candidate_scans
	var rebuilds: int = field.rebuild_count
	field.update_field(neighbor_lat, 0.2)
	_check(field.candidate_scans == scans and field.rebuild_count == rebuilds, "stable coarse grid reuses candidate and mesh data")
	# Fly directly toward a pre-existing cloud. It remains visible and fixed;
	# newly loaded clouds must all be far from the current aircraft position.
	var retained_id := ""
	for key in field.instances[0]:
		var candidate: Dictionary = field.instances[0][key].spec
		if Clouds.horizontal_distance(0.1, 0.2, candidate.latitude, candidate.longitude) > 5000.0:
			retained_id = key
			break
	_check(not retained_id.is_empty(), "a distant cloud is available for the approach test")
	var retained: Dictionary = field.instances[0][retained_id]
	var retained_spec: Dictionary = retained.spec.duplicate()
	var old_keys: Array = field.instances[0].keys()
	var destination_lat: float = retained_spec.latitude
	var destination_lon: float = retained_spec.longitude
	field.update_field(destination_lat, destination_lon)
	_check(field.instances[0].has(retained_id) and retained.target == 1.0 and retained.alpha == 1.0, "approached cloud stays visible")
	_check(retained.spec == retained_spec, "approached cloud stays geographically fixed")
	var added := 0
	for key in field.instances[0]:
		if not old_keys.has(key):
			added += 1
			var spec: Dictionary = field.instances[0][key].spec
			_check(Clouds.horizontal_distance(destination_lat, destination_lon, spec.latitude, spec.longitude) >= Clouds.LOAD_MIN_DISTANCE, "new cloud loads only far away")
	_check(added > 0, "new clouds stream ahead as the aircraft travels")
	field.set_origin(destination_lat, destination_lon, 1000.0)
	field.update_field(destination_lat, destination_lon)
	_check(field.instances[0].has(retained_id) and retained.spec == retained_spec and retained.alpha == 1.0, "rebasing preserves cloud placement and visibility")
	# Departing clouds fade only once well beyond the retention radius.
	var far_lat: float = destination_lat + deg_to_rad(0.2)
	field.update_field(far_lat, destination_lon)
	_check(retained.target == 0.0, "distant departing cloud fades out")
	field.advance_fades(Clouds.FADE_SECONDS * 0.5)
	_check(absf(retained.alpha - 0.5) < 0.001, "departing cloud fades gradually")
	field.advance_fades(Clouds.FADE_SECONDS)
	_check(not field.instances[0].has(retained_id), "fully faded distant cloud is removed")
	_check(Clouds.horizontal_distance(0.0, PI - 0.0001, 0.0, -PI + 0.0001) < 2000.0, "distance wraps at dateline")
	field.queue_free()
	if not failed:
		print("Cloud field tests passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
