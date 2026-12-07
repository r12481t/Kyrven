extends SceneTree
const Geo = preload("res://scripts/planet_coordinates.gd")
const Tiles = preload("res://scripts/terrain_tiles.gd")
var failed := false

func _initialize() -> void:
	_check(absf(Geo.RADIUS_METERS * 2.0 - 12740000.0) < 0.01, "specified diameter")
	var origin_lat := deg_to_rad(45.0)
	var origin_lon := deg_to_rad(179.9999)
	_check(Geo.to_local(origin_lat, origin_lon, 30.0, origin_lat, origin_lon, 30.0).length() < 0.001, "origin maps to zero")
	var point := Vector3(125.0, 17.0, -230.0)
	var geo: Dictionary = Geo.from_local(point, origin_lat, origin_lon, 30.0)
	_check(geo.ok, "local point converts to geographic")
	var back: Vector3 = Geo.to_local(geo.latitude, geo.longitude, geo.height, origin_lat, origin_lon, 30.0)
	_check(back.distance_to(point) < 0.01, "local precision and dateline round trip")
	var near_dateline := Geo.to_local(0.0, deg_to_rad(-179.9999), 0.0, 0.0, deg_to_rad(179.9999))
	_check(near_dateline.x > 20.0 and near_dateline.x < 23.0, "short route across dateline")
	for latitude in [deg_to_rad(89.999), deg_to_rad(-89.999), 0.0]:
		var p := Vector3(20.0, 50.0, 40.0)
		var coord: Dictionary = Geo.from_local(p, latitude, 2.0)
		var roundtrip: Vector3 = Geo.to_local(coord.latitude, coord.longitude, coord.height, latitude, 2.0)
		_check(roundtrip.distance_to(p) < 0.01, "round trip near poles and equator")
	var rotation: Basis = Geo.frame_rotation(0.3, 0.5, -0.2, -0.7)
	var inverse: Basis = Geo.frame_rotation(-0.2, -0.7, 0.3, 0.5)
	var direction := Vector3(0.2, -0.4, 0.8).normalized()
	_check((inverse * (rotation * direction)).distance_to(direction) < 0.00001, "local frame rotation round trip")
	# Reframe a nearby point across the date line and compare with a direct
	# coordinate conversion. This catches rotation direction/handedness bugs.
	var old_lat := deg_to_rad(25.0)
	var old_lon := deg_to_rad(179.99)
	var new_lat := deg_to_rad(25.01)
	var new_lon := deg_to_rad(-179.99)
	var test_lat := deg_to_rad(25.012)
	var test_lon := deg_to_rad(-179.985)
	var old_point: Vector3 = Geo.to_local(test_lat, test_lon, 80.0, old_lat, old_lon, 100.0)
	var shift: Vector3 = Geo.to_local(old_lat, old_lon, 100.0, new_lat, new_lon, 40.0)
	var reframed: Vector3 = Geo.frame_rotation(old_lat, old_lon, new_lat, new_lon) * old_point + shift
	var direct: Vector3 = Geo.to_local(test_lat, test_lon, 80.0, new_lat, new_lon, 40.0)
	_check(reframed.distance_to(direct) < 0.05, "rebase agrees with direct conversion across date line")
	var traveled_lon := 0.0
	for i in 4000:
		var traveled: Dictionary = Geo.from_local(Vector3(10000, 0, 0), 0.0, traveled_lon)
		traveled_lon = traveled.longitude
	var expected_lon: float = Geo.wrap_longitude(4000.0 * atan2(10000.0, Geo.RADIUS_METERS))
	_check(absf(Geo.wrap_longitude(traveled_lon - expected_lon)) < 0.000001, "repeated local rebase crosses around globe")
	_check(Tiles.tile_for(0.0, -PI) == Tiles.tile_for(0.0, PI), "tiles wrap at dateline")
	_check(Tiles.tile_for(PI / 2.0, 0.0).y == Tiles.LAT_ROWS - 1, "north pole is in last row")
	var neighbors: Array[Vector2i] = Tiles.neighborhood(Vector2i(0, 5), 1)
	_check(neighbors.size() == 9 and neighbors.has(Vector2i(Tiles.LON_COLUMNS - 1, 5)), "tile neighborhood wraps")
	var polar: Array[Vector2i] = Tiles.neighborhood(Vector2i(0, 0), 1)
	_check(polar.size() == 9 and polar.has(Vector2i(Tiles.LON_COLUMNS / 2, 0)), "tile neighborhood reflects across pole")
	if not failed:
		print("Planet coordinate and tile tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
