class_name Monsters
extends Node3D
## الوحوش: تخرج من الأرض عندما ينزل اللاعب تحت 16 متراً، تركض نحوه وتقفز.
## كلما نزل أكثر خرج عدد أكبر (من 3 حتى 13). شحنة الإنقاذ تعيدها تحت الأرض.

const COUNT := 16

var list: Array[Dictionary] = []
var _dust: Array[CPUParticles3D] = []
var _dust_i := 0
var _world_id := ""


func build(world: WorldDef) -> void:
	if world.id == _world_id:
		return
	_world_id = world.id
	for c in get_children():
		c.queue_free()
	list.clear()
	_dust.clear()
	var body_mesh := _body_mesh(world)
	var arm_mesh := _arm_mesh(world)
	for i in COUNT:
		var root := Node3D.new()
		root.visible = false
		add_child(root)
		var body := MeshInstance3D.new()
		body.mesh = body_mesh
		root.add_child(body)
		var arms: Array[Node3D] = []
		for sd in [-1, 1]:
			var pv := Node3D.new()
			pv.position = Vector3(sd * 1.0, 1.7, 0)
			var am := MeshInstance3D.new()
			am.mesh = arm_mesh
			pv.add_child(am)
			body.add_child(pv)
			arms.append(pv)
		list.append({"node": root, "body": body, "arms": arms, "on": false, "leave": false,
			"x": 0.0, "z": 0.0, "y": 0.0, "jump": 0.0, "ph": randf() * TAU})
	for i in 4:
		var d := Mats.burst(14, Color("#6b5a40"), 1.2, 4.0, 0.9)
		d.gravity = Vector3(0, -6, 0)
		d.spread = 50.0
		add_child(d)
		_dust.append(d)


func _body_mesh(w: WorldDef) -> ArrayMesh:
	var k := MeshKit.new()
	var body := w.monster_body
	var belly := w.monster_belly
	var eye := Color("#ffe14d", 0.0)
	var dark := Color("#14060f")
	var horn := Color("#e8dcc0")
	k.add(MeshKit.sphere(1.1, 10, 7), MeshKit.xf(Vector3(0, 1.4, 0), Vector3.ZERO, Vector3(1, 1.2, 1)), body)
	k.add(MeshKit.sphere(0.75, 8, 6), MeshKit.xf(Vector3(0, 1.2, -0.55), Vector3.ZERO, Vector3(1, 1.1, 0.6)), belly)
	for sd in [-1.0, 1.0]:
		k.add(MeshKit.sphere(0.2, 8, 5), MeshKit.xf(Vector3(sd * 0.38, 1.95, -0.88)), eye)
		k.add(MeshKit.sphere(0.09, 6, 4), MeshKit.xf(Vector3(sd * 0.38, 1.95, -1.06)), dark)
		k.add(MeshKit.cyl(0.0, 0.18, 0.75, 6), MeshKit.xf(Vector3(sd * 0.55, 2.65, -0.1), Vector3(0, 0, -sd * 0.45)), horn)
		k.add(MeshKit.cyl(0.22, 0.26, 0.6, 6), MeshKit.xf(Vector3(sd * 0.45, 0.3, 0)), body.darkened(0.15))
		k.add(MeshKit.box(Vector3(0.4, 0.18, 0.55)), MeshKit.xf(Vector3(sd * 0.45, 0.06, -0.12)), body.darkened(0.3))
	k.add(MeshKit.box(Vector3(0.75, 0.2, 0.1)), MeshKit.xf(Vector3(0, 1.45, -1.05)), dark)
	for tx in [-0.25, 0.0, 0.25]:
		k.add(MeshKit.cyl(0.0, 0.06, 0.16, 4), MeshKit.xf(Vector3(tx, 1.4, -1.08), Vector3(PI, 0, 0)), horn)
	for i in 4:
		k.add(MeshKit.cyl(0.0, 0.14, 0.4, 5), MeshKit.xf(Vector3(0, 2.4 - i * 0.35, 0.95 - i * 0.05), Vector3(-0.9, 0, 0)), belly)
	return k.commit(Mats.vc())


func _arm_mesh(w: WorldDef) -> ArrayMesh:
	var k := MeshKit.new()
	k.add(MeshKit.cyl(0.13, 0.17, 1.3, 6), MeshKit.xf(Vector3(0, 0.6, 0)), w.monster_body)
	k.add(MeshKit.cyl(0.0, 0.12, 0.35, 5), MeshKit.xf(Vector3(0, 1.35, 0)), Color("#e8dcc0"))
	return k.commit(Mats.vc())


