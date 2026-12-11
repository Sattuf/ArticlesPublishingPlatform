class_name Terrain
extends RefCounted
## أشكال التضاريس لكل العوالم (مقاس الوحدة: الارتفاع 1، نصف القطر 1).
## كل عالم يختار 4 أنواع: نوعان طويلان يصطدم بهما الطائر، ونوعان للزينة على الأرض.
## ألفا لون الرأس: 1 = أوراق (تتلوّن وتتمايل)، 0.5 = صخر يتلوّن، 0 = لون ثابت.

enum Hit { NONE, CONE, ROUND, COLUMN }


## وصف نوع واحد: شكله وحجمه وكيف نصطدم به.
static func spec(mesh: ArrayMesh, share: float, h: Vector2, r: Vector2, hit: Hit, palette := "foliage", shadow := true) -> Dictionary:
	return {"mesh": mesh, "share": share, "h": h, "r": r, "hit": hit, "palette": palette, "shadow": shadow}


static func _g(v: float, a := 1.0) -> Color:
	return Color(v, v, v, a)


# ---------- الغابة ----------

static func pine(trunk: Color, tiers := 3) -> ArrayMesh:
	var k := MeshKit.new()
	k.add(MeshKit.cyl(0.05, 0.09, 0.3, 6), MeshKit.xf(Vector3(0, 0.15, 0)), Color(trunk, 0.0))
	for t in tiers:
		var f := float(t) / tiers
		var y := 0.2 + f * 0.56
		var w := 1.0 - f * 0.62
		var hh := 0.44 - f * 0.1
		var shade := 1.0 - f * 0.2
		k.add(MeshKit.cyl(0.0, w, hh, 8), MeshKit.xf(Vector3(0, y + hh / 2.0, 0), Vector3(0, t * 0.7, 0)), _g(shade))
		# حافة سفلية أغمق تعطي عمقاً للطبقات
		k.add(MeshKit.cyl(w * 0.98, w * 0.86, 0.035, 8), MeshKit.xf(Vector3(0, y + 0.01, 0), Vector3(0, t * 0.7, 0)), _g(shade * 0.72))
	return k.commit()


static func round_tree(trunk: Color) -> ArrayMesh:
	var k := MeshKit.new()
	var tc := Color(trunk, 0.0)
	k.add(MeshKit.cyl(0.06, 0.11, 0.6, 6), MeshKit.xf(Vector3(0, 0.3, 0)), tc)
	k.add(MeshKit.cyl(0.025, 0.045, 0.3, 5), MeshKit.xf(Vector3(0.12, 0.5, 0), Vector3(0, 0, -0.7)), tc)
	var blobs := [
		[Vector3(0, 0.64, 0), Vector3(1.0, 0.3, 1.0), 0.95],
		[Vector3(0.42, 0.6, 0.22), Vector3(0.62, 0.24, 0.62), 0.85],
		[Vector3(-0.38, 0.62, -0.26), Vector3(0.58, 0.24, 0.58), 0.9],
		[Vector3(-0.1, 0.6, 0.45), Vector3(0.5, 0.2, 0.5), 0.82],
		[Vector3(0.05, 0.84, 0.02), Vector3(0.62, 0.2, 0.62), 1.08],
	]
	for b: Array in blobs:
		k.add(MeshKit.sphere(1.0, 9, 6), MeshKit.xf(b[0], Vector3.ZERO, b[1]), _g(b[2]))
	return k.commit()


static func bush() -> ArrayMesh:
	var k := MeshKit.new()
	k.add(MeshKit.sphere(0.5, 7, 4), MeshKit.xf(Vector3(0, 0.35, 0), Vector3.ZERO, Vector3(1.0, 0.75, 1.0)), _g(0.95))
	k.add(MeshKit.sphere(0.35, 6, 4), MeshKit.xf(Vector3(0.35, 0.25, 0.1)), _g(0.85))
	k.add(MeshKit.sphere(0.32, 6, 4), MeshKit.xf(Vector3(-0.3, 0.22, -0.15)), _g(1.0))
	return k.commit()


static func rock(col: Color, tinted := false) -> ArrayMesh:
	var a := 0.5 if tinted else 0.0
	var k := MeshKit.new()
	k.add(MeshKit.sphere(0.5, 5, 3), MeshKit.xf(Vector3(0, 0.15, 0), Vector3(0.2, 0, 0.1), Vector3(1.0, 0.6, 0.8)), Color(col, a))
	k.add(MeshKit.sphere(0.3, 5, 3), MeshKit.xf(Vector3(0.35, 0.08, 0.2)), Color(col.darkened(0.15), a))
	return k.commit()


# ---------- الجبال الثلجية ----------

## صخرة جبلية حادة (للزينة) بثلج على قمتها.
static func boulder(col: Color) -> ArrayMesh:
	var k := MeshKit.new()
	k.add(MeshKit.cyl(0.25, 0.6, 0.7, 5), MeshKit.xf(Vector3(0, 0.35, 0), Vector3(0.1, 0.3, 0.05)), Color(col, 0.5))
	k.add(MeshKit.cyl(0.0, 0.35, 0.5, 5), MeshKit.xf(Vector3(0.3, 0.25, 0.2), Vector3(0, 0.8, 0.2)), Color(col.darkened(0.1), 0.5))
	return k.commit()


