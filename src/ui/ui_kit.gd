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
const GATE := Color("#ff8a3c")
const SUB := Color(1.0, 0.97, 0.9, 0.78)   ## نص ثانوي

# مقاسات ثابتة لكل الشاشات (شبكة 8 بكسل)
const PAD := 24
const GAP := 16
const TOUCH := 88   ## أصغر زر يُلمس براحة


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
	b.custom_minimum_size = Vector2(0, TOUCH + 4)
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
	dim.color = Color(0.02, 0.07, 0.062, 0.78)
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


## أيقونة مرسومة.
static func icon(name: String, px := 40.0, color := INK) -> Icon:
	var i := Icon.new(name, px, color)
	i.mirror = name == "back" and Game.is_rtl()
	return i


## زر دائري صغير بأيقونة (إيقاف، إعدادات، رجوع...).
static func icon_button(name: String, px := TOUCH, color := INK) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"PillButton"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(px, px)
	var ic := icon(name, px * 0.46, color)
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(ic)
	b.pressed.connect(func(): Sfx.play("click"))
	return b


## زر كبير بأيقونة ونص.
static func big_button(text: String, icon_name := "", ghost := false, size := 34) -> Button:
	var b := button(text, ghost, size)
	b.custom_minimum_size.y = 100
	if icon_name != "":
		b.icon = null
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 12)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.add_child(icon(icon_name, size * 1.05, INK if ghost else DARK))
		var l := label(text, size, INK if ghost else DARK, true)
		h.add_child(l)
		b.text = ""
		b.add_child(h)
	b.pressed.connect(func(): Sfx.play("click"))
	return b


## شريحة صغيرة: أيقونة + رقم (النجوم، الشحنات). ترجع اللوحة، والنص في meta "label".
static func chip(icon_name: String, text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var st := box(PANEL, 30, 2, LINE, 8)
	st.content_margin_left = 16
	st.content_margin_right = 20
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(icon(icon_name, 34, color))
	var l := label(text, 30, INK, true)
	h.add_child(l)
	p.add_child(h)
	p.set_meta("label", l)
	return p


static func spacer(h := 16.0, w := 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func expand() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## نص يبدأ من بداية السطر (يمين في العربية، يسار في الإنجليزية).
static func start_label(text: String, size := 28, color := INK, bold := false, wrap := false) -> Label:
	var l := label(text, size, color, bold, wrap)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


## شاشة كاملة بعنوان وزر رجوع ومحتوى قابل للتمرير. ترجع المحتوى (VBoxContainer).
static func screen(parent: Control, title: String, on_back: Callable, extra: Control = null) -> VBoxContainer:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.07, 0.062, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)
	var outer := VBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation", 8)
	parent.add_child(outer)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", GAP)
	var m := MarginContainer.new()
	for side in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(side, PAD)
	m.add_theme_constant_override("margin_top", 16)
	m.add_child(head)
	outer.add_child(m)
	var back := icon_button("back")
	back.pressed.connect(on_back)
	head.add_child(back)
	var t := start_label(title, 46, GOLD, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	if extra:
		head.add_child(extra)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var cm := MarginContainer.new()
	cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right"]:
		cm.add_theme_constant_override(side, PAD)
	cm.add_theme_constant_override("margin_bottom", 32)
	scroll.add_child(cm)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cm.add_child(v)
	return v


## رسالة قصيرة تظهر أعلى الشاشة ثم تختفي.
static func toast(parent: Control, text: String, color := INK, icon_name := "") -> void:
	var p := PanelContainer.new()
	var st := box(Color(0.02, 0.09, 0.08, 0.95), 34, 2, Color(color, 0.6), 14)
	st.content_margin_left = 26
	st.content_margin_right = 26
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if icon_name != "":
		h.add_child(icon(icon_name, 34, color))
	# عرض الرسالة = عرض نصها، وإذا طال النص يلتف على عرض ثابت (وإلا التفّ حرفاً حرفاً عمودياً)
	var l := label(text, 28, color, true, false)
	var max_w := 520.0 - (44.0 if icon_name != "" else 0.0)
	var text_w := Game.font_bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	if text_w > max_w:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = max_w
	h.add_child(l)
	p.add_child(h)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cc.offset_top = 130
	cc.offset_left = PAD
	cc.offset_right = -PAD
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(p)
	cc.z_index = 50
	parent.add_child(cc)
	cc.modulate.a = 0.0
	var tw := cc.create_tween()
	tw.tween_property(cc, "modulate:a", 1.0, 0.18)
	tw.tween_interval(2.2)
	tw.tween_property(cc, "modulate:a", 0.0, 0.35)
	tw.tween_callback(cc.queue_free)


## لوحة داخلية خفيفة (صندوق داخل بطاقة).
static func inset(color := Color(1, 1, 1, 0.06), pad := 16, radius := 24, border := 0, border_color := LINE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, radius, border, border_color, pad))
	return p
