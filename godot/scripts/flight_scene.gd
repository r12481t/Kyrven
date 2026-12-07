extends Node3D

const Flight = preload("res://scripts/flight_model.gd")
const MobileVisual = preload("res://scripts/mobile_control_visual.gd")
const Cockpit = preload("res://assets/lark-cockpit.glb")
const CLOUD_MODELS = [preload("res://assets/cloud-101.glb"), preload("res://assets/cloud-202.glb"), preload("res://assets/cloud-303.glb"), preload("res://assets/cloud-404.glb"), preload("res://assets/cloud-505.glb"), preload("res://assets/cloud-606.glb")]
var flight = Flight.new()
var touch_values := {}
var stick_control: Control
var right_stick_control: Control
var touch_zone: Control
var throttle_control: Control
var stick_pointer := -1
var right_stick_pointer := -1
var throttle_pointer := -1
var stick_vector := Vector2.ZERO
var right_stick_vector := Vector2.ZERO
var stick_origin := Vector2.ZERO
var throttle_target := 0.0
var throttle_pending := false
var craft: Node3D
var readout: Label
var course_nodes: Array[MeshInstance3D] = []
var course_positions: Array[Vector3] = [Vector3(0, 0, -60), Vector3(12, 5, -125), Vector3(-10, 10, -190), Vector3(0, 0, -255)]
var checkpoint := 0
var elapsed := 0.0
var debug_panel: PanelContainer
var debug_entry: LineEdit
var debug_result: Label
var hover_button: Button

func _ready() -> void:
	_setup_input()
	_build_reference_world()
	craft = Node3D.new()
	add_child(craft)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 57.0
	camera.near = 0.05
	camera.far = 25000.0
	craft.add_child(camera)
	var cockpit = Cockpit.instantiate()
	cockpit.position = Vector3(0, -1.55, -4.75)
	craft.add_child(cockpit)
	_build_ui()

func _physics_process(delta: float) -> void:
	var axes := _modify_flight_controls(_read_controls(), delta)
	flight.world_up = _gravity_up()
	flight.altitude = _flight_altitude()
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
	var instructions := "Left: pitch / yaw · Right: roll / lift · Slider: throttle" if _touch_enabled() else "W/S pitch · A/D roll · Q/E yaw\nShift/Ctrl throttle · Arrows strafe/lift · R reset"
	readout.text = "FLIGHT TEST · SKY PORT IN PROGRESS\n%s   Time %.1fs\nSpeed %d   Throttle %d%%\n%s" % [objective, elapsed, roundi(flight.velocity.length()), roundi(flight.throttle * 100.0), instructions]

func _modify_flight_controls(controls: Dictionary, _delta: float) -> Dictionary:
	return controls

func _gravity_up() -> Vector3:
	return Vector3.UP

func _flight_altitude() -> float:
	return flight.position.y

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
	input.yaw += stick_vector.x
	input.pitch += stick_vector.y
	input.roll += right_stick_vector.x
	input.lift -= right_stick_vector.y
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
	if is_instance_valid(hover_button):
		hover_button.set_pressed_no_signal(false)
		hover_button.text = "HOVER: OFF"
	checkpoint = 0
	elapsed = 0.0
	for gate in course_nodes:
		gate.visible = true
	touch_values.clear()
	_reset_mobile_pointers()

func _reset_mobile_pointers() -> void:
	stick_pointer = -1
	right_stick_pointer = -1
	throttle_pointer = -1
	throttle_pending = false
	stick_vector = Vector2.ZERO
	right_stick_vector = Vector2.ZERO
	if is_instance_valid(stick_control):
		stick_control.value = Vector2.ZERO
		stick_control.visible = false
	if is_instance_valid(right_stick_control):
		right_stick_control.value = Vector2.ZERO
		right_stick_control.queue_redraw()

func _set_stick(position: Vector2) -> void:
	var radius := minf(stick_control.size.x, stick_control.size.y) * 0.44
	var raw := ((position - stick_origin) / radius).limit_length(1.0)
	stick_vector = Vector2.ZERO if raw.length() < 0.12 else raw
	stick_control.value = stick_vector
	stick_control.queue_redraw()

func _set_right_stick(position: Vector2) -> void:
	var rect := right_stick_control.get_global_rect()
	var radius := minf(rect.size.x, rect.size.y) * 0.44
	var raw := ((position - rect.get_center()) / radius).limit_length(1.0)
	right_stick_vector = Vector2.ZERO if raw.length() < 0.12 else raw
	right_stick_control.value = right_stick_vector
	right_stick_control.queue_redraw()

func _set_throttle(position: Vector2) -> void:
	var rect := throttle_control.get_global_rect()
	throttle_pending = true
	throttle_target = clampf(1.0 - (position.y - rect.position.y - 12.0) / maxf(1.0, rect.size.y - 24.0), 0.0, 1.0)
	throttle_control.throttle = throttle_target
	throttle_control.queue_redraw()

