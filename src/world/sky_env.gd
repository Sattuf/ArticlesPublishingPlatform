class_name SkyEnv
extends Node3D
## السماء والإضاءة والضباب والأرض.
## كل مرحلة لها لون سماء (من النموذج)، ومن المرحلة 6 يبدأ الليل: شمس أخفض، ثم قمر ونجوم.

var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var ground: MeshInstance3D
var ground_mat: ShaderMaterial


func _ready() -> void:
	sky_mat = Mats.shader_mat("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	# ضباب بالمسافة مثل النموذج: يبدأ بعد 45 م ويكتمل عند 270 م.
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 1.0
	env.fog_depth_begin = 45.0
	env.fog_depth_curve = 1.0
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_blur = 1.5
	sun.shadow_bias = 0.06
	add_child(sun)

	ground_mat = Mats.shader_mat("res://shaders/ground.gdshader")
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	ground = MeshInstance3D.new()
	ground.mesh = pm
	ground.material_override = ground_mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func set_quality(q: Dictionary) -> void:
	sun.shadow_enabled = q.shadows
	env.glow_enabled = q.glow


func follow(p: Vector3) -> void:
	ground.position = Vector3(p.x, 0, p.z)


func set_village(p: Vector3) -> void:
	ground_mat.set_shader_parameter("village", Vector2(p.x, p.z))


func apply(world: WorldDef, L: LevelDef) -> void:
	var n := L.night
	var horizon := L.sky
	var day_top := horizon.lerp(Color("#3f7fc9"), 0.45)
	var top := day_top.lerp(Color("#060a1c"), clampf(n * 0.9, 0.0, 0.9))
	sky_mat.set_shader_parameter("horizon_color", horizon)
	sky_mat.set_shader_parameter("top_color", top)
	sky_mat.set_shader_parameter("bottom_color", world.ground_day.lerp(world.ground_night, n).darkened(0.2))
	sky_mat.set_shader_parameter("night", n)

	# الشمس تنخفض مع تقدّم المراحل، وفي الليل يصير الضوء قمراً أزرق خافتاً.
	var t := clampf(L.index / 6.0, 0.0, 1.0)
	var elev := deg_to_rad(lerpf(55.0, 14.0, t))
	var color := Color("#fff1c8").lerp(Color("#ffb070"), t)
	var energy := lerpf(1.05, 0.85, t)
	var disc := Color("#fff1c8").lerp(Color("#ff9a50"), t)
	var disc_size := 900.0
	if n > 0.0:
		elev = deg_to_rad(lerpf(30.0, 50.0, n))
		color = color.lerp(Color("#9fb6ff"), clampf(n * 1.6, 0.0, 1.0))
		energy = lerpf(0.75, 0.32, n)
		disc = disc.lerp(Color("#eef2ff"), clampf(n * 1.6, 0.0, 1.0))
		disc_size = lerpf(900.0, 2500.0, n)
	var az := deg_to_rad(-35.0)
	var to_light := Vector3(sin(az) * cos(elev), sin(elev), -cos(az) * cos(elev))
	sun.basis = Basis.looking_at(-to_light, Vector3.UP)
	sun.light_color = color
	sun.light_energy = energy
	sky_mat.set_shader_parameter("disc_color", disc)
	sky_mat.set_shader_parameter("disc_size", disc_size)

	env.ambient_light_energy = lerpf(1.0, 0.55, n)
	env.ambient_light_sky_contribution = 1.0
	env.fog_light_color = horizon
	env.fog_depth_end = 270.0 - 70.0 * n

	ground_mat.set_shader_parameter("col_a", world.ground_day.lerp(world.ground_night, minf(1.0, n * 1.3)))
	ground_mat.set_shader_parameter("col_b", world.ground_day_b.lerp(world.ground_night_b, minf(1.0, n * 1.3)))
	ground_mat.set_shader_parameter("clearing_col", world.clearing.lerp(world.clearing.darkened(0.55), n))
