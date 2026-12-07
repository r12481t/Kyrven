extends SceneTree
const Collision = preload("res://scripts/obstacle_collision.gd")
var failed := false
func _initialize() -> void:
	var hit: float = Collision.first_hit(Vector3(-20, 5, 0), Vector3(20, 5, 0), Vector3.ZERO, Vector3.UP, 4.0, 10.0, 2.0)
	_check(absf(hit - 0.35) < 0.0001, "swept craft stops before building")
	_check(Collision.first_hit(Vector3(-20, 13, 0), Vector3(20, 13, 0), Vector3.ZERO, Vector3.UP, 4.0, 10.0, 2.0) < 0.0, "above building clears")
	_check(Collision.first_hit(Vector3(-20, 5, 20), Vector3(20, 5, 20), Vector3.ZERO, Vector3.UP, 4.0, 10.0, 2.0) < 0.0, "side clearance")
	_check(Collision.first_hit(Vector3(0, 30, 0), Vector3(0, -5, 0), Vector3.ZERO, Vector3.UP, 4.0, 10.0, 2.0) >= 0.0, "vertical sweep detects roof")
	_check(Collision.first_hit(Vector3(0, 5, 0), Vector3(0, 5, 0), Vector3.ZERO, Vector3.UP, 4.0, 10.0, 2.0) == 0.0, "initial overlap detected")
	_check(Collision.first_hit(Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Vector3.ZERO, 4.0, 10.0, 2.0) < 0.0, "invalid axis rejected")
	if not failed:
		print("Swept obstacle collision tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
