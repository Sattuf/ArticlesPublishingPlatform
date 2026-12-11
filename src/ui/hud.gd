class_name Hud
extends Control
## واجهة اللعب: الطاقة والنقاط والشحنات في الأعلى، البوصلة، مقياس الارتفاع،
## شريط التقدّم في الأسفل، وزر «أنقذني» عند الخطر.

signal rescue_pressed
signal pause_pressed
signal view_pressed

var _energy: ProgressBar
var _energy_fill: StyleBoxFlat
var _speed: Label
var _score: Label
var _charges: Label
var _view_btn: Button
var _pause_btn: Button
var _compass: CompassIcon
var _dist: Label
var _combo: Label
var _pop: Label
var _pop_tween: Tween
var _alt: Altimeter
var _band: Label
var _alt_m: Label
var _level: Label
var _prog: ProgressBar
var _prog_pct: Label
var _hurt: TextureRect
var _danger: TextureRect
var _rescue: Button
var _hazard: PanelContainer
var _hazard_icon: Icon
var _hazard_text: Label
var _last := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# المواضع هنا محسوبة من اليسار (LTR)، والصفوف تأخذ اتجاه اللغة وحدها.
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	var dir := Game.direction()
	_hurt = _vignette(Color(0.86, 0.16, 0.12, 0.7), 0.45)
	_danger = _vignette(Color(0.55, 0.12, 0.67, 0.75), 0.4)

	# الشريط العلوي
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 20
	top.offset_right = -20
	top.offset_top = 16
	top.add_theme_constant_override("separation", 12)
	top.layout_direction = dir
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)

	var ep := UiKit.pill(12)
	ep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 4)
	var er := HBoxContainer.new()
	var el := UiKit.label(tr("HUD_ENERGY"), 22)
	el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	el.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_speed = UiKit.label(tr("HUD_KMH") % 0, 22)
	er.add_child(el)
	er.add_child(_speed)
	ev.add_child(er)
	_energy = ProgressBar.new()
	_energy.show_percentage = false
	_energy.custom_minimum_size.y = 18
	_energy_fill = UiKit.box(UiKit.GOLD, 10)
	_energy.add_theme_stylebox_override("fill", _energy_fill)
	_energy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ev.add_child(_energy)
	ep.add_child(ev)
	top.add_child(ep)

	_score = _stat(top, tr("END_SCORE"), UiKit.INK)
	_charges = _stat(top, "", UiKit.CYAN, "bolt")
	_view_btn = UiKit.icon_button("eye", 84)
	_view_btn.pressed.connect(func(): view_pressed.emit())
	top.add_child(_view_btn)
	_pause_btn = UiKit.icon_button("pause", 84)
	_pause_btn.pressed.connect(func(): pause_pressed.emit())
	top.add_child(_pause_btn)

	# البوصلة
	var cp := UiKit.pill(6)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 10)
	_compass = CompassIcon.new()
	ch.add_child(_compass)
	_dist = UiKit.label(tr("HUD_VILLAGE") % 0, 26)
	ch.add_child(_dist)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 6
	ch.add_child(spacer)
	ch.layout_direction = dir
	cp.add_child(ch)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cc.offset_top = 124
	cc.offset_bottom = 196
	cc.add_child(cp)
	add_child(cc)

	# تحذير خطر العالم (هبّة رياح / خفافيش)
	_hazard = UiKit.pill(8)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 10)
	hh.layout_direction = dir
	_hazard_icon = UiKit.icon("wind", 44, UiKit.CYAN)
	hh.add_child(_hazard_icon)
	_hazard_text = UiKit.label("", 26, UiKit.INK, true)
	hh.add_child(_hazard_text)
	hh.add_child(UiKit.spacer(0, 6))
	_hazard.add_child(hh)
	var hc := CenterContainer.new()
	hc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hc.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hc.offset_top = 206
	hc.offset_bottom = 272
	hc.add_child(_hazard)
	add_child(hc)
	_hazard.visible = false

	_combo = UiKit.label("", 36, UiKit.GOLD, true)
	_combo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_combo.offset_top = 284
	_combo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	add_child(_combo)

	_pop = UiKit.label("", 50, Color.WHITE, true)
	_pop.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	_pop.anchor_top = 0.38
	_pop.anchor_bottom = 0.38
	_pop.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_pop.add_theme_constant_override("shadow_offset_y", 3)
	_pop.modulate.a = 0.0
	add_child(_pop)

	# مقياس الارتفاع (على اليمين، بداية السطر في العربية)
	var av := VBoxContainer.new()
	av.anchor_left = 1.0
	av.anchor_right = 1.0
	av.anchor_top = 0.3
	av.anchor_bottom = 0.66
	av.offset_left = -150
	av.offset_right = -8
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band = UiKit.label("", 19, UiKit.INK, true)
	_band.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	av.add_child(_band)
	_alt = Altimeter.new()
	_alt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	av.add_child(_alt)
	_alt_m = UiKit.label(tr("HUD_M") % 0, 22)
	_alt_m.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	av.add_child(_alt_m)
	add_child(av)

	# شريط التقدّم
	var pr := HBoxContainer.new()
	pr.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pr.offset_left = 24
	pr.offset_right = -24
	pr.offset_top = -50
	pr.offset_bottom = -16
	pr.add_theme_constant_override("separation", 16)
	pr.layout_direction = dir
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level = UiKit.label("", 22)
	pr.add_child(_level)
	_prog = ProgressBar.new()
	_prog.show_percentage = false
	_prog.custom_minimum_size.y = 12
	_prog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prog.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prog.add_theme_stylebox_override("fill", UiKit.box(Color("#bff3d4"), 8))
	_prog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pr.add_child(_prog)
	_prog_pct = UiKit.label("0%", 22)
	pr.add_child(_prog_pct)
	for l in [_level, _prog_pct]:
		(l as Label).add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	add_child(pr)

	# زر الإنقاذ
	_rescue = Button.new()
	_rescue.text = tr("HUD_RESCUE")
	_rescue.focus_mode = Control.FOCUS_NONE
	_rescue.add_theme_font_size_override("font_size", 38)
	var rs := UiKit.box(UiKit.CYAN, 56, 0, UiKit.LINE, 22)
	rs.content_margin_left = 48
	rs.content_margin_right = 48
	for s in ["normal", "hover", "pressed"]:
		_rescue.add_theme_stylebox_override(s, rs)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		_rescue.add_theme_color_override(c, Color("#032a33"))
	_rescue.custom_minimum_size.y = 104
	_rescue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_rescue.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rescue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_rescue.offset_bottom = -84
	_rescue.button_down.connect(func(): rescue_pressed.emit())
	_rescue.visible = false
	add_child(_rescue)


