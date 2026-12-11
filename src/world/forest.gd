class_name Forest
extends Node3D
## الغابة: مئات الأشجار والشجيرات والصخور.
## نرسمها بطريقة MultiMesh: أمر رسم واحد لكل نوع مهما كان العدد، وهذا سرّ السرعة على الجوال.
## الأشجار "تلتفّ" حول اللاعب (مثل النموذج): ما يبقى خلفه بعيداً ينتقل أمامه، فتبدو الغابة بلا نهاية.

const SPAN := 260.0
const HALF := SPAN / 2.0

var _mm: Array[MultiMesh] = []
var _specs: Array = []
var tx := PackedFloat32Array()
var tz := PackedFloat32Array()
var th := PackedFloat32Array()   # الارتفاع
var tr := PackedFloat32Array()   # نصف القطر
var trot := PackedFloat32Array()
var tkind := PackedInt32Array()
var tslot := PackedInt32Array()
var thidden := PackedByteArray()
var count := 0
var tree_count := 0  # الأنواع الطويلة في أول المصفوفة (لها اصطدام)، ثم الزينة
var _reach := 6.0    # أبعد مسافة يمكن أن نصطدم منها (حسب أعرض نوع)

var _clear_a := Vector2(0, -99999)
var _clear_b := Vector2(0, -99999)
var _sig := ""


## يبني تضاريس العالم: world.terrain() تعطي نوعين طويلين ونوعين للزينة.
func build(world: WorldDef, trees: int, bushes: int, shadows: bool) -> void:
	var sig := "%s|%d|%d|%s" % [world.id, trees, bushes, shadows]
	if sig == _sig:
		return
	_sig = sig
	for c in get_children():
		c.queue_free()
	_mm.clear()
	var t: Dictionary = world.terrain()
	_specs = t.tall + t.decor
	var counts := []
	var left := trees
	for i in t.tall.size():
		var n: int = left if i == t.tall.size() - 1 else int(trees * t.tall[i].share)
		counts.append(n)
		left -= n
	left = bushes
	for i in t.decor.size():
		var n: int = left if i == t.decor.size() - 1 else int(bushes * t.decor[i].share)
		counts.append(n)
		left -= n
	var mat := Mats.forest()
	mat.set_shader_parameter("snow_amount", world.snow)
	mat.set_shader_parameter("wind", world.sway)
	_reach = 2.0
	for k in _specs.size():
		var sp: Dictionary = _specs[k]
		if k < t.tall.size():
			_reach = maxf(_reach, sp.r.y + 1.5)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = sp.mesh
		mm.instance_count = counts[k]
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		var casts: bool = shadows and sp.shadow
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# الأشجار تُرسم دائماً (هي حول اللاعب أصلاً)، فلا حاجة لحساب حدودها.
		mmi.custom_aabb = AABB(Vector3(-1e5, -10, -1e5), Vector3(2e5, 100, 2e5))
		add_child(mmi)
		_mm.append(mm)

	count = trees + bushes
	tree_count = trees
	tx.resize(count); tz.resize(count); th.resize(count); tr.resize(count); trot.resize(count)
	tkind.resize(count)
	tslot.resize(count)
	thidden.resize(count)
	var i := 0
	for k in _specs.size():
		var sp: Dictionary = _specs[k]
		for j in counts[k]:
			tkind[i] = k
			tslot[i] = j
			tx[i] = randf_range(-HALF, HALF)
			tz[i] = randf_range(-HALF, HALF)
			trot[i] = randf() * TAU
			th[i] = randf_range(sp.h.x, sp.h.y)
			tr[i] = randf_range(sp.r.x, sp.r.y)
			if k >= t.tall.size():
				tr[i] *= th[i]  # الزينة: نصف القطر نسبةً للارتفاع
			var tint := Color.WHITE
			match sp.palette:
				"foliage": tint = world.random_foliage()
				"rock": tint = world.random_rock()
			if k >= t.tall.size():
				tint = tint.darkened(0.1)
			tint.a = randf()
			_mm[k].set_instance_custom_data(j, tint)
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


## هل اصطدم اللاعب بشجرة أو صخرة؟ (نفس حساب النموذج للأشجار، وعمود للصخور)
func hit(p: Vector3) -> bool:
	for i in tree_count:
		if thidden[i]:
			continue
		var dx := tx[i] - p.x
		var dz := tz[i] - p.z
		if dx > _reach or dx < -_reach or dz > _reach or dz < -_reach:
			continue
		var h := th[i]
		if p.y > h:
			continue
		var d := sqrt(dx * dx + dz * dz)
		var r := tr[i]
		match _specs[tkind[i]].hit:
			Terrain.Hit.CONE:
				if p.y < h * 0.3 and d < 1.1:
					return true
				if p.y >= h * 0.2:
					var rr := r * (1.0 - (p.y - h * 0.2) / (h * 0.8))
					if d < rr * 0.8 + 0.4:
						return true
			Terrain.Hit.ROUND:
				if p.y < h * 0.55 and d < 1.0:
					return true
				var ey := (p.y - h * 0.66) / (h * 0.3)
				var ex := d / (r * 0.85 + 0.4)
				if ex * ex + ey * ey < 1.0:
					return true
			Terrain.Hit.COLUMN:
				var top := h * 0.92
				var rr := r * (0.92 if p.y < top else 0.6)
				if d < rr + 0.4:
					return true
	return false
