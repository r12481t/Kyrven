extends RefCounted
## Experimental fighter-like VTOL: forces integrate into velocity and position.
## This is an assisted game model, not an F-15 flight envelope or certified sim.

var position := Vector3.ZERO
var orientation := Quaternion.IDENTITY
var angular_velocity := Vector3.ZERO # body-frame radians/second
var velocity := Vector3.ZERO
var throttle := 0.0
var max_speed := 600.0 # approximate sea-level, level-flight equilibrium, m/s
var forward_acceleration := 35.0 # full-throttle thrust / mass, m/s²
var world_up := Vector3.UP
var altitude := 0.0 # metres above datum, set by the scene
var hover_assist := false
var hover_target_altitude := 0.0
var _hover_target_valid := false
const GRAVITY := 14.715 # experimental 1.5 g; not a canonical planet fact
const LIFT_ACCEL := 28.0
const CONTROL_ACCEL := 7.0
const WING_AREA_PER_MASS := 0.025 # provisional m²/kg
const MAX_WING_ACCEL := 9.0 * GRAVITY
const HOVER_FULL_SPEED := 70.0
const HOVER_END_SPEED := 140.0

func set_hover_assist(enabled: bool) -> void:
	hover_assist = enabled
	_hover_target_valid = false

func step(controls: Dictionary, delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	var dt := minf(delta, 0.1)
	var pitch := _axis(controls, "pitch")
	var roll := _axis(controls, "roll")
	var yaw := _axis(controls, "yaw")
	# Body angular rates respond over time rather than changing instantly.
	# Positive pitch lifts the nose; positive yaw and roll turn/bank right.
	# Avoid asking the nose to rotate faster than aerodynamic forces can
	# plausibly turn the flight path at speed; roll remains independent.
	var speed_for_turn := maxf(velocity.length(), 1.0)
	var pitch_rate := minf(1.1, 75.0 / speed_for_turn)
	var yaw_rate := minf(0.8, 55.0 / speed_for_turn)
	var desired_rates := Vector3(pitch * pitch_rate, -yaw * yaw_rate, -roll * 1.5)
	angular_velocity = angular_velocity.lerp(desired_rates, 1.0 - exp(-4.0 * dt))
	if angular_velocity.length_squared() > 0.0000001:
		orientation = (orientation * Quaternion(angular_velocity.normalized(), angular_velocity.length() * dt)).normalized()
	var target = controls.get("throttle_target", null)
	if (typeof(target) == TYPE_FLOAT or typeof(target) == TYPE_INT) and is_finite(float(target)):
		throttle = clampf(float(target), 0.0, 1.0)
	else:
		throttle = clampf(throttle + _axis(controls, "throttle") * 0.5 * dt, 0.0, 1.0)
	var up := world_up.normalized() if world_up.is_finite() and world_up.length_squared() > 0.5 else Vector3.UP
	var forward: Vector3 = orientation * Vector3.FORWARD
	var right: Vector3 = orientation * Vector3.RIGHT
	var ship_up: Vector3 = orientation * Vector3.UP
	var speed := velocity.length()
	var forward_speed := maxf(0.0, velocity.dot(forward))
	var density := exp(-clampf(altitude, 0.0, 30000.0) / 8500.0)
	# Dynamic pressure and angle of attack determine lift. A small automatic
	# trim supports level flight; high angle of attack reduces lift (stall).
	var q_area := 0.5 * 1.225 * density * forward_speed * forward_speed * WING_AREA_PER_MASS
	var wing_accel := 0.0
	var lift_direction := ship_up
	if q_area > 0.01 and speed > 1.0:
		var aoa := atan2(-velocity.dot(ship_up), forward_speed)
		var trim := minf(0.35, GRAVITY / q_area)
		var coefficient := clampf(trim + 3.5 * aoa, -1.1, 1.3)
		var stall := 1.0 - 0.8 * smoothstep(deg_to_rad(16.0), deg_to_rad(36.0), absf(aoa))
		wing_accel = clampf(q_area * coefficient * stall, -MAX_WING_ACCEL, MAX_WING_ACCEL)
		var projected := right.cross(velocity.normalized())
		if projected.length_squared() > 0.001:
			lift_direction = projected.normalized()
	var lift_input := _axis(controls, "lift")
	var lift_thrust := lift_input * LIFT_ACCEL
	var assist_weight := 1.0 - smoothstep(HOVER_FULL_SPEED, HOVER_END_SPEED, speed)
	if hover_assist and not controls.get("landing_guidance", false) and assist_weight > 0.0:
		if not _hover_target_valid or absf(lift_input) > 0.05:
			hover_target_altitude = altitude
			_hover_target_valid = true
		var desired_vertical_speed := lift_input * 8.0
		if absf(lift_input) <= 0.05:
			desired_vertical_speed = clampf((hover_target_altitude - altitude) * 0.5, -4.0, 4.0)
		var vertical_speed := velocity.dot(up)
		var alignment := ship_up.dot(up)
		var vertical_wing := wing_accel * lift_direction.dot(up)
		# No impossible hover when inverted: finite, ship-aligned VTOL thrust.
		var needed := (GRAVITY - vertical_wing + (desired_vertical_speed - vertical_speed) * 2.0) / maxf(alignment, 0.35)
		lift_thrust = lerpf(lift_thrust, clampf(needed, 0.0, LIFT_ACCEL), assist_weight)
	else:
		_hover_target_valid = false
	# Air-breathing thrust falls with atmospheric density in this prototype;
	# separate VTOL thrusters retain their low-speed authority.
	var thrust := forward * (throttle * forward_acceleration * density) + right * (_axis(controls, "strafe") * CONTROL_ACCEL) + ship_up * lift_thrust
	# Quadratic drag and a modest transonic rise. Calibrated at sea level so
	# max_speed is an equilibrium target, not a hard velocity clamp.
	var transonic := 1.0 + 0.35 * smoothstep(280.0, 380.0, speed)
	var max_transonic := 1.0 + 0.35 * smoothstep(280.0, 380.0, max_speed)
	var drag_accel := density * forward_acceleration * speed * speed * transonic / (max_speed * max_speed * max_transonic)
	var induced := (wing_accel * wing_accel) / maxf(q_area * 15.0, 1.0)
	var drag := Vector3.ZERO
	if speed > 0.001:
		drag = -velocity / speed * (drag_accel + induced)
	# Side-slip damping supplies aerodynamic stability, capped to avoid
	# snapping velocity to the nose when the craft makes a sudden turn.
	var slip_accel := clampf(velocity.dot(right) * density * speed * 0.006, -55.0, 55.0)
	drag -= right * slip_accel
	var requested = controls.get("assist_acceleration", Vector3.ZERO)
	var landing_acceleration := Vector3.ZERO
	if requested is Vector3 and requested.is_finite():
		landing_acceleration = requested.limit_length(6.0)
	var acceleration := thrust + lift_direction * wing_accel - up * GRAVITY + drag + landing_acceleration
	velocity += acceleration * dt
	position += velocity * dt

func _axis(controls: Dictionary, name: String) -> float:
	var value = controls.get(name, 0.0)
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return 0.0
	if not is_finite(float(value)):
		return 0.0
	return clampf(float(value), -1.0, 1.0)
