extends RefCounted
## Prototype advisory, not terrain-avoidance, a building sensor, or certified avionics.
## Height is along local planetary up to terrain directly beneath the craft;
## vertical speed is radial and does not predict rising terrain ahead.
const MIN_SINK_SPEED := 3.0
const MIN_WARNING_HEIGHT := 80.0
const LOOKAHEAD_SECONDS := 5.0
const BUFFER_METERS := 20.0

static func calculate(position: Vector3, velocity: Vector3, ground: Dictionary, suppressed: bool = false) -> Dictionary:
	if not ground.get("valid", false):
		return {"valid": false, "warning": false}
	var point = ground.get("point")
	var up = ground.get("up")
	if typeof(point) != TYPE_VECTOR3 or typeof(up) != TYPE_VECTOR3 or not point.is_finite() or not up.is_finite() or up.length_squared() < 0.5 or not position.is_finite() or not velocity.is_finite():
		return {"valid": false, "warning": false}
	up = up.normalized()
	var height: float = maxf(0.0, (position - point).dot(up))
	var vertical_speed: float = velocity.dot(up)
	var warning := not suppressed and vertical_speed < -MIN_SINK_SPEED and height <= maxf(MIN_WARNING_HEIGHT, -vertical_speed * LOOKAHEAD_SECONDS + BUFFER_METERS)
	return {"valid": true, "height": height, "vertical_speed": vertical_speed, "warning": warning}
