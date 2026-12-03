extends RefCounted
# Test-only mathematical plane approximation near the equator.
const Geo = preload("res://scripts/planet_coordinates.gd")
func height(latitude: float, _longitude: float) -> float:
	return latitude * Geo.RADIUS_METERS * 0.15
func is_land(_latitude: float, _longitude: float) -> bool:
	return true
