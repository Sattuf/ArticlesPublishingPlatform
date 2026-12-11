class_name Icon
extends Control
## أيقونات مرسومة بالكود (بلا ملفات صور): واضحة على كل المقاسات.
## الرسم على شبكة 24×24 ثم يُكبَّر لحجم العنصر.

var icon := "star":
	set(v):
		icon = v
		queue_redraw()
var color := UiKit.INK:
	set(v):
		color = v
		queue_redraw()
var mirror := false  ## نقلب السهم في العربية (اتجاه "رجوع" معكوس)


func _init(name := "star", px := 40.0, col := UiKit.INK) -> void:
	icon = name
	color = col
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _p(x: float, y: float) -> Vector2:
	var s := minf(size.x, size.y) / 24.0
	var o := (size - Vector2(24, 24) * s) / 2.0
	if mirror:
		x = 24.0 - x
	return o + Vector2(x, y) * s


func _poly(pts: Array, c := color) -> void:
	var arr := PackedVector2Array()
	for p: Vector2 in pts:
		arr.append(_p(p.x, p.y))
	draw_colored_polygon(arr, c)


func _line(pts: Array, w := 2.4, c := color) -> void:
	var arr := PackedVector2Array()
	for p: Vector2 in pts:
		arr.append(_p(p.x, p.y))
	draw_polyline(arr, c, w * minf(size.x, size.y) / 24.0, true)


func _circle(cx: float, cy: float, r: float, c := color, filled := true, w := 2.4) -> void:
	var s := minf(size.x, size.y) / 24.0
	if filled:
		draw_circle(_p(cx, cy), r * s, c, true, -1.0, true)
	else:
		draw_arc(_p(cx, cy), r * s, 0, TAU, 32, c, w * s, true)


func _star_pts(cx: float, cy: float, ro: float, ri: float) -> Array:
	var pts := []
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var r := ro if i % 2 == 0 else ri
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	return pts


