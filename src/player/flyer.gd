class_name Flyer
extends Node3D
## الطائر: شخص كامل ببدلة وخوذة وجناحين من الريش، يُرى من الخلف.
## ألوان الخوذة والجناحين تتغيّر حسب "الهدية" المختارة (Skins).
## نفس الجناحين نستعملهما في منظور الشخص الأول (مثبّتين أمام الكاميرا).

var body: Node3D
var _body_mi: MeshInstance3D
var _pack: MeshInstance3D
var _pack_on: StandardMaterial3D
var _pack_off: StandardMaterial3D
var _scarf: Node3D
var wing_l: Node3D
var wing_r: Node3D
var _wing_meshes: Array[MeshInstance3D] = []
var _trails: Array[CPUParticles3D] = []
var _skin := -1


func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	_body_mi = MeshInstance3D.new()
	body.add_child(_body_mi)

	_pack_on = StandardMaterial3D.new()
	_pack_on.albedo_color = Color("#4fe3ff")
	_pack_on.emission_enabled = true
	_pack_on.emission = Color("#4fe3ff")
	_pack_on.emission_energy_multiplier = 1.6
	_pack_off = StandardMaterial3D.new()
	_pack_off.albedo_color = Color("#556066")
	_pack = MeshInstance3D.new()
	_pack.mesh = MeshKit.box(Vector3(0.36, 0.16, 0.5))
	_pack.position = Vector3(0, 0.27, -0.1)
	body.add_child(_pack)

	# وشاح صغير يرفرف خلف الرقبة
	_scarf = Node3D.new()
	_scarf.position = Vector3(0, 0.12, -0.68)
	var sm := MeshInstance3D.new()
	sm.mesh = MeshKit.new().add(MeshKit.box(Vector3(0.12, 0.02, 0.7)), MeshKit.xf(Vector3(0, 0, 0.35)), Color("#ffd166")).commit(Mats.vc(true))
	_scarf.add_child(sm)
	body.add_child(_scarf)

	wing_l = make_wing(-1, true)
	wing_r = make_wing(1, true)
	wing_l.position = Vector3(-0.24, 0.05, -0.42)
	wing_r.position = Vector3(0.24, 0.05, -0.42)
	body.add_child(wing_l)
	body.add_child(wing_r)
	for w in [wing_l, wing_r]:
		var p := CPUParticles3D.new()
		p.amount = 16
		p.lifetime = 0.7
		p.local_coords = false
		p.emitting = false
		p.direction = Vector3(0, -0.3, 1)
		p.spread = 25.0
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 1.5
		p.gravity = Vector3(0, -0.6, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.0
		var q := QuadMesh.new()
		q.size = Vector2(0.22, 0.22)
		q.material = Mats.particle()
		p.mesh = q
		p.color = Color("#fff1a8")
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0.9))
		ramp.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = ramp
		p.position = Vector3(1.4 * (-1.0 if w == wing_l else 1.0), 0, 0.3)
		w.add_child(p)
		_trails.append(p)
	set_skin(int(SaveData.data.skin))


func set_quality(q: Dictionary) -> void:
	for p in _trails:
		p.amount = maxi(4, int(16 * q.particles))


## يصنع جناحاً (مع ذراع إذا with_arm). side = -1 يسار، 1 يمين.
func make_wing(side: int, with_arm: bool) -> Node3D:
	var pivot := Node3D.new()
	var mi := MeshInstance3D.new()
	var s := 1.55 if with_arm else 1.0
	mi.scale = Vector3(-s if side < 0 else s, s, s)
	mi.mesh = _wing_mesh(Skins.get_skin(maxi(_skin, 0)))
	pivot.add_child(mi)
	_wing_meshes.append(mi)
	if with_arm:
		var arm := MeshKit.new()
		arm.add(MeshKit.cyl(0.075, 0.085, 1.35, 8), MeshKit.xf(Vector3(side * 0.7, -0.02, 0.04), Vector3(0, 0, PI / 2.0)), Color("#26384c"))
		arm.add(MeshKit.sphere(0.09, 8, 5), MeshKit.xf(Vector3(side * 1.42, -0.02, 0.04)), Color("#f0c08a"))
		var am := MeshInstance3D.new()
		am.mesh = arm.commit(Mats.vc())
		pivot.add_child(am)
	else:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pivot


func set_skin(i: int) -> void:
	if i == _skin:
		return
	_skin = i
	var sk := Skins.get_skin(i)
	_body_mi.mesh = _body_mesh(sk)
	var wm := _wing_mesh(sk)
	for mi in _wing_meshes:
		mi.mesh = wm


