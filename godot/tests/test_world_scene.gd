extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://world_test.tscn").instantiate()
	root.add_child(scene)
	_check(scene.stream.loaded.size() == 1, "initial terrain tile loaded")
	_check(scene._ground_at(Vector3.ZERO).valid, "ground query works")
	_check(absf(scene._ground_at(Vector3.ZERO).point.y + 20.0) < 0.01, "surface starts below craft")
	scene.flight.velocity = Vector3.ZERO
	scene._request_landing()
	_check(scene.assist.active, "landing request starts")
	for i in 100:
		scene._physics_process(0.1)
	_check(scene.assist.landed, "assisted landing completes")
	_check(absf(scene.flight.position.y + 18.0) < 0.05, "craft remains above surface")
	scene._reset_flight()
	_check(not scene.assist.landed and not scene.assist.active, "reset clears landing state")
	var fake := Node3D.new()
	scene.add_child(fake)
	scene.buildings[Vector2i(-1, -1)] = [{"node": fake, "base": Vector3(0, -20, 0), "radius": 10.0, "height": 12.0, "up": Vector3.UP}]
	scene._request_landing()
	_check(not scene.assist.active and scene.status_message == "Landing area obstructed", "building blocks landing")
	scene.flight.position = Vector3(30, -15, 0)
	scene.flight.velocity = Vector3(45, 0, 0)
	scene._resolve_building_collision(Vector3(-30, -15, 0))
	_check(scene.flight.position.x < -15.9 and scene.flight.velocity.length() < 0.001, "fast flight stops at building")
	scene.queue_free()
	quit(1 if failed else 0)

var failed := false
func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
