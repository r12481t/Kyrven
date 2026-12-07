extends RefCounted
## Local-frame landing guidance. The world checks the footprint and collision;
## this controller requests bounded acceleration, never moves the craft itself.
const FlightModel = preload("res://scripts/flight_model.gd")
const MAX_ALTITUDE := 30.0
const MAX_SPEED := 12.0
const MAX_SLOPE := 5.0
const DESCENT_SPEED := 1.0
const CLEARANCE := 6.0  # Matches the prototype craft collision radius.
var active := false
var landed := false
var target := Vector3.ZERO
var normal := Vector3.UP

func request(position: Vector3, velocity: Vector3, ground: Dictionary, obstacle_check: Callable) -> Dictionary:
	active = false
	landed = false
	if not ground.get("valid", false):
		return {"ok": false, "reason": "No suitable ground"}
	var point: Vector3 = ground.get("point", Vector3.ZERO)
	var up: Vector3 = ground.get("up", Vector3.UP)
	var surface_normal: Vector3 = ground.get("normal", Vector3.ZERO)
	if up.length_squared() < 0.99 or surface_normal.length_squared() < 0.99:
		return {"ok": false, "reason": "Invalid ground normal"}
	up = up.normalized()
	surface_normal = surface_normal.normalized()
	var altitude := (position - point).dot(up)
	if altitude < CLEARANCE or altitude > MAX_ALTITUDE:
		return {"ok": false, "reason": "Out of landing range"}
	if velocity.length() > MAX_SPEED:
		return {"ok": false, "reason": "Slow down"}
	if rad_to_deg(acos(clampf(surface_normal.dot(up), -1.0, 1.0))) > MAX_SLOPE:
		return {"ok": false, "reason": "Ground too steep"}
	if not obstacle_check.call(point, surface_normal):
		return {"ok": false, "reason": "Landing area obstructed"}
	target = point + surface_normal * CLEARANCE
	normal = surface_normal
	active = true
	return {"ok": true}

# Guidance uses velocity feedback and bounded thruster acceleration. It does
# not determine touchdown or overwrite the craft's position/velocity.
func controls(position: Vector3, velocity: Vector3, craft_up: Vector3) -> Dictionary:
	if not active:
		return {}
	var offset := target - position
	var horizontal_offset := offset - normal * offset.dot(normal)
	var vertical_speed := velocity.dot(normal)
	var horizontal_velocity := velocity - normal * vertical_speed
	var desired_horizontal := (horizontal_offset * 0.7).limit_length(2.0)
	var brake := ((desired_horizontal - horizontal_velocity) * 1.8).limit_length(6.0)
	# Wait for the craft to level and reduce sideways motion before descending.
	var aligned := craft_up.dot(normal) > cos(deg_to_rad(4.0)) and horizontal_velocity.length() < 2.0
	var desired_vertical := -DESCENT_SPEED if aligned else 0.0
	# Explicitly command enough vertical thrust to counter gravity, then track
	# the desired descent rate. Ground contact is still resolved by physics.
	var lift := clampf((FlightModel.GRAVITY + (desired_vertical - vertical_speed) * 2.0) / FlightModel.LIFT_ACCEL, -1.0, 1.0)
	return {"throttle_target": 0.0, "lift": lift, "assist_acceleration": brake, "landing_guidance": true}

func cancel() -> void:
	active = false
	landed = false