func _input(event: InputEvent) -> void:
	if is_instance_valid(debug_panel) and debug_panel.visible:
		return
	if not _touch_enabled():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if is_instance_valid(throttle_control) and throttle_pointer < 0 and throttle_control.get_global_rect().has_point(event.position):
				throttle_pointer = event.index
				_set_throttle(event.position)
				get_viewport().set_input_as_handled()
			elif is_instance_valid(right_stick_control) and right_stick_pointer < 0 and right_stick_control.get_global_rect().has_point(event.position):
				right_stick_pointer = event.index
				_set_right_stick(event.position)
				get_viewport().set_input_as_handled()
			elif is_instance_valid(touch_zone) and stick_pointer < 0 and touch_zone.get_global_rect().has_point(event.position):
				stick_pointer = event.index
				stick_origin = event.position
				stick_control.position = event.position - stick_control.size * 0.5
				stick_control.visible = true
				_set_stick(event.position)
				get_viewport().set_input_as_handled()
		else:
			if event.index == stick_pointer:
				stick_pointer = -1
				stick_vector = Vector2.ZERO
				stick_control.visible = false
				get_viewport().set_input_as_handled()
			elif event.index == right_stick_pointer:
				right_stick_pointer = -1
				right_stick_vector = Vector2.ZERO
				right_stick_control.value = Vector2.ZERO
				right_stick_control.queue_redraw()
				get_viewport().set_input_as_handled()
			elif event.index == throttle_pointer:
				throttle_pointer = -1
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == stick_pointer:
			_set_stick(event.position)
			get_viewport().set_input_as_handled()
		elif event.index == right_stick_pointer:
			_set_right_stick(event.position)
			get_viewport().set_input_as_handled()
		elif event.index == throttle_pointer:
			_set_throttle(event.position)
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		touch_values.clear()
		_reset_mobile_pointers()

func _build_reference_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://shaders/legacy_sky.gdshader")
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.85)
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -25, 0)
	# Direction toward the light, opposite to the light rays (-basis.z).
	sky_material.set_shader_parameter("sun_direction", sun.basis.z.normalized())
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
	# The analytic sky is independent of the streamed cloud geometry.
	var random := RandomNumberGenerator.new()
	random.seed = 77
	for i in 72:
		var cloud = CLOUD_MODELS[i % CLOUD_MODELS.size()].instantiate()
		var side := -1.0 if i % 2 == 0 else 1.0
		cloud.position = Vector3(side * random.randf_range(180.0, 3500.0), [900.0, 2200.0, 4200.0][i % 3] + random.randf_range(-180.0, 180.0), random.randf_range(-4500.0, 4500.0))
		var size := random.randf_range(60.0, 145.0)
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
	_build_debug_ui(layer)
	hover_button = Button.new()
	hover_button.text = "HOVER: OFF"
	hover_button.toggle_mode = true
	hover_button.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hover_button.anchor_left = 0.5
	hover_button.anchor_right = 0.5
	hover_button.offset_left = -70
	hover_button.offset_right = 70
	hover_button.offset_top = 70
	hover_button.offset_bottom = 118
	hover_button.toggled.connect(func(enabled: bool):
		flight.set_hover_assist(enabled)
		hover_button.text = "HOVER: ON" if enabled else "HOVER: OFF"
	)
	layer.add_child(hover_button)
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
		touch_zone = Control.new()
		touch_zone.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		touch_zone.offset_left = 80
		touch_zone.offset_top = -490
		touch_zone.offset_right = 520
		touch_zone.offset_bottom = -70
		touch_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(touch_zone)
		stick_control = MobileVisual.new()
		stick_control.kind = "stick"
		stick_control.size = Vector2(210, 210)
		stick_control.visible = false
		stick_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(stick_control)
		right_stick_control = MobileVisual.new()
		right_stick_control.kind = "stick"
		right_stick_control.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		right_stick_control.offset_left = -350
		right_stick_control.offset_top = -270
		right_stick_control.offset_right = -140
		right_stick_control.offset_bottom = -60
		right_stick_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(right_stick_control)
		throttle_control = MobileVisual.new()
		throttle_control.kind = "throttle"
		throttle_control.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		throttle_control.offset_left = -105
		throttle_control.offset_top = -330
		throttle_control.offset_right = -35
		throttle_control.offset_bottom = -115
		throttle_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(throttle_control)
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

