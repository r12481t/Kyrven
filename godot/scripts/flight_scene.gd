extends Node3D

const Flight = preload("res://scripts/flight_model.gd")
const MobileVisual = preload("res://scripts/mobile_control_visual.gd")
const Cockpit = preload("res://assets/lark-cockpit.glb")
const CLOUD_MODELS = [preload("res://assets/cloud-101.glb"), preload("res://assets/cloud-202.glb"), preload("res://assets/cloud-303.glb"), preload("res://assets/cloud-404.glb"), preload("res://assets/cloud-505.glb"), preload("res://assets/cloud-606.glb")]
var flight = Flight.new()
var touch_values := {}
var touch_held := {}
var touch_pointers := {}
var touch_captured := {}
var touch_regions: Array[Dictionary] = []
var stick_control: Control
var throttle_control: Control
var precision_button: Button
var stick_pointer := -1
var throttle_pointer := -1
var stick_vector := Vector2.ZERO
var precision_mode := false
var throttle_target := 0.0
var throttle_pending := false
var craft: Node3D
var readout: Label
var course_nodes: Array[MeshInstance3D] = []
var course_positions: Array[Vector3] = [Vector3(0, 0, -60), Vector3(12, 5, -125), Vector3(-10, 10, -190), Vector3(0, 0, -255)]
var checkpoint := 0
var elapsed := 0.0

func _ready() -> void:
	_setup_input()
	_build_reference_world()
	craft = Node3D.new()
	add_child(craft)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 57.0
	camera.near = 0.05
	craft.add_child(camera)
	var cockpit = Cockpit.instantiate()
	cockpit.position = Vector3(0, -1.55, -4.75)
	craft.add_child(cockpit)
	_build_ui()

func _physics_process(delta: float) -> void:
	var axes := _read_controls()
	flight.step(axes, delta)
	throttle_pending = false
	craft.position = flight.position
	craft.quaternion = flight.orientation
	if checkpoint < course_positions.size():
		elapsed += delta
		if flight.position.distance_to(course_positions[checkpoint]) < 8.0:
			course_nodes[checkpoint].visible = false
			checkpoint += 1
	var objective := "Course complete! Reset to fly again." if checkpoint == course_positions.size() else "Fly through gate %d/%d · %dm away" % [checkpoint + 1, course_positions.size(), roundi(flight.position.distance_to(course_positions[checkpoint]))]
	var instructions := "Left stick: fly · Right: yaw / throttle · PRECISION: strafe / lift" if _touch_enabled() else "W/S pitch · A/D roll · Q/E yaw\nShift/Ctrl throttle · Arrows strafe/lift · R reset"
	readout.text = "FLIGHT TEST · SKY PORT IN PROGRESS\n%s   Time %.1fs\nSpeed %d   Throttle %d%%   Altitude %d\n%s" % [objective, elapsed, roundi(flight.velocity.length()), roundi(flight.throttle * 100.0), roundi(flight.position.y), instructions]

func _read_controls() -> Dictionary:
	var key = func(action: String) -> float: return Input.get_action_strength(action)
	var input := {
		"pitch": key.call("flight_s") - key.call("flight_w"),
		"roll": key.call("flight_d") - key.call("flight_a"),
		"yaw": key.call("flight_e") - key.call("flight_q"),
		"throttle": key.call("flight_shift") - key.call("flight_ctrl"),
		"strafe": key.call("flight_right") - key.call("flight_left"),
		"lift": key.call("flight_up") - key.call("flight_down")
	}
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		var id: int = pads[0]
		input.pitch += _deadzone(Input.get_joy_axis(id, JOY_AXIS_LEFT_Y))
		input.roll += _deadzone(Input.get_joy_axis(id, JOY_AXIS_LEFT_X))
		input.yaw += _deadzone(Input.get_joy_axis(id, JOY_AXIS_RIGHT_X))
		input.lift -= _deadzone(Input.get_joy_axis(id, JOY_AXIS_RIGHT_Y))
		input.throttle += maxf(0.0, Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT)) - maxf(0.0, Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT))
		input.strafe += (1.0 if Input.is_joy_button_pressed(id, JOY_BUTTON_RIGHT_SHOULDER) else 0.0) - (1.0 if Input.is_joy_button_pressed(id, JOY_BUTTON_LEFT_SHOULDER) else 0.0)
	for axis in touch_values:
		input[axis] += touch_values[axis]
	if precision_mode:
		input.strafe += stick_vector.x
		input.lift -= stick_vector.y
	else:
		input.roll += stick_vector.x
		input.pitch += stick_vector.y
	if throttle_pointer >= 0 or throttle_pending:
		input["throttle_target"] = throttle_target
	if is_instance_valid(throttle_control):
		throttle_control.throttle = flight.throttle
		throttle_control.queue_redraw()
	return input

