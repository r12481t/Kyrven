extends SceneTree

const Flight = preload("res://scripts/flight_model.gd")
var failed := false

func _initialize() -> void:
	var craft = Flight.new()
	_check(craft.max_speed == 600.0, "fighter prototype targets 600 m/s sea-level equilibrium")
	for i in 60:
		craft.step({"throttle": 1}, 1.0 / 60.0)
	_check(craft.throttle > 0.0 and craft.position.z < 0.0, "throttle moves forward")
	for i in 120:
		craft.step({"throttle": -1}, 1.0 / 60.0)
	_check(craft.throttle == 0.0, "throttle reaches zero")
	var glide = Flight.new()
	glide.velocity = Vector3.FORWARD * 100.0
	for i in 300:
		glide.step({}, 1.0 / 60.0)
	_check(glide.velocity.length() < 100.0 and glide.velocity.length() > 1.0, "drag slows level gliding without instantly cancelling inertia")
	var falling_level = Flight.new()
	for i in 60:
		falling_level.step({}, 1.0 / 60.0)
	_check(falling_level.velocity.y < -14.0 and falling_level.position.y < -7.0, "1.5 g gravity pulls an unpowered stationary craft down")
	var powered_lift = Flight.new()
	for i in 60:
		powered_lift.step({"lift": 1.0}, 1.0 / 60.0)
	_check(powered_lift.velocity.y > 1.0, "pilot lift thrust can overcome gravity")
	var assisted_hover = Flight.new()
	assisted_hover.set_hover_assist(true)
	for i in 600:
		assisted_hover.altitude = assisted_hover.position.y
		assisted_hover.step({}, 1.0 / 60.0)
	_check(absf(assisted_hover.position.y) < 1.0 and absf(assisted_hover.velocity.y) < 0.5, "hover assist holds altitude under gravity")
	assisted_hover.set_hover_assist(false)
	for i in 60:
		assisted_hover.step({}, 1.0 / 60.0)
	_check(assisted_hover.velocity.y < -1.0, "switching hover assist off restores free fall")
	var trimmed = Flight.new()
	trimmed.velocity = Vector3.FORWARD * 100.0
	trimmed.step({}, 0.1)
	_check(absf(trimmed.velocity.y) < 0.1, "wing trim balances gravity in level flight at speed")
	var thin_air = Flight.new()
	thin_air.altitude = 20000.0
	thin_air.velocity = Vector3.FORWARD * 30.0
	thin_air.step({}, 0.1)
	var dense_air = Flight.new()
	dense_air.velocity = Vector3.FORWARD * 30.0
	dense_air.step({}, 0.1)
	_check(thin_air.velocity.y < dense_air.velocity.y, "thin air produces less lift at equal airspeed")
	var fast = Flight.new()
	fast.velocity = Vector3.FORWARD * 600.0
	fast.step({"throttle_target": 1.0}, 0.1)
	_check(absf(fast.velocity.length() - 600.0) < 0.1, "full throttle approaches configured level-flight speed without a hard clamp")
	var near_stall = Flight.new()
	near_stall.velocity = Vector3(0.0, -20.0, -70.0)
	var deep_stall = Flight.new()
	deep_stall.velocity = Vector3(0.0, -70.0, -70.0)
	var before_near: Vector3 = near_stall.velocity
	var before_deep: Vector3 = deep_stall.velocity
	near_stall.step({}, 0.1)
	deep_stall.step({}, 0.1)
	var near_lift_direction: Vector3 = Vector3.RIGHT.cross(before_near.normalized()).normalized()
	var deep_lift_direction: Vector3 = Vector3.RIGHT.cross(before_deep.normalized()).normalized()
	var near_lift: float = ((near_stall.velocity - before_near) / 0.1 + Vector3.UP * Flight.GRAVITY).dot(near_lift_direction)
	var deep_lift: float = ((deep_stall.velocity - before_deep) / 0.1 + Vector3.UP * Flight.GRAVITY).dot(deep_lift_direction)
	_check(deep_lift < near_lift * 0.6, "excess angle of attack reduces wing lift")
	var fast_hover = Flight.new()
	var fast_manual = Flight.new()
	fast_hover.velocity = Vector3.FORWARD * 200.0
	fast_manual.velocity = fast_hover.velocity
	fast_hover.set_hover_assist(true)
	fast_hover.step({"lift": 0.5}, 0.1)
	fast_manual.step({"lift": 0.5}, 0.1)
	_check(fast_hover.velocity.is_equal_approx(fast_manual.velocity), "hover assist yields to fighter flight at high speed")
	var falling = Flight.new()
	falling.orientation = Quaternion(Vector3.FORWARD, PI / 2.0)
	for i in 60:
		falling.step({}, 1.0 / 60.0)
	_check(falling.velocity.y < -1.0, "banked craft loses vertical support under gravity")
	craft.step({"throttle_target": 0.73}, 0.1)
	_check(absf(craft.throttle - 0.73) < 0.001, "absolute throttle slider sets level")
	craft.step({}, 0.1)
	_check(absf(craft.throttle - 0.73) < 0.001, "absolute throttle remains after release")
	craft.step({"throttle_target": NAN}, 0.1)
	_check(is_finite(craft.throttle), "invalid absolute throttle ignored")
	var turning = Flight.new()
	turning.step({"yaw": 1}, 1.0 / 60.0)
	_check(absf(turning.angular_velocity.y) < 0.2, "angular rates build progressively")
	for i in 120:
		turning.step({"yaw": 1}, 1.0 / 60.0)
	_check((turning.orientation * Vector3.FORWARD).x > 0.5, "yaw turns right")
	for i in 5000:
		turning.step({"pitch": 0.4, "roll": 0.6, "yaw": 0.3}, 1.0 / 60.0)
	_check(absf(turning.orientation.length() - 1.0) < 0.0001, "orientation remains normalized")
	var sprint = Flight.new()
	for i in 180:
		sprint.step({"throttle_target": 1.0}, 1.0 / 60.0)
	var forward_result: float = sprint.velocity.dot(Vector3.FORWARD)
	_check(forward_result >= 95.0 and forward_result <= 110.0, "full thrust reaches roughly 100 m/s in three seconds")
	var turn = Flight.new()
	turn.velocity = Vector3.FORWARD * 200.0
	for i in 120:
		turn.step({"yaw": 1.0, "throttle_target": 1.0}, 1.0 / 60.0)
	var nose: Vector3 = turn.orientation * Vector3.FORWARD
	var lateral_speed: float = absf(turn.velocity.dot(turn.orientation * Vector3.RIGHT))
	_check(nose.x > 0.35 and turn.velocity.x > 25.0 and lateral_speed < 45.0, "velocity follows a sustained yaw turn with limited lag")
	var bank = Flight.new()
	bank.velocity = Vector3.FORWARD * 200.0
	bank.orientation = Quaternion(Vector3.FORWARD, -PI / 4.0)
	for i in 120:
		bank.step({"pitch": 0.5, "throttle_target": 1.0}, 1.0 / 60.0)
	_check(absf(bank.velocity.x) > 5.0, "bank and pull curves the flight path")
	var low_thrust = Flight.new()
	var high_thrust = Flight.new()
	low_thrust.forward_acceleration = 10.0
	high_thrust.forward_acceleration = 40.0
	low_thrust.step({"throttle_target": 1.0}, 0.1)
	high_thrust.step({"throttle_target": 1.0}, 0.1)
	_check(high_thrust.velocity.z < low_thrust.velocity.z, "acceleration setting changes forward thrust")
	var facing = Flight.new()
	facing.orientation = Quaternion(Vector3.UP, -PI / 2.0)
	facing.velocity = Vector3.FORWARD * 30.0
	facing.step({"throttle_target": 1.0}, 0.1)
	_check(facing.velocity.x > 0.0 and facing.velocity.z < 0.0, "thrust follows the camera while retaining momentum")
	var lateral = Flight.new()
	lateral.step({"strafe": 1, "lift": 1}, 0.1)
	_check(lateral.position.x > 0.0 and lateral.position.y > 0.0, "independent thrusters accelerate the craft")
	if not failed:
		print("Godot flight simulation tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
