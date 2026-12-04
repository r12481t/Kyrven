extends SceneTree
const Geo = preload("res://scripts/planet_coordinates.gd")
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	OS.set_environment("KYRVEN_MAP_PROTOTYPE", "1")
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	for i in 200:
		scene._update_world()
	scene._advance_stream_visuals(1.1)
	# High test altitude avoids conflating terrain/building contact with the
	# streaming and rebase test. No claim of actual atmosphere or turbo.
	scene.flight.position = Vector3(0, 4000, 0)
	scene.flight.throttle = 1.0
	var start: Dictionary = Geo.from_local(scene.flight.position, scene.origin_lat, scene.origin_lon, scene.origin_height)
	var waiting := 0
	var start_us := Time.get_ticks_usec()
	for i in 1400:
		scene._physics_process(0.1)
		if scene.status_message == "Waiting for nearby terrain":
			waiting += 1
	var finish: Dictionary = Geo.from_local(scene.flight.position, scene.origin_lat, scene.origin_lon, scene.origin_height)
	var travel: float = absf(finish.latitude - start.latitude) * Geo.RADIUS_METERS
	print("::notice::Mapped long-flight CI simulation: %.0f m in %.1f ms, %d waiting frames (not a phone test)" % [travel, float(Time.get_ticks_usec() - start_us) / 1000.0, waiting])
	_check(travel > 5500.0, "mapped flight crosses multiple rebase distances")
	_check(waiting < 20, "mapped tile generation does not repeatedly block flight")
	_check(scene.flight.position.length() < scene.REBASE_DISTANCE + 10.0, "mapped render coordinates remain bounded")
	_check(scene.terrain != null and scene.cloud_field != null, "mapped terrain and original cloud field remain available")
	scene.queue_free()
	OS.unset_environment("KYRVEN_MAP_PROTOTYPE")
	if not failed:
		print("Mapped long-flight integration test passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
