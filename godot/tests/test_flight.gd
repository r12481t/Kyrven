extends SceneTree

const Flight = preload("res://scripts/flight_model.gd")
var failed := false

func _initialize() -> void:
	var craft = Flight.new()
	for i in 60:
		craft.step({"throttle": 1}, 1.0 / 60.0)
	_check(craft.throttle > 0.0 and craft.position.z < 0.0, "throttle moves forward")
	for i in 120:
		craft.step({"throttle": -1}, 1.0 / 60.0)
	_check(craft.throttle == 0.0, "throttle reaches zero")
	for i in 300:
		craft.step({}, 1.0 / 60.0)
	_check(craft.velocity.length() < 0.001, "ship can hover")
	var turning = Flight.new()
	for i in 120:
		turning.step({"yaw": 1}, 1.0 / 60.0)
	_check((turning.orientation * Vector3.FORWARD).x > 0.5, "yaw turns right")
	for i in 5000:
		turning.step({"pitch": 0.4, "roll": 0.6, "yaw": 0.3}, 1.0 / 60.0)
	_check(absf(turning.orientation.length() - 1.0) < 0.0001, "orientation remains normalized")
	var lateral = Flight.new()
	lateral.step({"strafe": 1, "lift": 1}, 0.1)
	_check(lateral.position.x > 0.0 and lateral.position.y > 0.0, "precision movement")
	if not failed:
		print("Godot flight simulation tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
