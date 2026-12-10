class_name Forest
extends Node3D
## الغابة: مئات الأشجار والشجيرات والصخور.
## نرسمها بطريقة MultiMesh: أمر رسم واحد لكل نوع مهما كان العدد، وهذا سرّ السرعة على الجوال.
## الأشجار "تلتفّ" حول اللاعب (مثل النموذج): ما يبقى خلفه بعيداً ينتقل أمامه، فتبدو الغابة بلا نهاية.

const SPAN := 260.0
const HALF := SPAN / 2.0
enum Kind { PINE, ROUND, BUSH, ROCK }

var _mm: Array[MultiMesh] = []
var tx := PackedFloat32Array()
var tz := PackedFloat32Array()
var th := PackedFloat32Array()   # الارتفاع
var tr := PackedFloat32Array()   # نصف القطر
var trot := PackedFloat32Array()
var tkind := PackedInt32Array()
var tslot := PackedInt32Array()
var thidden := PackedByteArray()
var count := 0
var tree_count := 0  # الأشجار في أول المصفوفة (لها اصطدام)، ثم الزينة

var _clear_a := Vector2(0, -99999)
var _clear_b := Vector2(0, -99999)
var _sig := ""


func build(world: WorldDef, trees: int, bushes: int, shadows: bool) -> void:
	var sig := "%s|%d|%d|%s" % [world.id, trees, bushes, shadows]
	if sig == _sig:
		return
	_sig = sig
	for c in get_children():
		c.queue_free()
	_mm.clear()

	var pines := int(trees * world.pine_share)
	var rounds := trees - pines
	var rocks := bushes / 3
	var bush_n := bushes - rocks
	var counts := [pines, rounds, bush_n, rocks]
	var meshes := [_pine_mesh(world), _round_mesh(world), _bush_mesh(world), _rock_mesh(world)]
	for k in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = meshes[k]
		mm.instance_count = counts[k]
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = Mats.forest()
		var casts: bool = shadows and k <= Kind.ROUND
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# الأشجار تُرسم دائماً (هي حول اللاعب أصلاً)، فلا حاجة لحساب حدودها.
		mmi.custom_aabb = AABB(Vector3(-1e5, -10, -1e5), Vector3(2e5, 100, 2e5))
		add_child(mmi)
		_mm.append(mm)

	count = trees + bushes
	tree_count = trees
	tx.resize(count)
	tz.resize(count)
	th.resize(count)
	tr.resize(count)
	trot.resize(count)
	tkind.resize(count)
	tslot.resize(count)
	thidden.resize(count)
	var slot := [0, 0, 0, 0]
	var order := [Kind.PINE, Kind.ROUND, Kind.BUSH, Kind.ROCK]
	var i := 0
	for k: int in order:
		for j in counts[k]:
			tkind[i] = k
			tslot[i] = slot[k]
			slot[k] += 1
			tx[i] = randf_range(-HALF, HALF)
			tz[i] = randf_range(-HALF, HALF)
			trot[i] = randf() * TAU
			match k:
				Kind.PINE:
					th[i] = randf_range(14.0, 30.0)
					tr[i] = randf_range(2.6, 5.0)
				Kind.ROUND:
					th[i] = randf_range(11.0, 19.0)
					tr[i] = randf_range(3.4, 5.4)
				Kind.BUSH:
					th[i] = randf_range(0.9, 2.0)
					tr[i] = th[i] * randf_range(0.9, 1.4)
				Kind.ROCK:
					th[i] = randf_range(0.6, 1.8)
					tr[i] = th[i] * randf_range(1.0, 1.6)
			var tint: Color = world.random_foliage()
			if k == Kind.BUSH:
				tint = tint.darkened(0.1)
			tint.a = randf()
			_mm[k].set_instance_custom_data(tslot[i], tint)
			_apply(i)
			i += 1


## أماكن خالية من الأشجار: ساحة القرية، ومكان السقوط بين الوحوش.
func set_clearings(a: Vector2, b: Vector2) -> void:
	_clear_a = a
	_clear_b = b
	for i in count:
		_apply(i)