func _draw() -> void:
	var V := func(x, y): return Vector2(x, y)
	match icon:
		"star":
			_poly(_star_pts(12, 12.8, 11, 4.6))
		"star_empty":
			var pts := _star_pts(12, 12.8, 11, 4.6)
			pts.append(pts[0])
			_line(pts, 1.8)
		"bolt":
			_poly([V.call(14, 1), V.call(4, 14), V.call(11, 14), V.call(9, 23), V.call(20, 9), V.call(13, 9)])
		"pause":
			_poly([V.call(6, 4), V.call(10, 4), V.call(10, 20), V.call(6, 20)])
			_poly([V.call(14, 4), V.call(18, 4), V.call(18, 20), V.call(14, 20)])
		"play":
			_poly([V.call(7, 4), V.call(20, 12), V.call(7, 20)])
		"back":
			_line([V.call(15, 4), V.call(7, 12), V.call(15, 20)], 3.2)
		"close":
			_line([V.call(6, 6), V.call(18, 18)], 3.0)
			_line([V.call(18, 6), V.call(6, 18)], 3.0)
		"check":
			_line([V.call(4, 13), V.call(10, 18), V.call(20, 6)], 3.2)
		"plus":
			_line([V.call(12, 5), V.call(12, 19)], 3.2)
			_line([V.call(5, 12), V.call(19, 12)], 3.2)
		"lock":
			_line([V.call(8, 11), V.call(8, 7.5), V.call(9.5, 4.5), V.call(12, 3.6), V.call(14.5, 4.5), V.call(16, 7.5), V.call(16, 11)], 2.4)
			_poly([V.call(5, 10.5), V.call(19, 10.5), V.call(19, 21), V.call(5, 21)])
			_circle(12, 15.2, 1.6, Color(0, 0, 0, 0.45))
		"gear":
			for i in 8:
				var a := i * TAU / 8.0
				var c := Vector2(12 + cos(a) * 8.6, 12 + sin(a) * 8.6)
				var t := Vector2(-sin(a), cos(a)) * 2.0
				var n := Vector2(cos(a), sin(a)) * 2.4
				_poly([c - t - n, c + t - n, c + t + n, c - t + n])
			_circle(12, 12, 7.6)
			_circle(12, 12, 3.0, Color(0, 0, 0, 0.55))
		"bag":
			_line([V.call(8.5, 9), V.call(8.5, 6), V.call(10, 3.8), V.call(12, 3.2), V.call(14, 3.8), V.call(15.5, 6), V.call(15.5, 9)], 2.2)
			_poly([V.call(4, 8), V.call(20, 8), V.call(19, 21), V.call(5, 21)])
		"gift":
			_poly([V.call(3, 8), V.call(21, 8), V.call(21, 12), V.call(3, 12)])
			_poly([V.call(5, 12.5), V.call(19, 12.5), V.call(19, 21), V.call(5, 21)])
			var d := Color(0, 0, 0, 0.35)
			_poly([V.call(10.8, 8), V.call(13.2, 8), V.call(13.2, 21), V.call(10.8, 21)], d)
			_line([V.call(12, 8), V.call(8, 3.5), V.call(5.5, 5), V.call(7, 8), V.call(12, 8)], 2.0)
			_line([V.call(12, 8), V.call(16, 3.5), V.call(18.5, 5), V.call(17, 8), V.call(12, 8)], 2.0)
		"wing":
			_poly([V.call(3, 18), V.call(6, 10), V.call(12, 5), V.call(21, 3), V.call(18, 8), V.call(20, 9), V.call(15, 13), V.call(17, 14), V.call(11, 17), V.call(12, 18.5), V.call(6, 19.5)])
		"eye":
			var pts := []
			for i in 17:
				var a := PI * i / 16.0
				pts.append(Vector2(12 - cos(a) * 10, 12 - sin(a) * 6))
			for i in range(1, 16):
				var a := PI * i / 16.0
				pts.append(Vector2(12 + cos(a) * 10, 12 + sin(a) * 6))
			_poly(pts)
			_circle(12, 12, 4.0, Color("#0b2420"))
			_circle(12, 12, 1.8, color)
		"camera":
			# طائر صغير من الخلف (منظور الشخص الثالث)
			_poly([V.call(2, 12), V.call(9, 9), V.call(12, 10), V.call(15, 9), V.call(22, 12), V.call(15, 12), V.call(12, 14), V.call(9, 12)])
			_circle(12, 9, 2.6)
			_line([V.call(12, 15), V.call(12, 21)], 1.8, Color(color, 0.6))
		"crown":
			_poly([V.call(3, 8), V.call(8, 13), V.call(12, 5), V.call(16, 13), V.call(21, 8), V.call(19, 19), V.call(5, 19)])
		"wind":
			_line([V.call(3, 9), V.call(15, 9), V.call(17.5, 7.5), V.call(17.5, 5), V.call(15, 4), V.call(13, 5.5)], 2.2)
			_line([V.call(3, 14), V.call(19, 14), V.call(21, 16), V.call(20, 18.5), V.call(17.5, 18.5)], 2.2)
			_line([V.call(5, 19), V.call(11, 19)], 2.2)
		"bat":
			_poly([V.call(12, 9), V.call(16, 6), V.call(22, 7), V.call(20, 11), V.call(18, 10.5), V.call(16, 14), V.call(13, 12.5), V.call(12, 15),
				V.call(11, 12.5), V.call(8, 14), V.call(6, 10.5), V.call(4, 11), V.call(2, 7), V.call(8, 6)])
		"arrow":
			# سهم يشير للأعلى (يُدار بالكود)
			_poly([V.call(12, 2), V.call(20, 12), V.call(14.5, 12), V.call(14.5, 22), V.call(9.5, 22), V.call(9.5, 12), V.call(4, 12)])
		"globe":
			_circle(12, 12, 9.5, color, false, 2.0)
			_line([V.call(2.5, 12), V.call(21.5, 12)], 1.8)
			var pts := []
			for i in 17:
				var a := -PI / 2.0 + PI * i / 16.0
				pts.append(Vector2(12 + cos(a) * 4.5, 12 + sin(a) * 9.5))
			_line(pts, 1.8)
			var pts2 := []
			for i in 17:
				var a := PI / 2.0 + PI * i / 16.0
				pts2.append(Vector2(12 + cos(a) * 4.5, 12 + sin(a) * 9.5))
			_line(pts2, 1.8)
		"restore":
			var pts := []
			for i in 25:
				var a := deg_to_rad(-60.0 + i * 12.5)
				pts.append(Vector2(12 + cos(a) * 8, 12 + sin(a) * 8))
			_line(pts, 2.4)
			_poly([V.call(16, 2.5), V.call(20.5, 6.5), V.call(14.5, 8)])
		_:
			_circle(12, 12, 8)
