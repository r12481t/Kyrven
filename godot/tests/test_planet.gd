extends SceneTree
const Planet = preload("res://scripts/planet_model.gd")
const SeedStore = preload("res://scripts/world_seed.gd")
var failed := false

func _initialize() -> void:
	var world = Planet.new()
	var a: Array[Vector3] = world.settlement_centers(1234, 20)
	var b: Array[Vector3] = world.settlement_centers(1234, 20)
	var c: Array[Vector3] = world.settlement_centers(5678, 20)
	_check(a.size() == 20 and a == b and a != c, "settlements are seed deterministic")
	var directions := [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD, Vector3(1, 2, 3).normalized()]
	for d in directions:
		_check(world.surface_point(d) == world.surface_point(d), "terrain is fixed")
		_check(world.surface_normal(d).dot(d) > 0.9, "surface normal faces outward")
	var reserved := [{"direction": Vector3.UP, "angular_radius": PI / 2.0}]
	var filtered: Array[Vector3] = world.settlement_centers(1234, 30, reserved)
	_check(filtered.size() == 30, "can generate outside a reserved area")
	for p in filtered:
		_check(not world.is_reserved(p.normalized(), reserved), "settlements avoid reserved areas")
	var p: Vector3 = world.surface_point(Vector3.UP)
	_check(world.landing_candidate(p + Vector3.UP * 5.0, Vector3.ZERO).ok, "nearby slow approach can land")
	_check(not world.landing_candidate(p + Vector3.UP * 100.0, Vector3.ZERO).ok, "reject high approach")
	_check(not world.landing_candidate(p + Vector3.UP * 5.0, Vector3(100, 0, 0)).ok, "reject fast approach")
	var store = SeedStore.new()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_world_seed.cfg"))
	var first: Dictionary = store.load_or_create("user://test_world_seed.cfg")
	var second: Dictionary = store.load_or_create("user://test_world_seed.cfg")
	_check(first.ok and second.ok and first.seed == second.seed, "seed persists")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_world_seed.cfg"))
	if not failed:
		print("Planet foundation tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