func _setup_input() -> void:
	var bindings := {"s": KEY_S, "w": KEY_W, "d": KEY_D, "a": KEY_A, "e": KEY_E, "q": KEY_Q, "shift": KEY_SHIFT, "ctrl": KEY_CTRL, "right": KEY_RIGHT, "left": KEY_LEFT, "up": KEY_UP, "down": KEY_DOWN}
	for name in bindings:
		var action: String = "flight_" + name
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = bindings[name]
			InputMap.action_add_event(action, event)

func _deadzone(value: float) -> float:
	return 0.0 if absf(value) < 0.15 else value

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_reset_flight()

func _reset_flight() -> void:
	flight = Flight.new()
	checkpoint = 0
	elapsed = 0.0
	for gate in course_nodes:
		gate.visible = true
	touch_values.clear()
	touch_held.clear()
	touch_pointers.clear()
	touch_captured.clear()
	_reset_mobile_pointers()

func _reset_mobile_pointers() -> void:
	stick_pointer = -1
	throttle_pointer = -1
	throttle_pending = false
	stick_vector = Vector2.ZERO
	if is_instance_valid(stick_control):
		stick_control.value = stick_vector
		stick_control.queue_redraw()

func _set_stick(position: Vector2) -> void:
	var rect := stick_control.get_global_rect()
	var radius := minf(rect.size.x, rect.size.y) * 0.44
	var raw := ((position - rect.get_center()) / radius).limit_length(1.0)
	stick_vector = Vector2.ZERO if raw.length() < 0.12 else raw
	stick_control.value = stick_vector
	stick_control.queue_redraw()

func _set_throttle(position: Vector2) -> void:
	var rect := throttle_control.get_global_rect()
	throttle_pending = true
	throttle_target = clampf(1.0 - (position.y - rect.position.y - 12.0) / maxf(1.0, rect.size.y - 24.0), 0.0, 1.0)
	throttle_control.throttle = throttle_target
	throttle_control.queue_redraw()

func _toggle_precision() -> void:
	precision_mode = not precision_mode
	precision_button.text = "PRECISION: ON" if precision_mode else "PRECISION: OFF"

# Keep the two directions independently so releasing one does not cancel the
# other if both signals have been received. Screen touch IDs are tracked
# independently below; physical-device multitouch still requires validation.
func _set_touch_direction(axis: String, direction: float, pressed: bool) -> void:
	var key := axis + ("+" if direction > 0.0 else "-")
	if pressed:
		touch_held[key] = true
	else:
		touch_held.erase(key)
	_refresh_touch_axis(axis)

func _refresh_touch_axis(axis: String) -> void:
	var positive := touch_held.has(axis + "+")
	var negative := touch_held.has(axis + "-")
	for spec in touch_pointers.values():
		if spec.axis == axis:
			positive = positive or spec.value > 0.0
			negative = negative or spec.value < 0.0
	touch_values[axis] = (1.0 if positive else 0.0) - (1.0 if negative else 0.0)

func _input(event: InputEvent) -> void:
	if not _touch_enabled():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if is_instance_valid(stick_control) and stick_pointer < 0 and stick_control.get_global_rect().has_point(event.position):
				stick_pointer = event.index
				_set_stick(event.position)
				get_viewport().set_input_as_handled()
			elif is_instance_valid(throttle_control) and throttle_pointer < 0 and throttle_control.get_global_rect().has_point(event.position):
				throttle_pointer = event.index
				_set_throttle(event.position)
				get_viewport().set_input_as_handled()
			else:
				_update_touch_pointer(event.index, event.position)
		else:
			if event.index == stick_pointer:
				stick_pointer = -1
				stick_vector = Vector2.ZERO
				stick_control.value = stick_vector
				stick_control.queue_redraw()
				get_viewport().set_input_as_handled()
			elif event.index == throttle_pointer:
				throttle_pointer = -1
				get_viewport().set_input_as_handled()
			elif touch_captured.has(event.index):
				var prior: Dictionary = touch_pointers.get(event.index, {})
				touch_captured.erase(event.index)
				touch_pointers.erase(event.index)
				if not prior.is_empty():
					_refresh_touch_axis(prior.axis)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == stick_pointer:
			_set_stick(event.position)
			get_viewport().set_input_as_handled()
		elif event.index == throttle_pointer:
			_set_throttle(event.position)
			get_viewport().set_input_as_handled()
		elif touch_captured.has(event.index):
			_update_touch_pointer(event.index, event.position)
			get_viewport().set_input_as_handled()

func _update_touch_pointer(index: int, position: Vector2) -> void:
	var prior: Dictionary = touch_pointers.get(index, {})
	var next: Dictionary = {}
	for region in touch_regions:
		if is_instance_valid(region.button) and region.button.is_visible_in_tree() and region.button.get_global_rect().has_point(position):
			next = region
			break
	if next.is_empty():
		touch_pointers.erase(index)
	else:
		touch_pointers[index] = next
		touch_captured[index] = true
		get_viewport().set_input_as_handled()
	if not prior.is_empty():
		_refresh_touch_axis(prior.axis)
	if not next.is_empty():
		_refresh_touch_axis(next.axis)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		touch_held.clear()
		touch_values.clear()
		touch_pointers.clear()
		touch_captured.clear()
		_reset_mobile_pointers()

