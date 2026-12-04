extends Control
## Non-interactive display. Flight scene owns touch IDs and updates these values.
var kind := "stick"
var value := Vector2.ZERO
var throttle := 0.0
var precision := false

func _draw() -> void:
	if kind == "stick":
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.44
		draw_circle(center, radius, Color(0.05, 0.10, 0.15, 0.55))
		draw_arc(center, radius, 0.0, TAU, 48, Color(0.8, 0.9, 1.0, 0.65), 2.0, true)
		draw_circle(center + value * radius, radius * 0.28, Color(0.75, 0.9, 1.0, 0.78))
	else:
		var track := Rect2(size.x * 0.36, 12.0, size.x * 0.28, size.y - 24.0)
		draw_rect(track, Color(0.05, 0.10, 0.15, 0.7))
		draw_rect(track, Color(0.8, 0.9, 1.0, 0.7), false, 2.0)
		var y := lerpf(track.end.y, track.position.y, clampf(throttle, 0.0, 1.0))
		draw_rect(Rect2(6.0, y - 9.0, size.x - 12.0, 18.0), Color(0.75, 0.9, 1.0, 0.9))
