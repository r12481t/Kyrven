extends RefCounted
## Prototype trial limits agreed for manual touchdowns. This evaluates contact;
## terrain shape, water, footprint and obstacles are supplied by the caller.
const MAX_SLOPE_DEGREES := 5.0
const MAX_ATTITUDE_DEGREES := 5.0
const MAX_DOWN_MPS := 2.0
const MAX_HORIZONTAL_MPS := 3.0

static func safe(velocity: Vector3, orientation: Quaternion, up: Vector3, normal: Vector3, site_clear: bool) -> bool:
	if not site_clear or not velocity.is_finite() or not up.is_finite() or not normal.is_finite() or up.length_squared() < 0.5 or normal.length_squared() < 0.5:
		return false
	if not is_finite(orientation.x) or not is_finite(orientation.y) or not is_finite(orientation.z) or not is_finite(orientation.w) or absf(orientation.length() - 1.0) > 0.01:
		return false
	up = up.normalized()
	normal = normal.normalized()
	if normal.dot(up) < cos(deg_to_rad(MAX_SLOPE_DEGREES)):
		return false
	var forward := orientation * Vector3.FORWARD
	var right := orientation * Vector3.RIGHT
	var limit := sin(deg_to_rad(MAX_ATTITUDE_DEGREES))
	if absf(forward.dot(up)) > limit or absf(right.dot(up)) > limit or (orientation * Vector3.UP).dot(up) <= 0.0:
		return false
	var vertical_speed := velocity.dot(up)
	var horizontal_speed := (velocity - up * vertical_speed).length()
	return vertical_speed >= -MAX_DOWN_MPS and horizontal_speed <= MAX_HORIZONTAL_MPS
