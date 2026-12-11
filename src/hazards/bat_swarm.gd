class_name BatSwarm
extends Node3D
## خفافيش وديان الصحراء: تحوم أمامك في المنطقة الوسطى (9–27 م).
## إذا اقتربت منها (أقل من 40 م) وأنت في نفس المنطقة تنقضّ عليك. الإصابة: −10 طاقة.
## الحل: طِر فوق القمم أو التفّ بعيداً عنها.

const BAND := Vector2(9.0, 27.0)
const DIVE_RANGE := 40.0
const HIT_R := 2.4

enum { CIRCLE, DIVE, FLEE }

var count := 3
var dive_speed := 18.0
var bats: Array[Dictionary] = []
var _body: Mesh
var _wing: Mesh


func _init(L: LevelDef) -> void:
	count = mini(12, L.bats)
	dive_speed = 18.0 + L.index


func _ready() -> void:
	_body = _body_mesh()
	_wing = _wing_mesh()
	for i in count:
		var n := Node3D.new()
		add_child(n)
		var b := MeshInstance3D.new()
		b.mesh = _body
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(b)
		var wings: Array[Node3D] = []
		for sd in [-1.0, 1.0]:
			var pv := Node3D.new()
			pv.position = Vector3(sd * 0.25, 0.1, 0)
			pv.scale = Vector3(sd, 1, 1)
			var wm := MeshInstance3D.new()
			wm.mesh = _wing
			wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pv.add_child(wm)
			n.add_child(pv)
			wings.append(pv)
		n.scale = Vector3.ONE * 1.6
		bats.append({"node": n, "wings": wings, "state": CIRCLE, "c": Vector3.ZERO, "r": 6.0,
			"a": randf() * TAU, "vel": Vector3.ZERO, "t": 0.0, "ph": randf() * TAU, "placed": false})


func _body_mesh() -> Mesh:
	var k := MeshKit.new()
	var fur := Color("#3a2a33")
	k.add(MeshKit.sphere(0.32, 8, 5), MeshKit.xf(Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 0.8, 1.2)), fur)
	k.add(MeshKit.sphere(0.22, 7, 5), MeshKit.xf(Vector3(0, 0.12, -0.36)), fur)
	for sd in [-1.0, 1.0]:
		k.add(MeshKit.cyl(0.0, 0.08, 0.22, 4), MeshKit.xf(Vector3(sd * 0.1, 0.36, -0.36)), fur.darkened(0.2))
		k.add(MeshKit.sphere(0.05, 5, 3), MeshKit.xf(Vector3(sd * 0.08, 0.16, -0.55)), Color("#ff4a2a", 0.0))
	return k.commit(Mats.vc())


func _wing_mesh() -> Mesh:
	var k := MeshKit.new()
	var m := Color("#5a3a48")
	var pts := [Vector3(0, 0, -0.25), Vector3(0.6, 0.05, -0.3), Vector3(1.2, 0.0, -0.1),
		Vector3(1.0, 0, 0.25), Vector3(0.65, 0, 0.12), Vector3(0.35, 0, 0.3), Vector3(0, 0, 0.2)]
	for i in range(1, pts.size() - 1):
		k.tri(pts[0], pts[i], pts[i + 1], m)
	return k.commit(Mats.vc(true))


## ضع الخفاش أمام اللاعب في المنطقة الوسطى.
func _place(b: Dictionary, runner: GameWorld) -> void:
	var f := runner.fwd()
	var side := Vector3(-f.z, 0, f.x)
	var ahead := randf_range(70.0, 160.0)
	b.c = runner.pos + f * ahead + side * randf_range(-35.0, 35.0)
	b.c.y = randf_range(BAND.x + 2.0, BAND.y - 2.0)
	b.r = randf_range(4.0, 9.0)
	b.state = CIRCLE
	b.placed = true
	b.t = 0.0


func update(runner: GameWorld, dt: float) -> void:
	var f := runner.fwd()
	var p := runner.pos
	var in_band := p.y > BAND.x - 2.0 and p.y < BAND.y + 3.0
	for b: Dictionary in bats:
		var n: Node3D = b.node
		if not b.placed:
			_place(b, runner)
		b.t += dt
		b.ph += dt * (22.0 if b.state == DIVE else 14.0)
		match b.state:
			CIRCLE:
				b.a += dt * 1.6
				var pos: Vector3 = b.c + Vector3(cos(b.a) * b.r, sin(b.a * 2.0) * 1.2, sin(b.a) * b.r)
				var face := Vector3(-sin(b.a), 0, cos(b.a))
				n.global_position = pos
				n.look_at(pos + face, Vector3.UP)
				var to := p - pos
				if in_band and to.length() < DIVE_RANGE and runner.state == GameWorld.State.PLAY:
					b.state = DIVE
					b.t = 0.0
					b.vel = to.normalized() * dive_speed
					Sfx.play("bat")
			DIVE:
				var pos: Vector3 = n.global_position
				var want := (p - pos).normalized() * dive_speed
				b.vel = (b.vel as Vector3).lerp(want, minf(1.0, dt * 1.8))
				pos += b.vel * dt
				n.global_position = pos
				if (b.vel as Vector3).length_squared() > 0.01:
					n.look_at(pos + b.vel, Vector3.UP)
				if pos.distance_squared_to(p) < HIT_R * HIT_R:
					runner.on_bat()
					b.state = FLEE
					b.t = 0.0
					b.vel = Vector3(randf_range(-1, 1), 1.5, randf_range(-1, 1)).normalized() * 16.0
				elif b.t > 4.0:
					b.state = FLEE
					b.t = 0.0
			FLEE:
				var pos: Vector3 = n.global_position + (b.vel as Vector3) * dt
				n.global_position = pos
				if b.t > 1.5:
					_place(b, runner)
		# خفاش بقي خلف اللاعب بعيداً → أعده أمامه
		var rel: Vector3 = n.global_position - p
		if rel.dot(f) < -30.0 or rel.length() > 260.0:
			_place(b, runner)
		var flap := sin(b.ph) * 0.9
		(b.wings[0] as Node3D).rotation.z = -flap
		(b.wings[1] as Node3D).rotation.z = flap


func diving() -> int:
	var c := 0
	for b in bats:
		if b.state == DIVE:
			c += 1
	return c


func hud_info(_runner: GameWorld) -> Dictionary:
	var d := diving()
	return {} if d == 0 else {"kind": "bats", "count": d}