# Debug commands are deliberately limited and never evaluated as code.
func execute_debug_command(command: String) -> String:
	var words := command.strip_edges().to_lower().split(" ", false)
	if words.is_empty():
		return "Enter a command. Type help for the list."
	match words[0]:
		"help":
			return "speed 50–600 | acceleration 2–100 | throttle 0–100 | clouds stats/hide/show | cloudlab | stop | reset | help"
		"speed":
			if words.size() != 2 or not words[1].is_valid_float():
				return "Usage: speed <50–600 m/s>"
			var speed := float(words[1])
			if not is_finite(speed) or speed < 50.0 or speed > 600.0:
				return "Speed must be between 50 and 600 m/s."
			flight.max_speed = speed
			return "Full-throttle speed set to %.0f m/s for this session." % speed
		"acceleration":
			if words.size() != 2 or not words[1].is_valid_float():
				return "Usage: acceleration <2–100 m/s²>"
			var value := float(words[1])
			if not is_finite(value) or value < 2.0 or value > 100.0:
				return "Acceleration must be between 2 and 100 m/s²."
			flight.forward_acceleration = value
			return "Forward thrust acceleration set to %.1f m/s² for this session." % value
		"cloudlab":
			if words.size() != 1:
				return "Usage: cloudlab"
			get_tree().set_meta("cloud_lab_return", scene_file_path if not scene_file_path.is_empty() else "res://flight_test.tscn")
			get_tree().call_deferred("change_scene_to_file", "res://cloud_lab.tscn")
			return "Opening isolated cloud lab; returning restarts this flight."
		"clouds":
			if words.size() != 2 or words[1] not in ["stats", "hide", "show"]:
				return "Usage: clouds <stats|hide|show>"
			var field := get_node_or_null("CloudField")
			if field == null:
				return "Cloud diagnostics are available in the mapped world."
			if words[1] == "hide":
				field.visible = false
				return "Cloud drawing hidden; planning remains active. Use clouds show to restore."
			if words[1] == "show":
				field.visible = true
				return "Cloud drawing restored."
			return "FPS %d | Clouds %d | scan %d | rebuild %d | last/peak CPU %.2f/%.2f ms (not GPU time)" % [Engine.get_frames_per_second(), field.instances[0].size(), field.candidate_scans, field.rebuild_count, field.last_update_usec / 1000.0, field.max_update_usec / 1000.0]
		"throttle":
			if words.size() != 2 or not words[1].is_valid_float():
				return "Usage: throttle <0–100 percent>"
			var percent := float(words[1])
			if not is_finite(percent) or percent < 0.0 or percent > 100.0:
				return "Throttle must be between 0 and 100."
			flight.throttle = percent / 100.0
			return "Throttle set to %.0f%%." % percent
		"stop":
			if words.size() != 1:
				return "Usage: stop"
			flight.throttle = 0.0
			flight.velocity = Vector3.ZERO
			return "Debug stop: throttle and velocity set to zero."
		"reset":
			if words.size() != 1:
				return "Usage: reset"
			_reset_flight()
			return "Flight reset; speed and acceleration restored to defaults."
	return "Unknown command. Type help for the list."

func _submit_debug_command(text: String) -> void:
	debug_result.text = execute_debug_command(text)
	debug_entry.clear()

func _build_debug_ui(layer: CanvasLayer) -> void:
	var toggle := Button.new()
	toggle.text = "DEBUG"
	toggle.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toggle.anchor_left = 0.5
	toggle.anchor_right = 0.5
	toggle.offset_left = -55
	toggle.offset_right = 55
	toggle.offset_top = 12
	toggle.offset_bottom = 60
	layer.add_child(toggle)
	debug_panel = PanelContainer.new()
	debug_panel.set_anchors_preset(Control.PRESET_CENTER)
	debug_panel.offset_left = -300
	debug_panel.offset_right = 300
	debug_panel.offset_top = -145
	debug_panel.offset_bottom = 145
	debug_panel.visible = false
	layer.add_child(debug_panel)
	var box := VBoxContainer.new()
	debug_panel.add_child(box)
	var heading := Label.new()
	heading.text = "DEBUG COMMANDS · test session only"
	box.add_child(heading)
	debug_result = Label.new()
	debug_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	debug_result.text = "speed 50–600 | acceleration 2–100 | throttle 0–100 | clouds stats/hide/show | cloudlab | stop | reset | help"
	box.add_child(debug_result)
	debug_entry = LineEdit.new()
	debug_entry.placeholder_text = "Example: speed 300"
	debug_entry.text_submitted.connect(_submit_debug_command)
	box.add_child(debug_entry)
	var run := Button.new()
	run.text = "RUN COMMAND"
	run.pressed.connect(func(): _submit_debug_command(debug_entry.text))
	box.add_child(run)
	var close := Button.new()
	close.text = "CLOSE"
	close.pressed.connect(func(): debug_panel.visible = false)
	box.add_child(close)
	toggle.pressed.connect(func():
		_reset_mobile_pointers()
		debug_panel.visible = not debug_panel.visible
	)
