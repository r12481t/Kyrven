extends RefCounted
## Conservative swept sphere against finite upright building cylinders.
## Local-frame coordinates only; the caller supplies a unit radial up vector.
## Cylinder radius must enclose the complete building footprint.

static func first_hit(start: Vector3, end: Vector3, base: Vector3, up: Vector3, radius: float, height: float, craft_radius: float) -> float:
	if up.length_squared() < 0.0001 or radius < 0.0 or height < 0.0 or craft_radius < 0.0:
		return -1.0
	up = up.normalized()
	var relative := start - base
	var movement := end - start
	var h0 := relative.dot(up)
	var dh := movement.dot(up)
	var low := -craft_radius
	var high := height + craft_radius
	var enter := 0.0
	var exit := 1.0
	if absf(dh) < 0.000001:
		if h0 < low or h0 > high:
			return -1.0
	else:
		var t1 := (low - h0) / dh
		var t2 := (high - h0) / dh
		enter = maxf(enter, minf(t1, t2))
		exit = minf(exit, maxf(t1, t2))
	var horizontal := relative - up * h0
	var horizontal_move := movement - up * dh
	var expanded := radius + craft_radius
	var a := horizontal_move.length_squared()
	var b := 2.0 * horizontal.dot(horizontal_move)
	var c := horizontal.length_squared() - expanded * expanded
	if a < 0.00000001:
		if c > 0.0:
			return -1.0
	else:
		var discriminant := b * b - 4.0 * a * c
		if discriminant < 0.0:
			return -1.0
		var root := sqrt(maxf(0.0, discriminant))
		enter = maxf(enter, (-b - root) / (2.0 * a))
		exit = minf(exit, (-b + root) / (2.0 * a))
	if enter > exit or exit < 0.0 or enter > 1.0:
		return -1.0
	return clampf(enter, 0.0, 1.0)
