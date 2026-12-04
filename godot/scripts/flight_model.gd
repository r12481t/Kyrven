extends RefCounted
## Provisional force-based VTOL flight. Godot forward is -Z.
## Linear motion integrates thrust, gravity, assisted hover, wing lift and drag.
## Rotation and terrain contact are still simplified; this is not a certified
## aircraft or rigid-body simulation and all coefficients need playtesting.

var position := Vector3.ZERO
var orientation := Quaternion.IDENTITY
var velocity := Vector3.ZERO
var throttle := 0.0
var max_speed := 135.0
var strafe_speed := 9.0
var world_up := Vector3.UP
const GRAVITY := 9.81
const FORWARD_ACCEL := 24.0
const LINEAR_DRAG := 0.04
const SIDE_DRAG := 0.20
const VERTICAL_DRAG := 0.55
const CONTROL_ACCEL := 7.0
const WING_LIFT_COEFFICIENT := 0.0003
const MAX_WING_ACCEL := 8.0

func step(controls: Dictionary, delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	var dt := minf(delta, 0.1)
	var pitch := _axis(controls, "pitch")
	var roll := _axis(controls, "roll")
	var yaw := _axis(controls, "yaw")
	# Positive pitch lifts the nose; positive yaw and roll turn/bank right.
	var angular := Vector3(pitch * 1.1, -yaw * 0.8, -roll * 1.5)
	if angular.length_squared() > 0.0:
		orientation = (orientation * Quaternion(angular.normalized(), angular.length() * dt)).normalized()
	var target = controls.get("throttle_target", null)
	if (typeof(target) == TYPE_FLOAT or typeof(target) == TYPE_INT) and is_finite(float(target)):
		throttle = clampf(float(target), 0.0, 1.0)
	else:
		throttle = clampf(throttle + _axis(controls, "throttle") * 0.5 * dt, 0.0, 1.0)
	var up := world_up.normalized() if world_up.is_finite() and world_up.length_squared() > 0.5 else Vector3.UP
	var forward: Vector3 = orientation * Vector3.FORWARD
	var right: Vector3 = orientation * Vector3.RIGHT
	var ship_up: Vector3 = orientation * Vector3.UP
	var forward_speed := velocity.dot(forward)
	# Wing lift is a bounded test approximation, not a full airfoil model.
	var wing_accel := minf(MAX_WING_ACCEL, maxf(0.0, forward_speed) * maxf(0.0, forward_speed) * WING_LIFT_COEFFICIENT)
	var hover_accel := maxf(0.0, GRAVITY - maxf(0.0, ship_up.dot(up)) * wing_accel)
	var upward_control := _axis(controls, "lift") * CONTROL_ACCEL
	var thrust := forward * (throttle * FORWARD_ACCEL) + right * (_axis(controls, "strafe") * CONTROL_ACCEL)
	var lift := ship_up * (wing_accel + maxf(0.0, hover_accel + upward_control))
	var drag_coefficient := maxf(0.0, (FORWARD_ACCEL - LINEAR_DRAG * max_speed) / (max_speed * max_speed))
	var drag := -velocity * (LINEAR_DRAG + drag_coefficient * velocity.length())
	# Extra lateral/vertical damping approximates stabilisation, not a brake.
	drag -= right * velocity.dot(right) * SIDE_DRAG
	drag -= up * velocity.dot(up) * VERTICAL_DRAG
	# Landing guidance can request a bounded horizontal stabilisation force;
	# it never teleports or directly sets velocity.
	var requested = controls.get("assist_acceleration", Vector3.ZERO)
	var assist_acceleration := Vector3.ZERO
	if requested is Vector3 and requested.is_finite():
		assist_acceleration = requested.limit_length(6.0)
	var acceleration := thrust + lift - up * GRAVITY + drag + assist_acceleration
	velocity += acceleration * dt
	position += velocity * dt

func _axis(controls: Dictionary, name: String) -> float:
	var value = controls.get(name, 0.0)
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return 0.0
	if not is_finite(float(value)):
		return 0.0
	return clampf(float(value), -1.0, 1.0)
