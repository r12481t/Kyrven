extends RefCounted
## Fixed spherical exclusion circles. No story locations are specified yet.
## Angles are degrees in the authored JSON; radii and footprint are meters.
const Geo = preload("res://scripts/planet_coordinates.gd")
const DEFAULT_PATH := "res://data/reserved_areas.json"
var areas: Array[Dictionary] = []

func load_file(path: String = DEFAULT_PATH) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "Cannot read fixed-area data"}
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY or parsed.get("format") != 1 or typeof(parsed.get("areas")) != TYPE_ARRAY:
		return {"ok": false, "error": "Invalid fixed-area data"}
	var checked: Array[Dictionary] = []
	for area in parsed.areas:
		if typeof(area) != TYPE_DICTIONARY:
			return {"ok": false, "error": "Invalid fixed area"}
		var lat = area.get("latitude_degrees")
		var lon = area.get("longitude_degrees")
		var radius = area.get("radius_m")
		if not _is_number(lat) or not _is_number(lon) or not _is_number(radius):
			return {"ok": false, "error": "Invalid fixed-area coordinates"}
		if not is_finite(float(lat)) or not is_finite(float(lon)) or not is_finite(float(radius)) or absf(float(lat)) > 90.0 or absf(float(lon)) > 180.0 or float(radius) < 0.0 or float(radius) > PI * Geo.RADIUS_METERS:
			return {"ok": false, "error": "Fixed area out of bounds"}
		checked.append({"latitude": deg_to_rad(float(lat)), "longitude": deg_to_rad(float(lon)), "radius": float(radius)})
	areas = checked
	return {"ok": true}

func _is_number(value) -> bool:
	return typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT

func contains(latitude: float, longitude: float, footprint_m: float) -> bool:
	# Invalid candidate coordinates are treated as reserved, not silently used.
	if not is_finite(latitude) or not is_finite(longitude) or not is_finite(footprint_m) or absf(latitude) > PI / 2.0 or footprint_m < 0.0:
		return true
	for area in areas:
		var dlat: float = latitude - area.latitude
		var dlon: float = Geo.wrap_longitude(longitude - area.longitude)
		var a: float = pow(sin(dlat / 2.0), 2) + cos(latitude) * cos(area.latitude) * pow(sin(dlon / 2.0), 2)
		var distance: float = 2.0 * Geo.RADIUS_METERS * asin(sqrt(clampf(a, 0.0, 1.0)))
		if distance <= float(area.radius) + footprint_m:
			return true
	return false
