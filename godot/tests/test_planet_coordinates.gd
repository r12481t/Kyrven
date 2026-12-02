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
	_check(Tiles.tile_for(0.0, -PI) == Tiles.tile_for(0.0, PI), "tiles wrap at dateline")
	_check(Tiles.tile_for(PI / 2.0, 0.0).y == Tiles.LAT_ROWS - 1, "north pole is in last row")
	var neighbors: Array[Vector2i] = Tiles.neighborhood(Vector2i(0, 5), 1)
	_check(neighbors.size() == 9 and neighbors.has(Vector2i(Tiles.LON_COLUMNS - 1, 5)), "tile neighborhood wraps")
	_check(Tiles.neighborhood(Vector2i(0, 0), 1).size() == 6, "tile neighborhood clips at pole")
	if not failed:
		print("Planet coordinate and tile tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
