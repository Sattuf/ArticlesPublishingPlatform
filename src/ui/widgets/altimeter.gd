class_name Altimeter
extends Control
## مقياس الارتفاع: عمود ملوّن (سماء في الأعلى، وحوش في الأسفل)، خط أحمر للسقف، ونقطة ذهبية لمكانك.

const MAX_H := 60.0
var height := 36.0
var ceiling := 58.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(h: float, c: float) -> void:
	if absf(h - height) > 0.05 or absf(c - ceiling) > 0.05:
		height = h
		ceiling = c
		queue_redraw()


func _draw() -> void:
	var w := 20.0
	var x := (size.x - w) / 2.0
	var rect := Rect2(x, 0, w, size.y)
	var cols := [Color(0.75, 0.91, 1.0, 0.33), Color(1, 1, 1, 0.13), Color(0.44, 0.75, 0.48, 0.27), Color(0.69, 0.19, 0.38, 0.4)]
	var stops := [0.0, 0.45, 0.8, 1.0]
	for i in 3:
		var y0: float = stops[i] * size.y
		var y1: float = stops[i + 1] * size.y
		var poly := PackedVector2Array([Vector2(x, y0), Vector2(x + w, y0), Vector2(x + w, y1), Vector2(x, y1)])
		draw_polygon(poly, PackedColorArray([cols[i], cols[i], cols[i + 1], cols[i + 1]]))
	draw_rect(rect, UiKit.LINE, false, 2.0)
	var cy := size.y * (1.0 - clampf(ceiling / MAX_H, 0.0, 1.0))
	draw_rect(Rect2(x - 12, cy - 2.5, w + 24, 5), UiKit.RED)
	var my := size.y * (1.0 - clampf(height / MAX_H, 0.0, 1.0))
	draw_circle(Vector2(size.x / 2.0, my), 16.0, Color(UiKit.GOLD, 0.35))
	draw_circle(Vector2(size.x / 2.0, my), 11.0, UiKit.GOLD)