func _build_reference_world() -> void:
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -1
	add_child(sky_layer)
	var sky_rect := ColorRect.new()
	sky_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://shaders/legacy_sky.gdshader")
	sky_rect.material = sky_material
	sky_layer.add_child(sky_rect)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.85)
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -25, 0)
	sun.light_color = Color(1.0, 0.76, 0.57)
	sun.light_energy = 1.2
	add_child(sun)
	_build_clouds()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.58, 0.63)
	for i in range(-10, 11):
		_add_grid_line(Vector3(i * 20, -20, -100), Vector3(0.12, 0.12, 400), mat)
		_add_grid_line(Vector3(0, -20, i * 20 - 100), Vector3(400, 0.12, 0.12), mat)
	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(1.0, 0.68, 0.3)
	for point in course_positions:
		var gate := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 7.7
		ring.outer_radius = 8.0
		ring.material = marker_mat
		gate.mesh = ring
		gate.position = point
		gate.rotation.x = PI / 2.0
		add_child(gate)
		course_nodes.append(gate)

func _build_clouds() -> void:
	# Original cloud meshes from the HTML build, placed in world space for free flight.
	# The sky and lighting here remain temporary until visual comparison is possible.
	var random := RandomNumberGenerator.new()
	random.seed = 77
	for i in 36:
		var cloud = CLOUD_MODELS[i % CLOUD_MODELS.size()].instantiate()
		var side := -1.0 if i % 2 == 0 else 1.0
		cloud.position = Vector3(side * random.randf_range(32.0, 170.0), random.randf_range(-38.0, -17.0) if i % 3 != 0 else random.randf_range(18.0, 42.0), random.randf_range(-300.0, 80.0))
		var size := random.randf_range(3.2, 8.4)
		cloud.scale = Vector3(size * 1.4, size * 0.65, size * 1.15)
		cloud.rotation.y = random.randf_range(0.0, TAU)
		cloud.add_to_group("reference_cloud")
		add_child(cloud)

func _add_grid_line(pos: Vector3, size: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	instance.add_to_group("reference_grid")
	add_child(instance)

func _touch_enabled() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.get_environment("KYRVEN_FORCE_TOUCH") == "1"

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	readout = Label.new()
	readout.position = Vector2(16, 12)
	readout.add_theme_font_size_override("font_size", 18)
	layer.add_child(readout)
	var world_button := Button.new()
	world_button.text = "WORLD PROTOTYPE"
	world_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	world_button.offset_left = -230
	world_button.offset_right = -20
	world_button.offset_top = 12
	world_button.offset_bottom = 60
	world_button.custom_minimum_size = Vector2(210, 48)
	world_button.pressed.connect(func(): get_tree().change_scene_to_file("res://world_test_menu.tscn"))
	# Sandbox inherits this scene and supplies its own navigation.
	if get_script().resource_path == "res://scripts/flight_scene.gd":
		layer.add_child(world_button)
	else:
		world_button.free()
	# Touch controls remain at the edges, leaving the cockpit center clear.
	if _touch_enabled():
		stick_control = MobileVisual.new()
		stick_control.kind = "stick"
		stick_control.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		stick_control.offset_left = 30
		stick_control.offset_top = -250
		stick_control.offset_right = 240
		stick_control.offset_bottom = -40
		stick_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(stick_control)
		throttle_control = MobileVisual.new()
		throttle_control.kind = "throttle"
		throttle_control.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		throttle_control.offset_left = -105
		throttle_control.offset_top = -330
		throttle_control.offset_right = -35
		throttle_control.offset_bottom = -115
		throttle_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(throttle_control)
		for spec in [["YAW ◀", -1.0, -290], ["YAW ▶", 1.0, -195]]:
			var button := Button.new()
			button.text = spec[0]
			button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			button.offset_left = spec[2]
			button.offset_top = -95
			button.offset_right = spec[2] + 85
			button.offset_bottom = -30
			layer.add_child(button)
			var value: float = spec[1]
			touch_regions.append({"button": button, "axis": "yaw", "value": value})
			if DisplayServer.is_touchscreen_available():
				button.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.button_down.connect(func(): _set_touch_direction("yaw", value, true))
			button.button_up.connect(func(): _set_touch_direction("yaw", value, false))
		precision_button = Button.new()
		precision_button.text = "PRECISION: OFF"
		precision_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		precision_button.offset_left = 38
		precision_button.offset_top = -315
		precision_button.offset_right = 228
		precision_button.offset_bottom = -263
		precision_button.pressed.connect(_toggle_precision)
		layer.add_child(precision_button)
		var reset_button := Button.new()
		reset_button.text = "RESET"
		reset_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		reset_button.offset_left = -340
		reset_button.offset_top = 12
		reset_button.offset_right = -240
		reset_button.offset_bottom = 60
		reset_button.pressed.connect(_reset_flight)
		if get_script().resource_path == "res://scripts/flight_scene.gd":
			layer.add_child(reset_button)
		else:
			reset_button.free()