func _hidden_at(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(_clear_a) < 48.0 or Vector2(x, z).distance_to(_clear_b) < 24.0


func _apply(i: int) -> void:
	var hide := _hidden_at(tx[i], tz[i])
	thidden[i] = 1 if hide else 0
	var s := 0.0001 if hide else 1.0
	var b := Basis(Vector3.UP, trot[i]) * Basis.from_scale(Vector3(tr[i], th[i], tr[i]) * s)
	_mm[tkind[i]].set_instance_transform(tslot[i], Transform3D(b, Vector3(tx[i], 0.0, tz[i])))


## يُستدعى كل إطار: ينقل ما ابتعد خلف اللاعب إلى الجهة الأخرى.
func recenter(p: Vector3) -> void:
	for i in count:
		var moved := false
		var x := tx[i]
		var z := tz[i]
		if x - p.x > HALF:
			x -= SPAN
			moved = true
		elif x - p.x < -HALF:
			x += SPAN
			moved = true
		if z - p.z > HALF:
			z -= SPAN
			moved = true
		elif z - p.z < -HALF:
			z += SPAN
			moved = true
		if moved:
			tx[i] = x
			tz[i] = z
			_apply(i)


## هل اصطدم اللاعب بشجرة؟ (نفس حساب النموذج: جذع + مخروط أوراق)
func hit(p: Vector3) -> bool:
	for i in tree_count:
		if thidden[i]:
			continue
		var dx := tx[i] - p.x
		var dz := tz[i] - p.z
		if dx > 6.0 or dx < -6.0 or dz > 6.0 or dz < -6.0:
			continue
		var h := th[i]
		if p.y > h:
			continue
		var d := sqrt(dx * dx + dz * dz)
		var r := tr[i]
		if tkind[i] == Kind.PINE:
			if p.y < h * 0.3 and d < 1.1:
				return true
			if p.y >= h * 0.22:
				var rr := r * (1.0 - (p.y - h * 0.22) / (h * 0.78))
				if d < rr * 0.8 + 0.4:
					return true
		else:
			if p.y < h * 0.55 and d < 1.0:
				return true
			var ey := (p.y - h * 0.66) / (h * 0.3)
			var ex := d / (r * 0.85 + 0.4)
			if ex * ex + ey * ey < 1.0:
				return true
	return false


# ---------- أشكال الأشجار (مقاس الوحدة: الارتفاع 1، نصف القطر 1) ----------
# ألفا = 1 للأوراق (تأخذ لون الشجرة)، 0 للجذع والصخر.

static func _pine_mesh(w: WorldDef) -> ArrayMesh:
	var k := MeshKit.new()
	var trunk := Color(w.trunk, 0.0)
	k.add(MeshKit.cyl(0.06, 0.1, 0.32, 6), MeshKit.xf(Vector3(0, 0.16, 0)), trunk)
	var tiers := [[0.22, 1.0, 0.46, 1.0], [0.43, 0.78, 0.40, 0.92], [0.64, 0.52, 0.36, 0.84]]
	for t: Array in tiers:
		var shade: float = t[3]
		k.add(MeshKit.cyl(0.0, t[1], t[2], 7), MeshKit.xf(Vector3(0, t[0] + t[2] / 2.0, 0), Vector3(0, t[0] * 3.0, 0)),
			Color(shade, shade, shade, 1.0))
	return k.commit()


static func _round_mesh(w: WorldDef) -> ArrayMesh:
	var k := MeshKit.new()
	var trunk := Color(w.trunk, 0.0)
	k.add(MeshKit.cyl(0.07, 0.11, 0.6, 6), MeshKit.xf(Vector3(0, 0.3, 0)), trunk)
	var blobs := [
		[Vector3(0, 0.64, 0), Vector3(1.0, 0.3, 1.0), 1.0],
		[Vector3(0.42, 0.6, 0.22), Vector3(0.62, 0.22, 0.62), 0.9],
		[Vector3(-0.38, 0.62, -0.26), Vector3(0.58, 0.22, 0.58), 0.95],
		[Vector3(0.05, 0.82, 0.02), Vector3(0.62, 0.2, 0.62), 1.08],
	]
	for b: Array in blobs:
		var sh: float = b[2]
		k.add(MeshKit.sphere(1.0, 8, 5), MeshKit.xf(b[0], Vector3.ZERO, b[1]), Color(sh, sh, sh, 1.0))
	return k.commit()


static func _bush_mesh(_w: WorldDef) -> ArrayMesh:
	var k := MeshKit.new()
	k.add(MeshKit.sphere(0.5, 7, 4), MeshKit.xf(Vector3(0, 0.35, 0), Vector3.ZERO, Vector3(1.0, 0.75, 1.0)), Color(0.95, 0.95, 0.95, 1))
	k.add(MeshKit.sphere(0.35, 6, 4), MeshKit.xf(Vector3(0.35, 0.25, 0.1)), Color(0.85, 0.85, 0.85, 1))
	k.add(MeshKit.sphere(0.32, 6, 4), MeshKit.xf(Vector3(-0.3, 0.22, -0.15)), Color(1, 1, 1, 1))
	return k.commit()


static func _rock_mesh(w: WorldDef) -> ArrayMesh:
	var k := MeshKit.new()
	k.add(MeshKit.sphere(0.5, 5, 3), MeshKit.xf(Vector3(0, 0.15, 0), Vector3(0.2, 0, 0.1), Vector3(1.0, 0.6, 0.8)), Color(w.rock, 0.0))
	k.add(MeshKit.sphere(0.3, 5, 3), MeshKit.xf(Vector3(0.35, 0.08, 0.2)), Color(w.rock.darkened(0.15), 0.0))
	return k.commit()
