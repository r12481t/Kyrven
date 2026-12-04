extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	_check(scene.stream.active_job != null, "initial terrain build started")
	var initial_rows: int = scene.stream.active_job.next_row
	scene._physics_process(1.0 / 60.0)
	_check(scene.stream.active_job != null and scene.stream.active_job.next_row > initial_rows, "streaming advances between 250 ms replans")
	_check(not scene._world_ready_at(Vector3.ZERO), "flight waits while footprint tiles are unknown")
	_check(scene._ground_at(Vector3.ZERO).valid, "ground query works")
	scene._update_ground_hud(scene._ground_at(Vector3.ZERO), 0.1)
	_check(scene.ground_hud.text.contains("GROUND 20 m") and scene.ground_hud.text.contains("V/S"), "terrain height and vertical speed appear on HUD")
	scene._update_ground_hud({"valid": false}, 0.1)
	_check(scene.ground_hud.text.contains("GROUND --"), "unavailable surface shown as unknown")
	_check(scene._landing_path_clear(Vector3(0, 0, 0), Vector3(0, -14, 0)), "safe landing path clears terrain")
	_check(not scene._landing_path_clear(Vector3(0, 0, 0), Vector3(0, -30, 0)), "landing path through ground is rejected")
	_check(absf(scene._ground_at(Vector3.ZERO).point.y + 20.0) < 0.01, "surface starts below craft")
	scene.flight.velocity = Vector3.ZERO
	scene._request_landing()
	_check(not scene.assist.active, "landing waits for nearby tiles")
	for i in 200:
		scene._update_world()
	_check(scene._world_ready_at(Vector3.ZERO), "flight allowed when footprint tiles are ready")
	var landing_key := InputEventKey.new()
	landing_key.physical_keycode = KEY_L
	landing_key.pressed = true
	scene._unhandled_key_input(landing_key)
	_check(scene.assist.active, "keyboard landing mapping starts assist")
	scene._unhandled_key_input(landing_key)
	_check(not scene.assist.active, "keyboard landing mapping cancels assist")
	scene._request_landing()
	_check(scene.assist.active, "landing request starts after terrain is loaded")
	scene.touch_values["roll"] = 1.0
	scene._physics_process(0.1)
	_check(not scene.assist.active, "pilot input cancels landing assist")
	scene.touch_values.clear()
	scene.flight.position = Vector3.ZERO
	scene.flight.velocity = Vector3.ZERO
	scene.flight.orientation = Quaternion(Vector3.RIGHT, 0.4)
	scene._request_landing()
	for i in 100:
		scene._physics_process(0.1)
	_check(scene.assist.landed, "assisted landing completes")
	_check((scene.flight.orientation * Vector3.UP).dot(Vector3.UP) > 0.999, "assisted landing levels craft")
	_check(absf(scene.flight.position.y + 14.0) < 0.05, "craft remains above surface")
	scene._reset_flight()
	_check(not scene.assist.landed and not scene.assist.active, "reset clears landing state")
	# A clear target does not guarantee a clear descent path. Inject a nearby
	# roof after requesting assist to verify the swept building check aborts.
	scene._request_landing()
	scene.assist.target = Vector3(10, -14, 0)
	var path_obstacle := Node3D.new()
	scene.add_child(path_obstacle)
	scene.buildings[Vector2i(-2, -2)] = [{"node": path_obstacle, "base": Vector3(-4.1, -20, 0), "radius": 8.0, "height": 30.0, "up": Vector3.UP}]
	scene._physics_process(0.1)
	_check(not scene.assist.active and not scene.assist.landed and scene.status_message == "Landing path obstructed", "landing aborts for an obstructed descent path")
	scene.buildings.erase(Vector2i(-2, -2))
	path_obstacle.queue_free()
	scene._reset_flight()
	var fake := Node3D.new()
	scene.add_child(fake)
	scene.buildings[Vector2i(-1, -1)] = [{"node": fake, "base": Vector3(0, -20, 0), "radius": 10.0, "height": 12.0, "up": Vector3.UP}]
	scene._request_landing()
	_check(not scene.assist.active and scene.status_message == "Landing area obstructed", "building blocks landing")
	scene.flight.position = Vector3(30, -15, 0)
	scene.flight.velocity = Vector3(45, 0, 0)
	scene._resolve_building_collision(Vector3(-30, -15, 0))
	_check(scene.flight.position.x < -15.9 and scene.flight.velocity.length() < 0.001, "fast flight stops at building")
	scene.flight.position = Vector3(40, -30, 0)
	scene.flight.velocity = Vector3(0, -45, 0)
	scene._resolve_terrain_sweep(Vector3(40, 0, 0))
	_check(scene.flight.position.y >= -14.1 and scene.flight.velocity.length() < 0.001, "terrain sweep stops descent before ground")
	# A craft-radius clearance must be measured perpendicular to sloped ground,
	# not just vertically, or the craft sphere penetrates the visible surface.
	scene.terrain = load("res://tests/sloped_test_terrain.gd").new()
	scene.flight.position = Vector3(0, -14, 0)
	scene.flight.velocity = Vector3(0, -1, 0)
	scene._keep_above_surface()
	var slope_ground: Dictionary = scene._ground_at(scene.flight.position)
	_check((scene.flight.position - slope_ground.point).dot(slope_ground.normal) >= 5.99, "sloped contact preserves sphere clearance")
	scene.terrain = null
	scene.flight.position = Vector3(40, 0, -1000)
	scene._resolve_terrain_sweep(Vector3(40, 0, 0))
	_check(scene.flight.position == Vector3(40, 0, 0), "oversized terrain sweep fails closed")
	var Geo = load("res://scripts/planet_coordinates.gd")
	scene.buildings.erase(Vector2i(-1, -1))
	scene.flight.position = Vector3(2500, 50, -200)
	scene.flight.velocity = Vector3(12, 3, -4)
	var before: Dictionary = Geo.from_local(scene.flight.position, scene.origin_lat, scene.origin_lon, scene.origin_height)
	var previous_speed: float = scene.flight.velocity.length()
	var gate_distance: float = scene.flight.position.distance_to(scene.course_positions[0])
	var retained_tile: Vector2i = scene.stream.loaded.keys()[0]
	var retained_node = scene.stream.loaded[retained_tile]
	scene._rebase_to_craft()
	_check(scene.stream.loaded.has(retained_tile) and scene.stream.loaded[retained_tile] == retained_node, "rebase retains nearby terrain mesh")
	var after: Dictionary = Geo.from_local(scene.flight.position, scene.origin_lat, scene.origin_lon, scene.origin_height)
	_check(scene.flight.position.length() < 0.1, "rebase moves craft near local origin")
	_check(absf(before.latitude - after.latitude) < 0.00000001 and absf(before.longitude - after.longitude) < 0.00000001, "rebase preserves geographic location")
	_check(absf(previous_speed - scene.flight.velocity.length()) < 0.01, "rebase preserves speed")
	_check(absf(gate_distance - scene.flight.position.distance_to(scene.course_positions[0])) < 0.1, "rebase preserves gate distance")
	scene._reset_flight()
	_check(scene.flight.position.length() < 0.01 and absf(scene.origin_lat - scene.spawn_lat) < 0.00000001, "reset returns to spawn frame")
	scene.queue_free()
	quit(1 if failed else 0)

var failed := false
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
