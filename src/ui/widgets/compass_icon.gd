class_name CompassIcon
extends Control
## سهم البوصلة: يدور ليشير إلى القرية.

var angle := 0.0:
	set(v):
		angle = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(62, 62)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 2.0
	draw_circle(c, r, Color("#0b2420"))
	draw_arc(c, r, 0, TAU, 40, UiKit.GOLD, 2.5, true)
	var s := r / 16.0
	var pts := PackedVector2Array([Vector2(0, -13), Vector2(7, 5), Vector2(0, 1), Vector2(-7, 5)])
	for i in pts.size():
		pts[i] = c + (pts[i] * s).rotated(angle)
	draw_colored_polygon(pts, UiKit.GOLD)
