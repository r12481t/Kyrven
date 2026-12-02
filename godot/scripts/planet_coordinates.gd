extends RefCounted
## Double-precision scalar geographic calculations around a local rendering origin.
## Latitudes/longitudes are radians, heights and distances are meters. Godot's
## default Vector3 may be single precision: never store planet-center positions
## in one. Rebase the local origin before local coordinates become large.
const RADIUS_METERS := 6370000.0

static func wrap_longitude(longitude: float) -> float:
	return fposmod(longitude + PI, TAU) - PI

# Output axes: X east, Y up, Z south (Godot forward is north).
# Half-angle identities avoid subtracting two approximately 6,370,000 m radii.
static func to_local(lat: float, lon: float, height: float, origin_lat: float, origin_lon: float, origin_height: float = 0.0) -> Vector3:
	var delta_lon := wrap_longitude(lon - origin_lon)
	var delta_lat := lat - origin_lat
	var cos_lat := cos(lat)
	var sin_half_lon := sin(delta_lon * 0.5)
	var one_minus_cos_lon := 2.0 * sin_half_lon * sin_half_lon
	var cos_angle_minus_one := -2.0 * (pow(sin(delta_lat * 0.5), 2) + cos(origin_lat) * cos_lat * sin_half_lon * sin_half_lon)
	var radius := RADIUS_METERS + height
	var east := radius * cos_lat * sin(delta_lon)
	var north := radius * (sin(delta_lat) + sin(origin_lat) * cos_lat * one_minus_cos_lon)
	var up := (height - origin_height) + radius * cos_angle_minus_one
	return Vector3(east, up, -north)

# Inverse for a local point: compute with scalar doubles before returning the
# geographic coordinates; the input is expected to remain close to the origin.
static func from_local(local: Vector3, origin_lat: float, origin_lon: float, origin_height: float = 0.0) -> Dictionary:
	var up := RADIUS_METERS + origin_height + float(local.y)
	var north := -float(local.z)
	var east := float(local.x)
	var axial := up * sin(origin_lat) + north * cos(origin_lat)
	var equatorial := up * cos(origin_lat) - north * sin(origin_lat)
	var equatorial_length := sqrt(equatorial * equatorial + east * east)
	var radius := sqrt(axial * axial + equatorial_length * equatorial_length)
	if radius < 0.001:
		return {"ok": false}
	return {"ok": true, "latitude": atan2(axial, equatorial_length), "longitude": wrap_longitude(origin_lon + atan2(east, equatorial)), "height": radius - RADIUS_METERS}

# Rotation from one local east/up/south frame to another. Unit-vector bases do
# not contain planet-scale positions, so single-precision Basis is appropriate.
static func frame_rotation(old_lat: float, old_lon: float, new_lat: float, new_lon: float) -> Basis:
	return (_frame(new_lat, new_lon).transposed() * _frame(old_lat, old_lon)).orthonormalized()

static func _frame(latitude: float, longitude: float) -> Basis:
	var east := Vector3(-sin(longitude), 0.0, cos(longitude))
	var up := Vector3(cos(latitude) * cos(longitude), sin(latitude), cos(latitude) * sin(longitude))
	var south := Vector3(sin(latitude) * cos(longitude), -cos(latitude), sin(latitude) * sin(longitude))
	return Basis(east, up, south).orthonormalized()
