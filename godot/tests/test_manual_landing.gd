extends SceneTree
const Manual = preload("res://scripts/manual_landing.gd")
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var up := Vector3.UP
	_check(Manual.safe(Vector3(3, -2, 0), Quaternion.IDENTITY, up, up, true), "limits accept boundary touchdown")
	_check(not Manual.safe(Vector3(0, -2.1, 0), Quaternion.IDENTITY, up, up, true), "too fast downward crashes")
	_check(not Manual.safe(Vector3(3.1, 0, 0), Quaternion.IDENTITY, up, up, true), "too fast sideways crashes")
	_check(not Manual.safe(Vector3.ZERO, Quaternion(Vector3.RIGHT, deg_to_rad(5.1)), up, up, true), "pitch over limit crashes")
	_check(not Manual.safe(Vector3.ZERO, Quaternion(Vector3.FORWARD, deg_to_rad(5.1)), up, up, true), "roll over limit crashes")
	_check(not Manual.safe(Vector3.ZERO, Quaternion.IDENTITY, up, Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(5.1)), true), "steep ground crashes")
	_check(not Manual.safe(Vector3.ZERO, Quaternion.IDENTITY, up, up, false), "blocked or water site crashes")
	_check(not Manual.safe(Vector3.ZERO, Quaternion(Vector3.FORWARD, PI), up, up, true), "inverted craft cannot land")
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	for i in 200:
		scene._update_world()
	scene._advance_stream_visuals(1.1)
	for key in scene.buildings:
		for item in scene.buildings[key]:
			item.node.queue_free()
		scene.buildings[key] = []
	# Inject a segment crossing the visible terrain at a safe speed.
	var before := Vector3(0, -13, 0)
	scene.flight.position = Vector3(0, -15, 0)
	scene.flight.velocity = Vector3(0, -1, 0)
	scene.flight.orientation = Quaternion.IDENTITY
	scene._resolve_terrain_sweep(before)
	_check(scene.assist.landed and not scene.crashed, "valid ground contact lands without assist")
	var landed_orientation: Quaternion = scene.flight.orientation
	scene.touch_values["roll"] = 1.0
	scene.touch_values["pitch"] = 1.0
	scene._physics_process(0.1)
	_check(scene.flight.orientation.is_equal_approx(landed_orientation), "manually landed craft cannot pitch or roll")
	scene.touch_values["lift"] = 1.0
	scene._physics_process(0.1)
	_check(not scene.assist.landed, "lift permits takeoff after manual landing")
	scene._reset_flight()
	scene.flight.position = Vector3(0, -15, 0)
	scene.flight.velocity = Vector3(0, -5, 0)
	scene._resolve_terrain_sweep(before)
	_check(scene.crashed and scene.crash_panel.visible and not scene.assist.landed, "hard ground contact shows restart state")
	var crash_position: Vector3 = scene.flight.position
	scene.touch_values["pitch"] = 1.0
	scene._physics_process(0.1)
	_check(scene.flight.position == crash_position and scene.flight.velocity == Vector3.ZERO, "crashed craft remains stopped")
	scene._reset_flight()
	_check(not scene.crashed and not scene.crash_panel.visible, "restart clears crash")
	scene.queue_free()
	if not failed:
		print("Manual landing tests passed (contact is a prototype approximation)")
	quit(1 if failed else 0)
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
