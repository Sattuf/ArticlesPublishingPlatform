class_name Village
extends Node3D
## القرية: بيوت بأسقف مائلة ونوافذ مضيئة، سياج، فوانيس، ونار في الوسط.
## فوقها عمود ضوء ذهبي يُرى من بعيد. إذا كانت القرية أبعد من مدى الرؤية
## نضع العمود على حافة المدى في اتجاهها، فيبقى اللاعب يراه دائماً.

const BEAM_MAX := 430.0

var beam: Node3D
var _windows_mat: ShaderMaterial
var _fire: MeshInstance3D
var _fire_light: OmniLight3D
var _embers: CPUParticles3D
var _fire_base := 1.5


func _ready() -> void:
	_build()
	visible = false
	beam.visible = false


var _houses: Node3D
var _style := ""


func _build_houses(style: String) -> void:
	if style == _style:
		return
	_style = style
	if _houses:
		_houses.queue_free()
	_houses = Node3D.new()
	add_child(_houses)
	var k := MeshKit.new()
	var win := MeshKit.new()
	var glow_col := Color("#ffd27a", 0.0)
	var walls := [Color("#e9d8b4"), Color("#d9c39a"), Color("#f1e3c6"), Color("#cfb48a")]
	var roofs := [Color("#a8452f"), Color("#8a3b2a"), Color("#6e4a2f"), Color("#b5562e")]
	if style == "snow":
		walls = [Color("#8a6243"), Color("#7a5538"), Color("#946b4a"), Color("#6f4d33")]
		roofs = [Color("#5a3a2a"), Color("#4a3428"), Color("#62402c"), Color("#553a2c")]
	elif style == "adobe":
		walls = [Color("#e8c99c"), Color("#dcb585"), Color("#efd5ad"), Color("#d6a978")]
	var snow_col := Color("#f4f8fc")
	for i in 8:
		var a := i / 8.0 * TAU
		var r := 15.0 + (i % 2) * 6.0
		var base := Transform3D(Basis(Vector3.UP, -a + PI / 2.0), Vector3(cos(a) * r, 0, sin(a) * r))
		var wall: Color = walls[i % 4]
		var roof: Color = roofs[i % 4]
		var w := 6.0 + (i % 3) * 0.8
		var hgt := 4.5 if style != "adobe" else 4.0 + (i % 3) * 1.6
		k.add(MeshKit.box(Vector3(w, hgt, 6)), base * MeshKit.xf(Vector3(0, hgt / 2.0, 0)), wall)
		k.add(MeshKit.box(Vector3(w + 0.3, 0.4, 6.3)), base * MeshKit.xf(Vector3(0, 0.2, 0)), wall.darkened(0.25))
		k.add(MeshKit.box(Vector3(1.3, 2.2, 0.2)), base * MeshKit.xf(Vector3(0, 1.1, -3.05)), Color("#5a3b26"))
		match style:
			"adobe":
				# سطح مسطّح بحافة، وقبّة على بعض البيوت، وأخشاب بارزة
				k.add(MeshKit.box(Vector3(w + 0.2, 0.5, 6.2)), base * MeshKit.xf(Vector3(0, hgt + 0.25, 0)), wall.lightened(0.08))
				if i % 3 == 0:
					k.add(MeshKit.sphere(1.0, 10, 6), base * MeshKit.xf(Vector3(0, hgt + 0.5, 0), Vector3.ZERO, Vector3(2.2, 1.8, 2.2)), Color("#f2e6cf"))
				for bx in [-w * 0.35, -w * 0.12, w * 0.12, w * 0.35]:
					k.add(MeshKit.cyl(0.12, 0.12, 0.9, 5), base * MeshKit.xf(Vector3(bx, hgt - 0.5, -3.2), Vector3(PI / 2.0, 0, 0)), Color("#6b4a2f"))
			"snow":
				k.add(MeshKit.prism(Vector3(w + 1.2, 3.6, 7.0)), base * MeshKit.xf(Vector3(0, hgt + 1.8, 0)), roof)
				k.add(MeshKit.prism(Vector3(w + 1.4, 3.2, 7.2)), base * MeshKit.xf(Vector3(0, hgt + 2.15, 0)), snow_col)
				k.add(MeshKit.box(Vector3(0.9, 2.6, 0.9)), base * MeshKit.xf(Vector3(w * 0.25, hgt + 2.8, 1.2)), Color("#6b5a4a"))
				k.add(MeshKit.box(Vector3(1.1, 0.25, 1.1)), base * MeshKit.xf(Vector3(w * 0.25, hgt + 4.15, 1.2)), snow_col)
				# جذوع أفقية على الجدار (بيت خشبي)
				for ly in [1.0, 2.2, 3.4]:
					k.add(MeshKit.box(Vector3(w + 0.1, 0.18, 6.1)), base * MeshKit.xf(Vector3(0, ly, 0)), wall.darkened(0.18))
			_:
				k.add(MeshKit.prism(Vector3(w + 1.2, 3.2, 7.0)), base * MeshKit.xf(Vector3(0, hgt + 1.6, 0)), roof)
				k.add(MeshKit.box(Vector3(0.9, 2.4, 0.9)), base * MeshKit.xf(Vector3(w * 0.25, hgt + 2.5, 1.2)), Color("#6b5a4a"))
		for wx in [-w * 0.3, w * 0.3]:
			win.add(MeshKit.box(Vector3(1.1, 1.1, 0.15)), base * MeshKit.xf(Vector3(wx, 2.8, -3.02)), glow_col)
			win.add(MeshKit.box(Vector3(1.1, 1.1, 0.15)), base * MeshKit.xf(Vector3(wx, 2.8, 3.02)), glow_col)
		win.add(MeshKit.box(Vector3(0.15, 1.1, 1.1)), base * MeshKit.xf(Vector3(w / 2.0 + 0.02, 2.8, 0)), glow_col)
		win.add(MeshKit.box(Vector3(0.15, 1.1, 1.1)), base * MeshKit.xf(Vector3(-w / 2.0 - 0.02, 2.8, 0)), glow_col)

	# سياج دائري (أو سور طيني في الصحراء) وفوانيس
	for i in 44:
		var a := i / 44.0 * TAU
		if fmod(a + 0.2, TAU / 4.0) < 0.35:
			continue  # فتحات للطرق
		if style == "adobe":
			k.add(MeshKit.box(Vector3(4.7, 1.2, 0.6)), MeshKit.xf(Vector3(cos(a + 0.07) * 32.0, 0.6, sin(a + 0.07) * 32.0), Vector3(0, -a - 0.07 + PI / 2.0, 0)), Color("#d3a873"))
			continue
		k.add(MeshKit.box(Vector3(0.3, 1.4, 0.3)), MeshKit.xf(Vector3(cos(a) * 32.0, 0.7, sin(a) * 32.0)), Color("#7a5236"))
		k.add(MeshKit.box(Vector3(4.6, 0.2, 0.15)), MeshKit.xf(Vector3(cos(a + 0.07) * 32.0, 1.0, sin(a + 0.07) * 32.0), Vector3(0, -a - 0.07 + PI / 2.0, 0)), Color("#8a6040"))
	for i in 6:
		var a := i / 6.0 * TAU + 0.4
		var p := Vector3(cos(a) * 9.0, 0, sin(a) * 9.0)
		k.add(MeshKit.cyl(0.1, 0.12, 3.0, 6), MeshKit.xf(p + Vector3(0, 1.5, 0)), Color("#3b2a20"))
		win.add(MeshKit.box(Vector3(0.5, 0.6, 0.5)), MeshKit.xf(p + Vector3(0, 3.2, 0)), Color("#ffc65a", 0.0))
	if style == "adobe":
		# نخلات حول الساحة
		for i in 5:
			var a := i / 5.0 * TAU + 0.9
			var p := Vector3(cos(a) * 26.0, 0, sin(a) * 26.0)
			k.add(MeshKit.cyl(0.25, 0.4, 7.0, 6), MeshKit.xf(p + Vector3(0, 3.5, 0), Vector3(0.05, 0, 0.08)), Color("#7a5a3a"))
			for j in 6:
				var b := j * TAU / 6.0
				k.add(MeshKit.box(Vector3(0.5, 0.08, 3.4)), MeshKit.xf(p + Vector3(sin(b) * 1.5, 7.0, cos(b) * 1.5), Vector3(0.45, b, 0)), Color("#4f8a3c"))

	# دائرة الحجارة والحطب حول النار
	for i in 10:
		var a := i / 10.0 * TAU
		k.add(MeshKit.sphere(0.45, 5, 3), MeshKit.xf(Vector3(cos(a) * 2.2, 0.2, sin(a) * 2.2), Vector3(0, a, 0), Vector3(1, 0.7, 1)), Color("#8d8a7e"))
	for i in 3:
		k.add(MeshKit.cyl(0.22, 0.22, 2.6, 6), MeshKit.xf(Vector3(0, 0.25, 0), Vector3(PI / 2.0, i * PI / 3.0, 0)), Color("#5a3b26"))

	var body := MeshInstance3D.new()
	body.mesh = k.commit(Mats.vc())
	_houses.add_child(body)
	var wm := MeshInstance3D.new()
	wm.mesh = win.commit(_windows_mat)
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_houses.add_child(wm)


