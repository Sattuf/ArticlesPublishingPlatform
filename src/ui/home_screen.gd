class_name HomeScreen
extends Control
## الشاشة الرئيسية: العنوان فوق عالم اللعبة المتحرك، زر «العب» الكبير،
## ومربعات للمتجر وهدية اليوم وألوان الجناحين. في الأعلى النجوم والشحنات والإعدادات.

signal play_pressed
signal store_pressed
signal daily_pressed
signal skins_pressed
signal settings_pressed

var continue_text := ""
var _stars: PanelContainer
var _charges: PanelContainer
var _daily_dot: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh() -> void:
	for c in get_children():
		c.queue_free()
	_shade(true)
	_shade(false)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(side, UiKit.PAD)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 40)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiKit.GAP)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)

	# الشريط العلوي
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stars = UiKit.chip("star", "%d/%d" % [SaveData.total_stars(), Worlds.max_stars()], UiKit.GOLD)
	top.add_child(_stars)
	var cb := Button.new()
	cb.flat = true
	cb.focus_mode = Control.FOCUS_NONE
	_charges = UiKit.chip("bolt", str(SaveData.charges), UiKit.CYAN)
	var plus := UiKit.icon("plus", 26, UiKit.GOLD)
	(_charges.get_child(0) as HBoxContainer).add_child(plus)
	_charges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cb.add_child(_charges)
	cb.custom_minimum_size = Vector2(150, 64)
	cb.pressed.connect(func(): store_pressed.emit())
	top.add_child(cb)
	top.add_child(UiKit.expand())
	var gear := UiKit.icon_button("gear")
	gear.pressed.connect(func(): settings_pressed.emit())
	top.add_child(gear)
	v.add_child(top)

	v.add_child(_vexpand(1.0))

	# الشعار: الطائر فوق الغابة واللهب خلفه وسلسلة الجواهر.
	var logo := TextureRect.new()
	logo.texture = load("res://assets/icon_512.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(260, 260)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(logo)

	# العنوان
	var title := UiKit.label(tr("APP_TITLE"), 96, UiKit.GOLD, true)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.add_theme_constant_override("shadow_outline_size", 10)
	v.add_child(title)
	var tag := UiKit.label(tr("HOME_TAGLINE"), 28, Color(UiKit.INK, 0.92), false, true)
	tag.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	tag.add_theme_constant_override("shadow_offset_y", 2)
	var tm := MarginContainer.new()
	for side in ["margin_left", "margin_right"]:
		tm.add_theme_constant_override(side, 40)
	tm.add_child(tag)
	tm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tm)

	v.add_child(_vexpand(1.4))

	# زر اللعب
	var pc := CenterContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var play := UiKit.big_button(tr("PLAY"), "play", false, 44)
	play.custom_minimum_size = Vector2(520, 124)
	var ps := UiKit.box(UiKit.GOLD, 62, 0, UiKit.LINE, 18)
	ps.shadow_color = Color(0, 0, 0, 0.35)
	ps.shadow_size = 12
	ps.shadow_offset = Vector2(0, 6)
	play.add_theme_stylebox_override("normal", ps)
	var pp := ps.duplicate() as StyleBoxFlat
	pp.bg_color = UiKit.GOLD.darkened(0.12)
	play.add_theme_stylebox_override("pressed", pp)
	play.add_theme_stylebox_override("hover", ps)
	play.pressed.connect(func(): play_pressed.emit())
	pc.add_child(play)
	v.add_child(pc)
	_pulse(play)
	if continue_text != "":
		var ct := UiKit.label(continue_text, 26, Color(UiKit.INK, 0.9))
		ct.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		v.add_child(ct)

	v.add_child(UiKit.spacer(12))

	# المربعات الثلاثة
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", UiKit.GAP)
	tiles.alignment = BoxContainer.ALIGNMENT_CENTER
	tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tiles.add_child(_tile("bag", tr("STORE"), UiKit.GOLD, func(): store_pressed.emit()))
	var daily := _tile("gift", tr("DAILY"), UiKit.GREEN, func(): daily_pressed.emit())
	if Daily.can_claim():
		_daily_dot = Panel.new()
		_daily_dot.add_theme_stylebox_override("panel", UiKit.box(Color("#ff5a4a"), 14, 3, UiKit.INK))
		_daily_dot.size = Vector2(28, 28)
		_daily_dot.position = Vector2(12, 12)
		_daily_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		daily.add_child(_daily_dot)
		_pulse(daily, 0.04)
	tiles.add_child(daily)
	tiles.add_child(_tile("wing", tr("SKINS_TITLE"), UiKit.PURPLE, func(): skins_pressed.emit()))
	v.add_child(tiles)


func _vexpand(ratio: float) -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _tile(icon_name: String, text: String, color: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(208, 176)
	var st := UiKit.box(UiKit.PANEL, 32, 2, Color(color, 0.45))
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	var sp := st.duplicate() as StyleBoxFlat
	sp.bg_color = UiKit.PANEL.lightened(0.12)
	b.add_theme_stylebox_override("pressed", sp)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UiKit.icon(icon_name, 64, color))
	v.add_child(UiKit.label(text, 26, UiKit.INK, true))
	b.add_child(v)
	b.pressed.connect(func():
		Sfx.play("click")
		cb.call())
	return b


func _pulse(c: Control, amount := 0.03) -> void:
	c.resized.connect(func(): c.pivot_offset = c.size / 2.0)
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2.ONE * (1.0 + amount), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)


## تعتيم خفيف أعلى وأسفل الشاشة حتى يُقرأ النص فوق السماء والأشجار.
func _shade(top: bool) -> void:
	var g := Gradient.new()
	var c := Color(0.02, 0.07, 0.06)
	g.set_color(0, Color(c, 0.75 if top else 0.0))
	g.set_color(1, Color(c, 0.0 if top else 0.85))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 4
	t.height = 64
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if top:
		r.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		r.anchor_bottom = 0.5
	else:
		r.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		r.anchor_top = 0.45
	r.offset_top = 0
	r.offset_bottom = 0
	add_child(r)
