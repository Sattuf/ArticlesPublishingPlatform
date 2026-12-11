class_name WindHazard
extends Node3D
## هبّات الرياح في الجبال الثلجية.
## كل 6–10 ثوانٍ: تحذير لمدة 1.5 ثانية (سهم على الشاشة)، ثم هبّة 2.5–4 ثوانٍ تدفعك جانباً.
## الرياح أقوى فوق القمم (×1.3) وأضعف بين الأشجار (×0.6). الثلج يتساقط طوال الوقت.

enum Phase { CALM, WARN, GUST }

const WARN_TIME := 1.5

var strength := 6.0
var phase := Phase.CALM
var t := 0.0
var next := 4.0
var gust_len := 3.0
var dir := Vector3.RIGHT   ## اتجاه الهبّة في العالم
var amount := 0.0          ## 0..1 قوة الهبّة الآن
var _snow: CPUParticles3D
var _streaks: CPUParticles3D


func _init(L: LevelDef) -> void:
	strength = L.wind
	next = randf_range(4.0, 6.0)  # أول هبّة أبكر قليلاً ليعرف اللاعب الخطر


func _ready() -> void:
	_snow = CPUParticles3D.new()
	_snow.amount = int(160 * Game.quality().particles)
	_snow.lifetime = 4.0
	_snow.preprocess = 4.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(30, 14, 30)
	_snow.direction = Vector3(0, -1, 0)
	_snow.spread = 15.0
	_snow.initial_velocity_min = 1.5
	_snow.initial_velocity_max = 3.0
	_snow.gravity = Vector3(0, -0.6, 0)
	_snow.scale_amount_min = 0.12
	_snow.scale_amount_max = 0.25
	_snow.mesh = _flake()
	_snow.material_override = Mats.particle()
	_snow.color = Color(1, 1, 1, 0.9)
	add_child(_snow)
	_streaks = CPUParticles3D.new()
	_streaks.amount = int(50 * Game.quality().particles) + 10
	_streaks.lifetime = 0.7
	_streaks.emitting = false
	_streaks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_streaks.emission_box_extents = Vector3(14, 6, 14)
	_streaks.spread = 4.0
	_streaks.initial_velocity_min = 30.0
	_streaks.initial_velocity_max = 40.0
	_streaks.gravity = Vector3.ZERO
	_streaks.particle_flag_align_y = true
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 2.6)
	_streaks.mesh = q
	_streaks.material_override = Mats.particle()
	_streaks.color = Color(1, 1, 1, 0.45)
	add_child(_streaks)


func _flake() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	return q


func update(runner: GameWorld, dt: float) -> void:
	t += dt
	var f := runner.fwd()
	match phase:
		Phase.CALM:
			if t >= next:
				phase = Phase.WARN
				t = 0.0
				# من اليمين أو اليسار بالنسبة لاتجاه الطيران الآن
				var side := Vector3(-f.z, 0, f.x) * (1.0 if randf() < 0.5 else -1.0)
				dir = (side + f * randf_range(-0.3, 0.3)).normalized()
				gust_len = randf_range(2.5, 4.0)
				Sfx.play("wind")
		Phase.WARN:
			if t >= WARN_TIME:
				phase = Phase.GUST
				t = 0.0
				_streaks.direction = dir
				_streaks.emitting = true
				Game.vibrate(40, 0.3)
		Phase.GUST:
			if t >= gust_len:
				phase = Phase.CALM
				t = 0.0
				next = randf_range(6.0, 10.0)
				_streaks.emitting = false
	var target := 0.0
	if phase == Phase.GUST:
		target = sin(clampf(t / gust_len, 0.0, 1.0) * PI) * 0.6 + 0.4
	amount += (target - amount) * minf(1.0, dt * 4.0)
	var mult := 1.3 if runner.pos.y > 27.0 else 0.6
	runner.wind = dir * strength * amount * mult
	var center := runner.pos + f * 12.0
	_snow.global_position = center + Vector3(0, 2, 0)
	_snow.gravity = Vector3(0, -0.6, 0) + dir * 14.0 * amount
	_streaks.global_position = center - dir * 10.0


## معلومات للواجهة: سهم الرياح.
func hud_info(runner: GameWorld) -> Dictionary:
	if phase == Phase.CALM and amount < 0.05:
		return {}
	var f := runner.fwd()
	var ang := atan2(dir.x * -f.z + dir.z * f.x, dir.x * f.x + dir.z * f.z)
	return {"kind": "wind", "angle": ang, "warning": phase == Phase.WARN, "level": amount}
