class_name Joystick
extends Control
## دائرة التحكم التي تظهر تحت إصبعك عند السحب.

const RING := 100.0
const KNOB := 40.0
var origin := Vector2.ZERO
var offset := Vector2.ZERO  ## من -1 إلى 1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func show_at(active: bool, o: Vector2, off: Vector2) -> void:
	visible = active
	origin = o
	offset = off
	queue_redraw()


func _draw() -> void:
	var o := origin - global_position
	draw_circle(o, RING, Color(1, 1, 1, 0.06))
	draw_arc(o, RING, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
	draw_circle(o + offset * 60.0, KNOB, Color(1, 1, 1, 0.4))
