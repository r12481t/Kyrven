extends SceneTree
const Generator = preload("res://scripts/settlement_generator.gd")
const Landing = preload("res://scripts/landing_assist.gd")
const Geo = preload("res://scripts/planet_coordinates.gd")
var failed := false

func _initialize() -> void:
	var ground := func(_lat: float, _lon: float): return {"land": true, "height": 42.0, "slope_degrees": 2.0}
	var water := func(_lat: float, _lon: float): return {"land": false}
	var free := func(_lat: float, _lon: float, _radius: float): return false
	var reserved := func(_lat: float, _lon: float, _radius: float): return true
	_check(Generator._tile_seed(1, Vector2i(1000, 900)) != Generator._tile_seed(2147483649, Vector2i(1000, 900)), "high seed bits affect generation")
	_check(Generator._tile_seed(1, Vector2i(1000, 900), 1) == Generator._tile_seed(2147483649, Vector2i(1000, 900), 1), "legacy seed mapping remains stable")
	var found := false
	for x in range(1000, 1100):
		var tile := Vector2i(x, 900)
		var a: Array[Dictionary] = Generator.generate(1234, tile, ground, free)
		var b: Array[Dictionary] = Generator.generate(1234, tile, ground, free)
		_check(a == b, "repeatable generation")
		_check(Generator.generate(1234, tile, water, free).is_empty(), "water rejected")
		_check(Generator.generate(1234, tile, ground, reserved).is_empty(), "reserved footprint rejected")
		if not a.is_empty():
			found = true
			_check(a != Generator.generate(5678, tile, ground, free), "different seed changes placement")
			for building in a:
				_check(building.height == 42.0, "building follows terrain")
				_check(building.has("variant"), "new settlements have building variants")
				var first: Dictionary = a[0]
				var spacing := Vector2((building.longitude - first.longitude) * Geo.RADIUS_METERS, (building.latitude - first.latitude) * Geo.RADIUS_METERS).length()
				_check(spacing < 400.0, "new buildings cluster into a settlement")
			var legacy: Array[Dictionary] = Generator.generate(1234, tile, ground, free, 2)
			if not legacy.is_empty():
				_check(not legacy[0].has("variant"), "older generator keeps original appearance")
	_check(found, "settlement candidates generated")
	var assist = Landing.new()
	var surface := {"valid": true, "point": Vector3.ZERO, "normal": Vector3.UP, "up": Vector3.UP}
	var clear := func(_point: Vector3, _normal: Vector3): return true
	var blocked := func(_point: Vector3, _normal: Vector3): return false
	_check(not assist.request(Vector3(0, 10, 0), Vector3.ZERO, surface, blocked).ok, "obstructions reject landing")
	_check(not assist.request(Vector3(0, 10, 0), Vector3(20, 0, 0), surface, clear).ok, "fast approach rejected")
	_check(assist.request(Vector3(0, 10, 0), Vector3.ZERO, surface, clear).ok, "valid approach accepted")
	var controls: Dictionary = assist.controls(Vector3(1, 10, 0), Vector3(2, 0, 0), Vector3.UP)
	_check(controls.assist_acceleration.x < 0.0 and controls.assist_acceleration.length() <= 6.0, "guidance applies bounded braking force")
	_check(controls.lift > 0.0 and controls.lift < 1.0 and assist.active and not assist.landed, "guidance requests descent without inventing contact")
	assist.cancel()
	_check(not assist.landed and not assist.active, "takeoff/cancel clears landing")
	if not failed:
		print("Settlement and landing foundation tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