func clear() -> void:
	for m in list:
		m.on = false
		(m.node as Node3D).visible = false


## شحنة الإنقاذ: كل الوحوش تعود إلى الأرض.
func send_back() -> void:
	for m in list:
		if m.on:
			m.leave = true


## السقوط: 11 وحشاً تحيط بمكان السقوط.
func surround(runner: GameWorld) -> void:
	var n := 0
	for m in list:
		if n >= 11:
			break
		var a := n / 11.0 * TAU + randf() * 0.3
		var r := 9.0 + randf() * 7.0
		m.x = runner.fall_point.x + cos(a) * r
		m.z = runner.fall_point.z + sin(a) * r
		if not m.on:
			m.y = -2.0
		m.on = true
		m.leave = false
		(m.node as Node3D).visible = true
		n += 1


func update(runner: GameWorld, dt: float) -> void:
	var f := runner.fwd()
	var r := Vector3(-f.z, 0, f.x)
	var p := runner.pos
	var playing := runner.state == GameWorld.State.PLAY
	var danger := playing and p.y < GameWorld.DANGER_Y
	var want := roundi(3.0 + (GameWorld.DANGER_Y - p.y) / GameWorld.DANGER_Y * 10.0) if danger else 0
	var act := 0
	for m in list:
		if m.on and not m.leave:
			act += 1
	for m in list:
		var node: Node3D = m.node
		if not m.on and act < want and randf() < dt * 6.0:
			var d := 28.0 + randf() * 30.0
			var l := (randf() - 0.5) * 44.0
			m.x = p.x + f.x * d + r.x * l
			m.z = p.z + f.z * d + r.z * l
			m.y = -3.0
			m.on = true
			m.leave = false
			m.jump = 0.0
			node.visible = true
			act += 1
			_puff(Vector3(m.x, 0.3, m.z))
			if runner.growl_cd <= 0.0:
				Sfx.play("growl")
				runner.growl_cd = 1.5
		if not m.on:
			continue
		var rx: float = m.x - p.x
		var rz: float = m.z - p.z
		if rx * f.x + rz * f.z < -30.0 or (playing and not danger):
			m.leave = true
		if m.leave:
			m.y -= dt * 4.0
			if m.y < -3.5:
				m.on = false
				node.visible = false
		else:
			m.y = minf(0.0, m.y + dt * 5.0)
			var falling := not playing
			var tx: float = runner.fall_point.x if falling else p.x + f.x * 6.0
			var tz: float = runner.fall_point.z if falling else p.z + f.z * 6.0
			var dx: float = tx - m.x
			var dz: float = tz - m.z
			var dd := sqrt(dx * dx + dz * dz)
			if dd < 0.001:
				dd = 1.0
			var sp := 5.0 if falling else runner.cfg.monster_speed
			if dd > (2.6 if falling else 0.5):
				m.x += dx / dd * sp * dt
				m.z += dz / dd * sp * dt
			node.rotation.y = atan2(-dx, -dz)
			var hd := Vector2(p.x - m.x, p.z - m.z).length()
			if playing and hd < 9.0 and p.y < 7.0 and m.jump <= 0.0:
				m.jump = 0.7
			if playing and runner.hit_cd <= 0.0 and hd < 2.8 and p.y < 5.5:
				runner.on_monster_grab()
		if m.jump > 0.0:
			m.jump -= dt
		var jy: float = sin((0.7 - m.jump) / 0.7 * PI) * 4.0 if m.jump > 0.0 else 0.0
		var t := runner.clock
		node.position = Vector3(m.x, m.y + jy + absf(sin(t * 8.0 + m.ph)) * 0.25, m.z)
		var body: Node3D = m.body
		body.scale = Vector3(1.0, 1.0 + sin(t * 16.0 + m.ph) * 0.05, 1.0)
		var arms: Array[Node3D] = m.arms
		var extra := 0.8 if not playing else 0.0
		arms[0].rotation.z = 0.5 + sin(t * 9.0 + m.ph) * 0.5 + extra
		arms[1].rotation.z = -0.5 - sin(t * 9.0 + m.ph + 1.0) * 0.5 - extra


func _puff(at: Vector3) -> void:
	if _dust.is_empty():
		return
	var d := _dust[_dust_i]
	_dust_i = (_dust_i + 1) % _dust.size()
	d.global_position = at
	d.restart()
	d.emitting = true
