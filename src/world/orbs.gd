class_name Orbs
extends Node3D
## كرات الطاقة: 14 مجموعة × 5 كرات تُعاد أمام اللاعب كلما تجاوزها (مثل النموذج).
## زرقاء +7 طاقة، ذهبية +18، بلّورة خضراء = شحنة إنقاذ.
## 60% من المجموعات فوق القمم، 25% بين القمم، 15% قرب الأرض.

const GROUPS := 14
const PER := 5
const PICK_R2 := 13.0
enum { BLUE, GOLD, CRYSTAL }

const CORE := [Color("#e2fcff"), Color("#fff2a0"), Color("#9dffc4")]
const HALO := [Color("#4fd6ff"), Color("#ffb820"), Color("#30ff8a")]

var runner: GameWorld
var groups: Array = []  # كل عنصر مصفوفة من 5 كرات (قواميس)
var _core_mats: Array[StandardMaterial3D] = []
var _halo_mats: Array[StandardMaterial3D] = []
var _sphere: Mesh
var _crystal: Mesh
var _bursts: Array[CPUParticles3D] = []
var _burst_i := 0
var _halos_on := true


func _ready() -> void:
	_sphere = MeshKit.new().add(MeshKit.sphere(0.55, 12, 7), Transform3D.IDENTITY, Color.WHITE, false).commit()
	_crystal = _octahedron()
	for i in 3:
		var m := StandardMaterial3D.new()
		m.albedo_color = CORE[i]
		m.emission_enabled = true
		m.emission = HALO[i].lerp(CORE[i], 0.5)
		m.emission_energy_multiplier = 3.5
		m.roughness = 0.3
		_core_mats.append(m)
		_halo_mats.append(Mats.glow(HALO[i] * 1.6))
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	for g in GROUPS:
		var os := []
		for k in PER:
			var n := Node3D.new()
			add_child(n)
			var core := MeshInstance3D.new()
			core.mesh = _sphere
			core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(core)
			var halo := MeshInstance3D.new()
			halo.mesh = q
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(halo)
			os.append({"node": n, "core": core, "halo": halo, "kind": BLUE, "alive": true, "phase": randf() * TAU})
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


func _octahedron() -> Mesh:
	var k := MeshKit.new()
	var top := Vector3(0, 1.1, 0)
	var bot := Vector3(0, -1.1, 0)
	var ring := [Vector3(0.8, 0, 0), Vector3(0, 0, 0.8), Vector3(-0.8, 0, 0), Vector3(0, 0, -0.8)]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		k.tri(top, b, a, Color.WHITE)
		k.tri(bot, a, b, Color.WHITE)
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
	var ck := 4 if randf() < _crystal_chance() else -1
	var cv := (randf() - 0.5) * 0.5
	for k in PER:
		var o: Dictionary = os[k]
		var dd := d + k * 7.0
		var ll := lat + cv * k * k
		var p := runner.pos + f * dd + r * ll
		p.y = y0 + (sin(k / 4.0 * PI) * 3.0 if band == 0 else 0.0)
		var kind := CRYSTAL if k == ck else (GOLD if k == gk else BLUE)
		o.kind = kind
		o.alive = true
		var n: Node3D = o.node
		n.position = p
		n.visible = true
		var core: MeshInstance3D = o.core
		core.mesh = _crystal if kind == CRYSTAL else _sphere
		core.material_override = _core_mats[kind]
		var halo: MeshInstance3D = o.halo
		halo.material_override = _halo_mats[kind]
		halo.scale = Vector3.ONE * (8.5 if kind != BLUE else 6.0)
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
			if o.kind == CRYSTAL:
				core.rotate_y(dt * 2.0)


func _gold_chance() -> float:
	return runner.cfg.gold_chance if runner and runner.cfg else 0.22


func _crystal_chance() -> float:
	return runner.cfg.crystal_chance if runner and runner.cfg else 0.07