func _vignette(color: Color, inner: float) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.0))
	g.set_color(1, color)
	g.add_point(inner, Color(color, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 1.0)
	t.width = 128
	t.height = 128
	var r := TextureRect.new()
	r.texture = t
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	add_child(r)
	return r


func _stat(parent: Control, caption: String, color: Color, icon_name := "") -> Label:
	var p := UiKit.pill(8)
	p.custom_minimum_size = Vector2(104, 84)
	var b := UiKit.label("0", 34, color, true)
	if icon_name != "":
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 2)
		h.add_child(UiKit.icon(icon_name, 32, color))
		h.add_child(b)
		p.add_child(h)
	else:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -8)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(b)
		v.add_child(UiKit.label(caption, 20, Color(UiKit.INK, 0.8)))
		p.add_child(v)
	parent.add_child(p)
	return b


## هل هذه النقطة فوق زر؟ (حتى لا يبدأ التوجيه عند لمس الأزرار)
func blocks(p: Vector2) -> bool:
	for b: Control in [_rescue, _pause_btn, _view_btn]:
		if b.is_visible_in_tree() and b.get_global_rect().grow(8).has_point(p):
			return true
	return false


func set_view_label(fp: bool) -> void:
	# الأيقونة تُظهر المنظور الذي ستنتقل إليه
	(_view_btn.get_child(0) as Icon).icon = "camera" if fp else "eye"


