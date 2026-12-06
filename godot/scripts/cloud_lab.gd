extends Node3D
## Isolated visual prototype, intentionally not yet wired into live flight.
const CloudShader = preload("res://shaders/cloud_lab_volume.gdshader")
const CloudNoise = preload("res://assets/cloud_lab/noise.png")
const CloudBank = preload("res://assets/cloud_lab/bank.png")
var camera: Camera3D
var hud: CanvasLayer
var frame_label: Label
var volume_material: ShaderMaterial
var fly_elapsed := -1.0
const FLY_DURATION := 18.0
const FLY_START := Vector3(0, 1200, 1800)
const FLY_END := Vector3(0, 1200, -4200)
var target := Vector3(0, 1200, -1700)

func _ready() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.32, 0.64)
	sky_material.sky_horizon_color = Color(0.65, 0.77, 0.9)
	sky_material.ground_bottom_color = Color(0.18, 0.28, 0.39)
	sky_material.ground_horizon_color = Color(0.63, 0.73, 0.82)
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	world.environment = environment
	add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, -30, 0)
	add_child(light)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 60.0
	camera.far = 30000.0
	add_child(camera)
	var distant := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(12500, 6250)
	distant.mesh = quad
	distant.position = Vector3(0, 2000, -13000)
	var bank_material := StandardMaterial3D.new()
	bank_material.albedo_texture = CloudBank
	bank_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bank_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bank_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	distant.material_override = bank_material
	add_child(distant)
	var cloud := MeshInstance3D.new()
	cloud.mesh = BoxMesh.new()
	cloud.position = target
	cloud.scale = Vector3(3000, 1600, 2200)
	volume_material = ShaderMaterial.new()
	volume_material.shader = CloudShader
	volume_material.set_shader_parameter("cloud_noise", CloudNoise)
	volume_material.set_shader_parameter("sunlight_direction", light.basis.z.normalized())
	volume_material.set_shader_parameter("quality_level", 1)
	cloud.material_override = volume_material
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)
	_build_controls()
	set_view("below")

func _build_controls() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var bar := HBoxContainer.new()
	bar.position = Vector2(16, 16)
	hud.add_child(bar)
	for view in ["below", "above", "inside"]:
		var button := Button.new()
		button.text = view.to_upper()
		button.custom_minimum_size = Vector2(125, 52)
		button.pressed.connect(set_view.bind(view))
		bar.add_child(button)
	var fly := Button.new()
	fly.text = "FLY THROUGH"
	fly.custom_minimum_size = Vector2(160, 52)
	fly.pressed.connect(start_flythrough)
	bar.add_child(fly)
	var back := Button.new()
	back.text = "RETURN"
	back.custom_minimum_size = Vector2(125, 52)
	back.pressed.connect(func():
		var path: String = get_tree().get_meta("cloud_lab_return", "res://flight_test.tscn")
		get_tree().change_scene_to_file(path)
	)
	bar.add_child(back)
	var quality := OptionButton.new()
	quality.custom_minimum_size = Vector2(175, 52)
	quality.add_item("PERFORMANCE", 0)
	quality.add_item("BALANCED", 1)
	quality.add_item("HIGH", 2)
	quality.select(1)
	quality.item_selected.connect(set_quality)
	bar.add_child(quality)
	frame_label = Label.new()
	frame_label.position = Vector2(18, 78)
	hud.add_child(frame_label)

func _process(delta: float) -> void:
	frame_label.text = "CLOUD LAB · experimental, not game clouds · %d FPS" % Engine.get_frames_per_second()
	if fly_elapsed >= 0.0:
		fly_elapsed = minf(fly_elapsed + delta, FLY_DURATION)
		camera.position = FLY_START.lerp(FLY_END, fly_elapsed / FLY_DURATION)
		if fly_elapsed >= FLY_DURATION:
			fly_elapsed = -1.0

func set_quality(index: int) -> void:
	volume_material.set_shader_parameter("quality_level", clampi(index, 0, 2))

func start_flythrough() -> void:
	fly_elapsed = 0.0
	camera.position = FLY_START
	camera.look_at(FLY_START + Vector3.FORWARD, Vector3.UP)

func set_view(view: String) -> void:
	fly_elapsed = -1.0
	match view:
		"above":
			camera.position = Vector3(0, 3500, 1900)
			camera.look_at(target, Vector3.UP)
		"inside":
			camera.position = target
			camera.look_at(target + Vector3.FORWARD, Vector3.UP)
		_:
			camera.position = Vector3(0, 100, 2200)
			camera.look_at(target, Vector3.UP)
