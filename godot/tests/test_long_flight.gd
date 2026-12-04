extends SceneTree
const Geo = preload("res://scripts/planet_coordinates.gd")
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	# Clear initial local streaming backlog before measuring travel.
	for i in 200:
		scene._update_world()
	scene._advance_stream_visuals(1.1)
	scene.flight.position = Vector3(0, 100, 0)
	scene.flight.throttle = 1.0
	var initial: Dictionary = Geo.from_local(scene.flight.position, scene.origin_lat, scene.origin_lon, scene.origin_height)
	var frames_waiting := 0
	var start_us := Time.get_ticks_usec()
	for i in 1400:
		scene._physics_process(0.1)
		if scene.status_message == "Waiting for nearby terrain":
			frames_waiting += 1
	var elapsed_ms := float(Time.get_ticks_usec() - start_us) / 1000.0
	var final: Dictionary = Geo.from_local(scene.flight.position, scene.origin_lat, scene.origin_lon, scene.origin_height)
	var distance: float = absf(final.latitude - initial.latitude) * Geo.RADIUS_METERS
	print("::notice::Long-flight simulation on CI: %.0f m in %.1f ms, %d waiting frames (not a device performance result)" % [distance, elapsed_ms, frames_waiting])
	_check(distance > 5500.0, "craft travels more than 5.5 km across rebases")
	_check(frames_waiting < 20, "rebasing does not repeatedly block flight")
	_check(scene.flight.position.length() < scene.REBASE_DISTANCE + 10.0, "render coordinates remain bounded")
	_check(final.height > initial.height, "straight flight follows expected planetary curvature")
	scene.queue_free()
	if not failed:
		print("Long-flight integration test passed")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
