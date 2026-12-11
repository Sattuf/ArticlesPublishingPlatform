class_name Orbs
extends Node3D
## جواهر الطاقة: 14 سلسلة × 5 جواهر تُعاد أمام اللاعب كلما تجاوزها.
## لكل سلسلة لون جوهرة: ياقوت أزرق (الأكثر) ثم زمرد ثم جمشت، وقيمتها تزيد بنفس الترتيب.
## وقد تحمل السلسلة جوهرة خاصة: ذهبية (+18 طاقة) أو ياقوت أحمر — أغلى وأقوى جوهرة: شحنة إنقاذ.
## 60% من المجموعات فوق القمم، 25% بين القمم، 15% قرب الأرض.

const GROUPS := 14
const PER := 5
const PICK_R2 := 13.0
enum { SAPPHIRE, EMERALD, AMETHYST, GOLD, RUBY }
const KINDS := 5

const CORE := [Color("#d8ecff"), Color("#c8ffd9"), Color("#f4d8ff"), Color("#fff2a0"), Color("#ffd0d6")]
const HALO := [Color("#3d8bff"), Color("#22e07a"), Color("#b45cff"), Color("#ffb820"), Color("#ff1f45")]
## ما تعطيه كل جوهرة: طاقة ونقاط.
const ENERGY := [6.0, 7.0, 9.0, 18.0, 20.0]
const POINTS := [10, 12, 15, 50, 100]
## نسبة ظهور ألوان السلاسل العادية (أزرق، أخضر، بنفسجي).
const CHAIN_ODDS := [0.5, 0.8, 1.0]

var runner: GameWorld
var groups: Array = []  # كل عنصر مصفوفة من 5 كرات (قواميس)
var _core_mats: Array[StandardMaterial3D] = []
var _halo_mats: Array[StandardMaterial3D] = []
var _gem: Mesh
var _ruby: Mesh
var _bursts: Array[CPUParticles3D] = []
var _burst_i := 0
var _halos_on := true


func _ready() -> void:
	_gem = _cut_gem(0.62, 8)
	_ruby = _cut_gem(0.95, 10)
	for i in KINDS:
		var m := StandardMaterial3D.new()
		m.albedo_color = HALO[i]
		m.emission_enabled = true
		m.emission = HALO[i]
		m.emission_energy_multiplier = 0.7
		m.metallic = 0.0
		m.roughness = 0.55
		m.specular = 0.25
		m.disable_fog = true
		_core_mats.append(m)
		_halo_mats.append(Mats.glow(HALO[i] * 0.85))
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	for g in GROUPS:
		var os := []
		for k in PER:
			var n := Node3D.new()
			add_child(n)
			var core := MeshInstance3D.new()
			core.mesh = _gem
			core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(core)
			var halo := MeshInstance3D.new()
			halo.mesh = q
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(halo)
			os.append({"node": n, "core": core, "halo": halo, "kind": SAPPHIRE, "alive": true, "phase": randf() * TAU})
		groups.append(os)
	for i in 6:
		var b := Mats.burst(18, Color.WHITE, 0.6, 7.0)
		add_child(b)
		_bursts.append(b)


func set_quality(q: Dictionary) -> void:
	_halos_on = q.halos
	for b in _bursts:
		b.amount = maxi(6, int(20 * q.particles))
	for os: Array in groups:
		for o: Dictionary in os:
			(o.halo as Node3D).visible = _halos_on


## جوهرة مقطوعة (مثل الألماس): سطح علوي مسطّح، حزام، وقاعدة مدبّبة. وجوه مسطّحة تلمع.
func _cut_gem(r: float, sides: int) -> Mesh:
	var k := MeshKit.new()
	var table := Vector3(0, r * 0.55, 0)
	var culet := Vector3(0, -r * 1.05, 0)
	var top: Array[Vector3] = []
	var mid: Array[Vector3] = []
	for i in sides:
		var a := TAU * i / sides
		var a2 := a + PI / sides
		top.append(Vector3(cos(a2) * r * 0.55, r * 0.55, sin(a2) * r * 0.55))
		mid.append(Vector3(cos(a) * r, r * 0.12, sin(a) * r))
	for i in sides:
		var j := (i + 1) % sides
		k.tri(table, top[i], top[j], Color.WHITE)      # السطح العلوي
		k.tri(top[i], mid[j], top[j], Color.WHITE)     # التاج
		k.tri(top[i], mid[i], mid[j], Color.WHITE)
		k.tri(mid[i], culet, mid[j], Color.WHITE)      # القاعدة
	return k.commit()


