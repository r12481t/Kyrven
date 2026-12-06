extends Node3D
## Isolated visual prototype, intentionally not yet wired into live flight.
const CloudShader = preload("res://shaders/cloud_lab_volume.gdshader")
const CloudNoise = preload("res://assets/cloud_lab/noise.png")
const CloudBank = preload("res://assets/cloud_lab/bank.png")
var camera: Camera3D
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
	var material := ShaderMaterial.new()
	material.shader = CloudShader
	material.set_shader_parameter("cloud_noise", CloudNoise)
	material.set_shader_parameter("sunlight_direction", Vector3(0.4, 0.75, 0.5).normalized())
	cloud.material_override = material
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)
	set_view("below")

func set_view(view: String) -> void:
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
