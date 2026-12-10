class_name Storms
extends Node3D
## غيوم العاصفة في الأعلى (بين 32 و52 متراً). لمسها يأخذ 18 من الطاقة.
## عددها يزيد مع المراحل: 1 في الأولى حتى 10 في العاشرة.

const COUNT := 12
const HIT_R2 := 42.0

var list: Array[Dictionary] = []
var _mesh: Mesh


func _ready() -> void:
	var k := MeshKit.new()
	var puffs := [[Vector3(0, 0, 0), 3.6], [Vector3(-3.4, -0.6, 0.5), 2.8], [Vector3(3.2, -0.5, -0.4), 3.0],
		[Vector3(1, 1.8, 0.6), 2.6], [Vector3(-1.2, 1.2, -1), 2.4], [Vector3(0.4, -1.0, 1.6), 2.2]]
	for p: Array in puffs:
		var shade := randf_range(0.3, 1.0)
		k.add(MeshKit.sphere(p[1], 9, 6), MeshKit.xf(p[0]), Color(shade, shade, shade))
	_mesh = k.commit()
	for i in COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh
		var mat := Mats.shader_mat("res://shaders/cloud.gdshader")
		mi.material_override = mat
		mi.visible = false
		add_child(mi)
		list.append({"node": mi, "mat": mat, "on": false, "hit": false, "flash": 0.0, "next": randf_range(1.0, 6.0)})


func reset(runner: GameWorld, n: int) -> void:
	for i in COUNT:
		var s := list[i]
		s.on = i < n
		place(runner, s, 90.0 + i * 25.0)


func place(runner: GameWorld, s: Dictionary, dmin: float) -> void:
	var f := runner.fwd()
	var r := Vector3(-f.z, 0, f.x)
	var d := dmin + randf() * 150.0
	var l := (randf() - 0.5) * 70.0
	var p := runner.pos + f * d + r * l
	p.y = 32.0 + randf() * 20.0
	var n: MeshInstance3D = s.node
	n.position = p
	n.rotation.y = randf() * TAU
	n.visible = s.on
	s.hit = false


func update_play(runner: GameWorld) -> void:
	var f := runner.fwd()
	for s in list:
		if not s.on:
			continue
		var p: Vector3 = (s.node as Node3D).position
		var rx := p.x - runner.pos.x
		var rz := p.z - runner.pos.z
		if rx * f.x + rz * f.z < -15.0 or rx * rx + rz * rz > 340.0 * 340.0:
			place(runner, s, 200.0)
			continue
		var dy := p.y - runner.pos.y
		if not s.hit and rx * rx + rz * rz + dy * dy < HIT_R2:
			s.hit = true
			s.flash = 1.0
			runner.on_storm()


func clear() -> void:
	for s in list:
		s.on = false
		(s.node as Node3D).visible = false


## البرق: وميض عشوائي كل بضع ثوانٍ، مع صوت رعد إذا كانت الغيمة قريبة.
func animate(runner: GameWorld, dt: float) -> void:
	for s in list:
		if not s.on:
			continue
		s.next -= dt
		if s.next <= 0.0:
			s.next = randf_range(2.5, 7.0)
			s.flash = 1.0
			if (s.node as Node3D).position.distance_to(runner.pos) < 90.0:
				Sfx.play("thunder")
		if s.flash > 0.0:
			s.flash = maxf(0.0, s.flash - dt * 4.0)
			var v: float = s.flash * (0.6 + 0.4 * sin(s.flash * 40.0))
			(s.mat as ShaderMaterial).set_shader_parameter("flash", v)
