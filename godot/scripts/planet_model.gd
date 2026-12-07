extends RefCounted
## Experimental world math, not yet connected to the flight scene.
## Units and terrain formula are placeholders, not authored world geography.
const RADIUS := 2000.0
const HEIGHT_SCALE := 24.0
const MAX_LANDING_ALTITUDE := 30.0
const MAX_LANDING_SPEED := 12.0
const MAX_LANDING_SLOPE_DEGREES := 12.0

# Defined in planet-centered coordinates. Independent of the settlement seed.
func height(direction: Vector3) -> float:
	var d := direction.normalized()
	return HEIGHT_SCALE * (0.55 * sin(d.x * 8.0 + d.z * 3.0) * cos(d.y * 7.0 - d.z * 4.0) + 0.25 * sin(d.z * 17.0 + d.y * 5.0))

func surface_point(direction: Vector3) -> Vector3:
	if direction.length_squared() < 0.000001:
		return Vector3.ZERO
	var d := direction.normalized()
	return d * (RADIUS + height(d))

func surface_normal(direction: Vector3) -> Vector3:
	var d := direction.normalized()
	if d.length_squared() < 0.000001:
		return Vector3.ZERO
	var tangent := d.cross(Vector3.UP)
	if tangent.length_squared() < 0.0001:
		tangent = d.cross(Vector3.RIGHT)
	tangent = tangent.normalized()
	var bitangent := d.cross(tangent).normalized()
	var epsilon := 0.0005
	var du := surface_point((d + tangent * epsilon).normalized()) - surface_point((d - tangent * epsilon).normalized())
	var dv := surface_point((d + bitangent * epsilon).normalized()) - surface_point((d - bitangent * epsilon).normalized())
	var n := du.cross(dv).normalized()
	return n if n.dot(d) > 0.0 else -n

# Reserve caps explicitly; no main-area locations have been invented.
# Each entry: {"direction": Vector3, "angular_radius": radians}.
func is_reserved(direction: Vector3, reserved: Array) -> bool:
	for area in reserved:
		var center: Vector3 = area.get("direction", Vector3.ZERO)
		var radius: float = area.get("angular_radius", 0.0)
		if center.length_squared() > 0.0 and direction.normalized().dot(center.normalized()) >= cos(clampf(radius, 0.0, PI)):
			return true
	return false

# Stable for a given Godot version, seed, count and reservation list.
# Returns settlement centers, not buildings; avoids rejection loops via bounded attempts.
func settlement_centers(seed_value: int, count: int, reserved: Array = []) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var centers: Array[Vector3] = []
	for attempt in maxi(0, count) * 30:
		if centers.size() >= count:
			break
		var y := rng.randf_range(-1.0, 1.0)
		var angle := rng.randf_range(0.0, TAU)
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var direction := Vector3(ring * cos(angle), y, ring * sin(angle))
		if is_reserved(direction, reserved):
			continue
		var slope := rad_to_deg(acos(clampf(surface_normal(direction).dot(direction), -1.0, 1.0)))
		if slope <= MAX_LANDING_SLOPE_DEGREES:
			centers.append(surface_point(direction))
	return centers

# Evaluates the point directly below the craft, not obstacles or terrain clearance.
func landing_candidate(position: Vector3, velocity: Vector3) -> Dictionary:
	if position.length_squared() < 0.000001:
		return {"ok": false, "reason": "No surface below"}
	var direction := position.normalized()
	var point := surface_point(direction)
	var altitude := position.length() - point.length()
	var normal := surface_normal(direction)
	var slope := rad_to_deg(acos(clampf(normal.dot(direction), -1.0, 1.0)))
	if altitude < 0.0 or altitude > MAX_LANDING_ALTITUDE:
		return {"ok": false, "reason": "Too far from surface"}
	if velocity.length() > MAX_LANDING_SPEED:
		return {"ok": false, "reason": "Slow down"}
	if slope > MAX_LANDING_SLOPE_DEGREES:
		return {"ok": false, "reason": "Slope too steep"}
	return {"ok": true, "point": point, "normal": normal, "altitude": altitude}
