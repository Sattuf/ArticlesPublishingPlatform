class_name UiKit
extends RefCounted
## ألوان الواجهة وأدوات صغيرة لصنع العناصر (لوحات، نصوص، أزرار) بنفس الشكل في كل مكان.

const INK := Color("#fff8e6")
const GOLD := Color("#ffc93c")
const CYAN := Color("#4fe3ff")
const GREEN := Color("#5dffa0")
const PURPLE := Color("#e9a3ff")
const RED := Color("#ff8a7a")
const STORM := Color("#c9c2ff")
const PANEL := Color(0.035, 0.118, 0.102, 0.9)
const LINE := Color(1.0, 0.97, 0.9, 0.16)
const DARK := Color("#2a1d00")
const NODE := Color("#1f5a47")


static func box(color: Color, radius := 28, border := 0, border_color := LINE, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	s.corner_detail = 10
	return s


static func label(text: String, size := 28, color := INK, bold := false, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.theme_type_variation = &"BoldLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, ghost := false, size := 32) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 92)
	b.focus_mode = Control.FOCUS_NONE
	if ghost:
		b.theme_type_variation = &"GhostButton"
	b.add_theme_font_size_override("font_size", size)
	return b


## لوحة صغيرة شبه شفافة (مثل .pill في النموذج).
static func pill(pad := 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(PANEL, 26, 2, LINE, pad))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## شاشة فوق اللعبة: خلفية معتمة + بطاقة في الوسط يمكن تمريرها إذا طالت.
## ترجع البطاقة (VBoxContainer) لتضيف فيها المحتوى.
static func overlay(parent: Control, width := 660.0) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.086, 0.075, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var holder := VBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	scroll.add_child(holder)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size.x = width
	var m := MarginContainer.new()
	for side in ["margin_top", "margin_bottom"]:
		m.add_theme_constant_override(side, 24)
	m.add_child(card)
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)
	return v


static func row(sep := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", sep)
	return h


static func stars_text(n: int, total := 3) -> String:
	return "★".repeat(n) + "☆".repeat(maxi(0, total - n))