## شجرة بتولا عارية بأغصان رفيعة وتاج صغير.
static func birch() -> ArrayMesh:
	var k := MeshKit.new()
	var bark := Color("#e8e4da", 0.0)
	var dark := Color("#3a342e", 0.0)
	k.add(MeshKit.cyl(0.035, 0.06, 0.75, 6), MeshKit.xf(Vector3(0, 0.375, 0)), bark)
	for y in [0.18, 0.36, 0.55]:
		k.add(MeshKit.box(Vector3(0.07, 0.015, 0.07)), MeshKit.xf(Vector3(0, y, 0), Vector3(0, y * 9.0, 0)), dark)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		k.add(MeshKit.cyl(0.01, 0.025, 0.35, 4), MeshKit.xf(Vector3(cos(a) * 0.1, 0.62, sin(a) * 0.1), Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7)), bark)
	for b: Array in [[Vector3(0, 0.8, 0), 0.55, 1.0], [Vector3(0.22, 0.7, 0.1), 0.38, 0.9], [Vector3(-0.2, 0.72, -0.12), 0.36, 0.95]]:
		k.add(MeshKit.sphere(b[1], 7, 5), MeshKit.xf(b[0], Vector3.ZERO, Vector3(1, 0.7, 1)), _g(b[2]))
	return k.commit()


# ---------- وديان الصحراء ----------

## هضبة صخرية بطبقات ملوّنة (عمود عريض مسطّح القمة).
static func mesa() -> ArrayMesh:
	var k := MeshKit.new()
	var layers := [[0.0, 0.3, 1.0, 0.92, 0.85], [0.3, 0.32, 0.92, 0.84, 1.0], [0.62, 0.3, 0.84, 0.8, 0.9], [0.92, 0.08, 0.8, 0.82, 1.08]]
	for l: Array in layers:
		k.add(MeshKit.cyl(l[3], l[2], l[1], 7), MeshKit.xf(Vector3(0, l[0] + l[1] / 2.0, 0), Vector3(0, l[0] * 2.0, 0)), _g(l[4], 0.5))
	# كتل متساقطة عند القاعدة
	k.add(MeshKit.box(Vector3(0.4, 0.12, 0.3)), MeshKit.xf(Vector3(0.95, 0.06, 0.3), Vector3(0, 0.4, 0.2)), _g(0.8, 0.5))
	return k.commit()


## عمود صخري رفيع (مدخنة جنية).
static func spire() -> ArrayMesh:
	var k := MeshKit.new()
	k.add(MeshKit.cyl(0.7, 1.0, 0.35, 6), MeshKit.xf(Vector3(0, 0.175, 0)), _g(0.86, 0.5))
	k.add(MeshKit.cyl(0.5, 0.72, 0.4, 6), MeshKit.xf(Vector3(0, 0.55, 0), Vector3(0, 0.5, 0)), _g(1.0, 0.5))
	k.add(MeshKit.cyl(0.62, 0.48, 0.12, 6), MeshKit.xf(Vector3(0, 0.81, 0)), _g(0.8, 0.5))
	k.add(MeshKit.cyl(0.25, 0.6, 0.12, 6), MeshKit.xf(Vector3(0, 0.93, 0), Vector3(0, 0.3, 0)), _g(1.05, 0.5))
	return k.commit()


## صبّار بذراعين (للزينة، لونه ثابت).
static func cactus() -> ArrayMesh:
	var k := MeshKit.new()
	var g := Color("#4f8a3c", 0.0)
	var g2 := Color("#3f7431", 0.0)
	k.add(MeshKit.cyl(0.12, 0.14, 1.0, 8), MeshKit.xf(Vector3(0, 0.5, 0)), g)
	k.add(MeshKit.sphere(0.12, 8, 4), MeshKit.xf(Vector3(0, 1.0, 0)), g)
	for sd in [-1.0, 1.0]:
		var y := 0.45 if sd < 0 else 0.6
		k.add(MeshKit.cyl(0.07, 0.07, 0.22, 6), MeshKit.xf(Vector3(sd * 0.2, y, 0), Vector3(0, 0, PI / 2.0)), g2)
		k.add(MeshKit.cyl(0.07, 0.08, 0.32, 6), MeshKit.xf(Vector3(sd * 0.3, y + 0.16, 0)), g2)
		k.add(MeshKit.sphere(0.07, 6, 3), MeshKit.xf(Vector3(sd * 0.3, y + 0.32, 0)), g2)
	k.add(MeshKit.sphere(0.04, 5, 3), MeshKit.xf(Vector3(0.02, 1.1, 0)), Color("#ff6f9a", 0.0))
	return k.commit()


## عشب صحراوي جاف (للزينة).
static func dry_grass() -> ArrayMesh:
	var k := MeshKit.new()
	for i in 7:
		var a := i * TAU / 7.0
		k.add(MeshKit.cyl(0.0, 0.08, 0.9, 3), MeshKit.xf(Vector3(cos(a) * 0.15, 0.4, sin(a) * 0.15), Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)), _g(0.9 + (i % 3) * 0.06))
	return k.commit()