func _build() -> void:
	_windows_mat = Mats.vc_unique()
	_build_houses("wood")


	# النار
	var fk := MeshKit.new()
	fk.add(MeshKit.cyl(0.0, 1.2, 2.6, 7), MeshKit.xf(Vector3(0, 1.4, 0)), Color("#ff9a2e", 0.0))
	fk.add(MeshKit.cyl(0.0, 0.7, 1.8, 6), MeshKit.xf(Vector3(0.2, 1.1, 0.1), Vector3(0, 0.5, 0)), Color("#ffd04a", 0.0))
	_fire = MeshInstance3D.new()
	_fire.mesh = fk.commit(Mats.vc())
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fire)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(12, 12)
	halo.mesh = q
	halo.material_override = Mats.glow(Color("#ff8a20"))
	halo.position.y = 2.0
	add_child(halo)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color("#ff9a40")
	_fire_light.omni_range = 26.0
	_fire_light.position.y = 3.0
	add_child(_fire_light)
	_embers = CPUParticles3D.new()
	_embers.amount = 24
	_embers.lifetime = 1.6
	_embers.direction = Vector3.UP
	_embers.spread = 20.0
	_embers.initial_velocity_min = 2.0
	_embers.initial_velocity_max = 4.0
	_embers.gravity = Vector3(0, 0.5, 0)
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_embers.emission_sphere_radius = 0.8
	var eq := QuadMesh.new()
	eq.size = Vector2(0.35, 0.35)
	eq.material = Mats.particle()
	_embers.mesh = eq
	_embers.color = Color("#ffb040")
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 0.4, 0.1, 0))
	_embers.color_ramp = ramp
	_embers.position.y = 2.0
	add_child(_embers)

	# عمود الضوء (مستقل عن القرية ليمكن تقريبه من اللاعب)
	beam = Node3D.new()
	beam.top_level = true
	add_child(beam)
	var bm := CylinderMesh.new()
	bm.top_radius = 1.8
	bm.bottom_radius = 1.8
	bm.height = 220.0
	bm.radial_segments = 16
	bm.cap_top = false
	bm.cap_bottom = false
	var col := MeshInstance3D.new()
	col.mesh = bm
	col.material_override = Mats.shader_mat("res://shaders/beam.gdshader")
	col.position.y = 110.0
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.add_child(col)
	var top := MeshInstance3D.new()
	var tq := QuadMesh.new()
	tq.size = Vector2(30, 30)
	top.mesh = tq
	top.material_override = Mats.glow(Color("#ffd25a"), false)
	top.position.y = 60.0
	beam.add_child(top)


func place(p: Vector3, night: float, style := "wood") -> void:
	_build_houses(style)
	position = p
	visible = true
	beam.visible = true
	_windows_mat.set_shader_parameter("glow_boost", 1.5 + night * 3.0)
	_fire_base = 1.5 + night * 2.5


func hide_all() -> void:
	visible = false
	beam.visible = false


## يضع عمود الضوء: فوق القرية إذا كانت قريبة، وإلا على حافة المدى في اتجاهها.
func update_beam(player: Vector3) -> void:
	if not beam.visible:
		return
	var to := Vector3(position.x - player.x, 0, position.z - player.z)
	var d := to.length()
	if d <= BEAM_MAX:
		beam.global_position = position
		beam.scale = Vector3.ONE
	else:
		beam.global_position = Vector3(player.x, 0, player.z) + to / d * BEAM_MAX
		beam.scale = Vector3(1.6, 1, 1.6)


func animate(t: float) -> void:
	if not visible:
		return
	_fire.scale = Vector3(1, 1.0 + sin(t * 12.0) * 0.15, 1)
	_fire_light.light_energy = _fire_base + 0.4 * sin(t * 17.0) + 0.3 * sin(t * 7.3)