func reset(w: GameWorld) -> void:
	_level.text = "%d. %s" % [w.level_index + 1, w.cfg.name]
	_combo.modulate.a = 0.0
	_pop.modulate.a = 0.0
	_hurt.modulate.a = 0.0
	_danger.modulate.a = 0.0
	_last = ""
	_hazard.visible = false
	set_view_label(SaveData.data.view == "fp")


func pop(text: String, color: Color) -> void:
	_pop.text = text
	_pop.add_theme_color_override("font_color", color)
	_pop.pivot_offset = _pop.size / 2.0
	if _pop_tween:
		_pop_tween.kill()
	_pop.modulate.a = 1.0
	_pop.scale = Vector2.ONE * 1.2
	_pop.position.y = get_viewport_rect().size.y * 0.38 - _pop.size.y / 2.0
	_pop_tween = create_tween().set_parallel()
	_pop_tween.tween_property(_pop, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	_pop_tween.tween_property(_pop, "scale", Vector2.ONE, 0.9)
	_pop_tween.tween_property(_pop, "position:y", _pop.position.y - 90.0, 0.9).set_ease(Tween.EASE_OUT)


func update_from(w: GameWorld, t: float) -> void:
	_energy.value = w.energy
	_energy_fill.bg_color = Color("#e8473d") if w.energy < 25.0 else UiKit.GOLD
	_compass.angle = w.compass_angle()
	_alt.set_values(w.pos.y, w.ceiling)
	_hurt.modulate.a = minf(1.0, w.hurt)
	_danger.modulate.a = lerpf(_danger.modulate.a, w.danger_amount() * 0.9, 0.2)
	_rescue.visible = w.state == GameWorld.State.PLAY and w.rescue_visible()
	if _rescue.visible:
		var hot := w.rescue_hot()
		_rescue.pivot_offset = _rescue.size / 2.0
		_rescue.scale = Vector2.ONE * (1.0 + 0.08 * absf(sin(t * 4.5)) if hot else 1.0)
		_rescue.modulate = Color(1.3, 1.3, 1.3) if hot and fmod(t, 0.7) < 0.35 else Color.WHITE

	_update_hazard(w, t)

	# النصوص تتغيّر فقط عند الحاجة (توفير للأداء)
	var spd := roundi(w.speed * 3.6)
	var pr := roundi(w.progress() * 100.0)
	var key := "%d|%d|%d|%d|%d|%s|%d|%d" % [w.score, roundi(w.village_dist), w.combo, spd, roundi(w.pos.y), w.band_name(), SaveData.charges, pr]
	if key == _last:
		return
	_last = key
	_score.text = str(w.score)
	_charges.text = str(SaveData.charges)
	_dist.text = tr("HUD_VILLAGE") % roundi(w.village_dist)
	_speed.text = tr("HUD_KMH") % spd
	_band.text = w.band_name()
	_alt_m.text = tr("HUD_M") % roundi(w.pos.y)
	_prog.value = pr
	_prog_pct.text = "%d%%" % pr
	_rescue.text = "%s (%d)" % [tr("HUD_RESCUE"), SaveData.charges]
	if w.combo >= 4:
		_combo.text = "%s  (%d)" % [tr("HUD_COMBO") % mini(5, 1 + w.combo / 4), w.combo]
		_combo.modulate.a = 1.0
	else:
		_combo.modulate.a = 0.0


func _update_hazard(w: GameWorld, t: float) -> void:
	var info := w.hazard_info()
	_hazard.visible = not info.is_empty()
	if info.is_empty():
		return
	if info.kind == "wind":
		_hazard_icon.icon = "arrow"
		_hazard_icon.pivot_offset = _hazard_icon.size / 2.0
		_hazard_icon.rotation = info.angle
		_hazard_icon.color = UiKit.CYAN
		_hazard_text.text = tr("HUD_WIND")
		var flash: bool = info.warning and fmod(t, 0.4) < 0.2
		_hazard.modulate = Color(1.4, 1.4, 1.4) if flash else Color.WHITE
	else:
		_hazard_icon.icon = "bat"
		_hazard_icon.rotation = 0.0
		_hazard_icon.color = UiKit.RED
		_hazard_text.text = tr("HUD_BATS")
		_hazard.modulate = Color(1.3, 1.1, 1.1) if fmod(t, 0.5) < 0.25 else Color.WHITE
