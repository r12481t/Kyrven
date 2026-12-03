extends RefCounted
## Local-frame landing assist controller. Suitable ground/obstacle information is
## supplied by the caller; it must check the entire craft footprint. No physics
## collisions or flight-scene integration are implied by this module.
const MAX_ALTITUDE := 30.0
const MAX_SPEED := 12.0
const MAX_SLOPE := 12.0
const DESCENT_SPEED := 2.5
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

# Caller must repeat obstacle checks during descent; if blocked, movement stops.
func step(position: Vector3, delta: float, obstacle_check: Callable, path_check: Callable = Callable()) -> Dictionary:
	if not active:
		return {"position": position, "active": false, "landed": landed}
	if not obstacle_check.call(target - normal * CLEARANCE, normal):
		active = false
		return {"position": position, "active": false, "landed": false, "reason": "Landing area obstructed"}
	if not is_finite(delta) or delta <= 0.0:
		return {"position": position, "active": true, "landed": false}
	var next := position.move_toward(target, DESCENT_SPEED * minf(delta, 0.1))
	if path_check.is_valid() and not path_check.call(position, next):
		active = false
		return {"position": position, "active": false, "landed": false, "reason": "Landing path intersects terrain"}
	if next.distance_to(target) < 0.001:
		next = target
		active = false
		landed = true
	return {"position": next, "active": active, "landed": landed}

func cancel() -> void:
	active = false
	landed = false
