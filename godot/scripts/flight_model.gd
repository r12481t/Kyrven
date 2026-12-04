extends RefCounted
## Device-independent arcade flight simulation. Godot forward is -Z.
## Tuning is provisional; presentation, world, UI and device adapters are not implemented.

var position := Vector3.ZERO
var orientation := Quaternion.IDENTITY
var velocity := Vector3.ZERO
var throttle := 0.0
var max_speed := 135.0
var strafe_speed := 9.0
var response := 4.0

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
	var local_target := Vector3(_axis(controls, "strafe") * strafe_speed, _axis(controls, "lift") * strafe_speed, -throttle * max_speed)
	var desired := orientation * local_target
	velocity = velocity.lerp(desired, 1.0 - exp(-response * dt))
	position += velocity * dt

func _axis(controls: Dictionary, name: String) -> float:
	var value = controls.get(name, 0.0)
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return 0.0
	if not is_finite(float(value)):
		return 0.0
	return clampf(float(value), -1.0, 1.0)