func reset() -> void:
	for i in GROUPS:
		place_group(groups[i], 25.0 + i * 18.0)


func place_group(os: Array, dmin: float) -> void:
	var f := runner.fwd()
	var r := Vector3(-f.z, 0, f.x)
	# نُبقي المجموعة داخل مدى 330 م (في النموذج كانت تُعاد أحياناً كل إطار فيتضخّم عدد الكرات المحسوب للنجوم).
	var d := dmin + randf() * minf(170.0, 330.0 - dmin - PER * 7.0 - 2.0)
	var lat := (randf() - 0.5) * 56.0
	var rb := randf()
	var band := 0 if rb < 0.6 else (1 if rb < 0.85 else 2)
	var y0 := 0.0
	match band:
		0: y0 = 31.0 + randf() * 22.0
		1: y0 = 9.0 + randf() * 12.0
		_: y0 = 2.5 + randf() * 2.4
	var gk := 2 if randf() < _gold_chance() else -1
	var ck := 4 if randf() < _ruby_chance() else -1
	var rc := randf()
	var chain := SAPPHIRE if rc < CHAIN_ODDS[0] else (EMERALD if rc < CHAIN_ODDS[1] else AMETHYST)
	var cv := (randf() - 0.5) * 0.5
	for k in PER:
		var o: Dictionary = os[k]
		var dd := d + k * 7.0
		var ll := lat + cv * k * k
		var p := runner.pos + f * dd + r * ll
		p.y = y0 + (sin(k / 4.0 * PI) * 3.0 if band == 0 else 0.0)
		var kind: int = RUBY if k == ck else (GOLD if k == gk else chain)
		o.kind = kind
		o.alive = true
		var n: Node3D = o.node
		n.position = p
		n.visible = true
		var core: MeshInstance3D = o.core
		core.mesh = _ruby if kind == RUBY else _gem
		core.material_override = _core_mats[kind]
		var halo: MeshInstance3D = o.halo
		halo.material_override = _halo_mats[kind]
		halo.scale = Vector3.ONE * (8.0 if kind == RUBY else (7.0 if kind == GOLD else 4.6))
		halo.visible = _halos_on
	if runner.state == GameWorld.State.PLAY:
		runner.spawned += PER


## أثناء اللعب: التقاط الكرات القريبة، وإعادة المجموعات التي صارت خلف اللاعب.
func update_play() -> void:
	var f := runner.fwd()
	var pp := runner.pos
	for os: Array in groups:
		var ahead := false
		for o: Dictionary in os:
			var n: Node3D = o.node
			var p := n.position
			var rx := p.x - pp.x
			var rz := p.z - pp.z
			if rx * f.x + rz * f.z > -8.0 and rx * rx + rz * rz < 330.0 * 330.0:
				ahead = true
			if not o.alive:
				continue
			var dy := p.y - pp.y
			if rx * rx + rz * rz + dy * dy < PICK_R2:
				o.alive = false
				n.visible = false
				burst(p, HALO[o.kind])
				runner.on_orb(o.kind)
		if not ahead:
			place_group(os, 200.0)


## في القائمة: نعيد المجموعات التي صارت خلف الطائر فقط.
func update_menu() -> void:
	var f := runner.fwd()
	for os: Array in groups:
		var p: Vector3 = (os[0].node as Node3D).position
		if (p.x - runner.pos.x) * f.x + (p.z - runner.pos.z) * f.z < -8.0:
			place_group(os, 200.0)


func burst(at: Vector3, color: Color) -> void:
	var b := _bursts[_burst_i]
	_burst_i = (_burst_i + 1) % _bursts.size()
	b.global_position = at
	b.color = color
	b.restart()
	b.emitting = true


func animate(t: float, dt: float) -> void:
	for os: Array in groups:
		for o: Dictionary in os:
			if not o.alive:
				continue
			var core: MeshInstance3D = o.core
			core.scale = Vector3.ONE * (1.25 + 0.18 * sin(t * 5.0 + o.phase))
			core.rotate_y(dt * (2.4 if o.kind == RUBY else 1.2))


func _gold_chance() -> float:
	return runner.cfg.gold_chance if runner and runner.cfg else 0.22


func _ruby_chance() -> float:
	return runner.cfg.ruby_chance if runner and runner.cfg else 0.07