## حركة الطائر كل إطار: رفرفة الجناحين، الشرارات، لون حقيبة الشحنات، والوشاح.
func animate(flap: float, flapping: bool, has_charges: bool, t: float) -> void:
	wing_l.rotation = Vector3(0.12, 0, -(0.08 + flap))
	wing_r.rotation = Vector3(0.12, 0, 0.08 + flap)
	for p in _trails:
		p.emitting = flapping
	_pack.material_override = _pack_on if has_charges else _pack_off
	_scarf.rotation = Vector3(0.15 + sin(t * 9.0) * 0.18, sin(t * 6.0) * 0.25, 0)


# ---------- الأشكال ----------

func _body_mesh(sk: Dictionary) -> ArrayMesh:
	var k := MeshKit.new()
	var suit := Color("#26384c")
	var skin := Color("#f0c08a")
	var boot := Color("#3b2a20")
	var helm: Color = sk.body
	# الجذع (محوره على Z: الرأس للأمام = -Z)
	k.add(MeshKit.cyl(0.27, 0.22, 1.05, 12), MeshKit.xf(Vector3.ZERO, Vector3(-PI / 2.0, 0, 0)), suit)
	k.add(MeshKit.sphere(0.27, 12, 8), MeshKit.xf(Vector3(0, 0, -0.5)), suit)
	k.add(MeshKit.cyl(0.24, 0.24, 0.12, 12), MeshKit.xf(Vector3(0, 0, 0.18), Vector3(-PI / 2.0, 0, 0)), helm.darkened(0.3))
	k.add(MeshKit.cyl(0.09, 0.1, 0.18, 8), MeshKit.xf(Vector3(0, 0.05, -0.74), Vector3(-PI / 2.0, 0, 0)), skin)
	k.add(MeshKit.sphere(0.2, 12, 9), MeshKit.xf(Vector3(0, 0.1, -0.92)), skin)
	var hemi := SphereMesh.new()
	hemi.radius = 0.225
	hemi.height = 0.225
	hemi.is_hemisphere = true
	hemi.radial_segments = 12
	hemi.rings = 5
	k.add(hemi, MeshKit.xf(Vector3(0, 0.1, -0.92), Vector3(-1.1, 0, 0)), helm)
	k.add(MeshKit.box(Vector3(0.3, 0.09, 0.08)), MeshKit.xf(Vector3(0, 0.13, -1.1)), Color("#10202c"))
	for sd in [-1.0, 1.0]:
		k.add(MeshKit.cyl(0.1, 0.085, 1.0, 8), MeshKit.xf(Vector3(sd * 0.15, 0, 0.98), Vector3(-PI / 2.0, sd * 0.12, 0)), suit)
		k.add(MeshKit.box(Vector3(0.15, 0.22, 0.26)), MeshKit.xf(Vector3(sd * 0.21, -0.03, 1.52)), boot)
	return k.commit(Mats.vc())


## شكل الجناح من النموذج: ريشة كبيرة بحافة متعرّجة + ريش التغطية + 9 ريشات طويلة.
func _wing_mesh(sk: Dictionary) -> ArrayMesh:
	var wing: Color = sk.wing
	var bodyc: Color = sk.body
	var dark := wing.lerp(bodyc, 0.45)
	var k := MeshKit.new()
	var full := PackedVector2Array([Vector2(0, 0), Vector2(0.35, -0.06), Vector2(0.7, -0.08), Vector2(1, -0.02)])
	for i in 8:
		var x := 1.0 - i * 0.125
		full.append(Vector2(x, _d(x) + 0.06))
		full.append(Vector2(x - 0.0625, _d(x - 0.0625) - 0.01))
	full.append(Vector2(0, 0.34))
	k.polygon(full, 0.0, wing)
	var cov := PackedVector2Array([Vector2(0, 0), Vector2(0.35, -0.06), Vector2(0.7, -0.08), Vector2(1, -0.02),
		Vector2(0.9, 0.05), Vector2(0.55, 0.1), Vector2(0.2, 0.15), Vector2(0, 0.18)])
	k.polygon(cov, 0.008, bodyc)
	for i in 9:
		var feather := PackedVector2Array()
		var sy := 0.85 + 0.5 * i / 8.0
		var rot := -0.25 + i * 0.035
		var origin := Vector2(0.97 - i * 0.11, 0.02 + 0.05 * i / 8.0)
		for pt in [Vector2(0, 0), Vector2(0.045, 0.12), Vector2(0.012, 0.27), Vector2(-0.012, 0.27), Vector2(-0.045, 0.12)]:
			var q: Vector2 = Vector2(pt.x, pt.y * sy).rotated(rot)
			feather.append(origin + q)
		k.polygon(feather, 0.004, dark if i % 2 else wing)
	return k.commit(Mats.vc(true))


func _d(x: float) -> float:
	return 0.12 + 0.2 * (1.0 - x)
