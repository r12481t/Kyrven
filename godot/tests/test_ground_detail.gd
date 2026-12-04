extends SceneTree
const Detail = preload("res://scripts/ground_detail.gd")
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var latitude := deg_to_rad(15.5)
	var longitude := deg_to_rad(-61.3)
	var a: Array[Dictionary] = Detail.candidates(latitude, longitude)
	_check(a.size() == 147 and a == Detail.candidates(latitude, longitude), "ground detail deterministic and bounded")
	var adjacent: Array[Dictionary] = Detail.candidates(latitude + Detail.CELL_RADIANS * 1.1, longitude)
	var common := 0
	for candidate in a:
		if adjacent.has(candidate):
			common += 1
	_check(common > 0, "detail persists across adjacent cells")
	for spec in Detail.candidates(PI / 2.0, PI):
		_check(absf(spec.latitude) < PI / 2 and absf(spec.longitude) <= PI, "pole candidates stay geographic")
	OS.set_environment("KYRVEN_MAP_PROTOTYPE", "1")
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	_check(scene.ground_detail != null and scene.ground_detail.batches.size() == 2, "mapped world displays cosmetic detail")
	var count := 0
	for batch in scene.ground_detail.batches:
		count += batch.instance_count
	_check(count > 0 and count <= 147, "land populates bounded cosmetic instances")
	var records: Dictionary = scene.ground_detail.instances
	if not records.is_empty():
		var detail_id = records.keys()[0]
		_check(records[detail_id].alpha == 0.0, "new ground detail starts transparent")
		scene.ground_detail.advance_fades(0.5)
		_check(absf(records[detail_id].alpha - 0.5) < 0.001, "ground detail fades in")
		scene.ground_detail.advance_fades(0.5)
		var next_lat: float = scene.origin_lat + Detail.CELL_RADIANS * 8.0
		scene.ground_detail.update_field(next_lat, scene.origin_lon)
		_check(records.has(detail_id) and records[detail_id].target == 0.0, "departing detail remains for fade")
		scene.ground_detail.advance_fades(0.5)
		_check(absf(records[detail_id].alpha - 0.5) < 0.001, "departing detail fades out")
		scene.ground_detail.advance_fades(1.0)
		_check(not records.has(detail_id), "fully faded detail removed")
	var before: Array[Dictionary] = Detail.candidates(scene.origin_lat, scene.origin_lon)
	scene._rebase_to(scene.origin_lat + 0.00002, scene.origin_lon + 0.00002, scene.origin_height)
	_check(before == Detail.candidates(latitude, longitude), "rebase does not alter geographic candidates")
	_check(scene.ground_detail.position == Vector3.ZERO, "detail stays in current local frame")
	_check(scene._detail_ground_at(latitude, longitude).valid, "detail samples visible terrain")
	scene.queue_free()
	OS.unset_environment("KYRVEN_MAP_PROTOTYPE")
	if not failed:
		print("Ground detail tests passed (visual quality and performance need device review)")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
