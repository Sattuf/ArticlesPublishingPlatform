class_name Panels
extends RefCounted
## الشاشات الصغيرة فوق اللعبة: بطاقة المرحلة، الإنقاذ الأخير، النهاية، الإيقاف، الإعدادات،
## هدية اليوم، وألوان الجناحين. كل دالة تبني الشاشة داخل parent وتستقبل قاموس أفعال cb.


## الترجمة داخل الدوال الثابتة (tr() لا تعمل فيها).
static func T(key: String) -> String:
	return TranslationServer.translate(key)


static func _primary(text: String, icon_name: String, cb: Callable, ghost := false) -> Button:
	var b := UiKit.big_button(text, icon_name, ghost, 34)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	return b


static func _pair(a: Button, b: Button) -> HBoxContainer:
	var r := UiKit.row(UiKit.GAP)
	for x in [a, b]:
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(x)
	return r


static func _stars_row(n: int, px := 92.0, animate := false) -> HBoxContainer:
	var stars := UiKit.row(4)
	for i in 3:
		var s := UiKit.icon("star" if i < n else "star_empty", px, UiKit.GOLD if i < n else Color(1, 1, 1, 0.25))
		stars.add_child(s)
		if animate and i < n:
			s.pivot_offset = Vector2(px, px) / 2.0
			s.scale = Vector2.ZERO
			var tw := s.create_tween()
			tw.tween_interval(0.15 + i * 0.25)
			tw.tween_callback(func(): Sfx.play("gold"))
			tw.tween_property(s, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return stars


static func _info_row(icon_name: String, color: Color, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(UiKit.icon(icon_name, 40, color))
	var l := UiKit.start_label(text, 26, UiKit.SUB, false, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


# ---------- بطاقة المرحلة (قبل البدء) ----------

static func level_intro(parent: Control, wi: int, li: int, cb: Dictionary) -> void:
	var w := Worlds.get_world(wi)
	var L := w.level(li)
	var v := UiKit.overlay(parent, 640.0)
	v.add_child(UiKit.label("%s · %s" % [w.title, T("LEVEL_N") % (li + 1)], 26, w.accent.lightened(0.45), true))
	v.add_child(UiKit.label(L.name, 54, UiKit.GOLD, true, true))
	v.add_child(_stars_row(SaveData.star(w.id, li), 64.0))
	var best := SaveData.best(w.id, li)
	if best > 0:
		v.add_child(UiKit.label(T("INTRO_BEST") % best, 24, UiKit.SUB))
	if L.is_gate:
		var gp := UiKit.inset(Color(UiKit.GATE, 0.14), 16, 24, 2, Color(UiKit.GATE, 0.6))
		var gv := VBoxContainer.new()
		var gh := UiKit.row(10)
		gh.add_child(UiKit.icon("crown", 36, UiKit.GATE))
		gh.add_child(UiKit.label(T("GATE"), 30, UiKit.GATE, true))
		gv.add_child(gh)
		gv.add_child(UiKit.label(T("GATE_HINT"), 24, UiKit.INK, false, true))
		gp.add_child(gv)
		v.add_child(gp)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 12)
	info.add_child(_info_row("arrow", UiKit.GOLD, T("INTRO_DIST") % roundi(L.dist)))
	var hz := "star"
	if L.wind > 0.0:
		hz = "wind"
	elif L.bats > 0:
		hz = "bat"
	info.add_child(_info_row(hz, UiKit.CYAN if hz != "bat" else UiKit.RED, T(w.hazard_key)))
	v.add_child(info)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 10)
	ch.add_child(UiKit.icon("bolt", 40, UiKit.CYAN))
	var cl := UiKit.start_label(T("REVIVE_HAVE") % SaveData.charges, 28, UiKit.INK, true)
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(cl)
	var get := UiKit.button(T("REVIVE_GET"), true, 24)
	get.custom_minimum_size = Vector2(0, 72)
	get.pressed.connect(cb.store)
	ch.add_child(get)
	v.add_child(UiKit.inset(Color(UiKit.CYAN, 0.08), 12, 22))
	v.get_child(-1).add_child(ch)
	v.add_child(_primary(T("INTRO_GO"), "play", cb.go))
	var back := UiKit.button(T("BACK"), true, 28)
	back.pressed.connect(cb.back)
	v.add_child(back)


# ---------- الإنقاذ الأخير (أنت تسقط!) ----------

## ترجع شريط العدّ التنازلي ليحدّثه UiRoot كل إطار.
static func revive_card(parent: Control, cb: Dictionary) -> ProgressBar:
	var dim := ColorRect.new()
	dim.color = Color(0.2, 0.02, 0.15, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 44, 3, Color(UiKit.PURPLE, 0.7), 28))
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	card.custom_minimum_size.x = 640
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_bottom = -110
	parent.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiKit.GAP)
	card.add_child(v)
	v.add_child(UiKit.label(T("REVIVE_TITLE"), 54, UiKit.PURPLE, true))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 16
	bar.max_value = 1.0
	bar.value = 1.0
	bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.PURPLE, 8))
	v.add_child(bar)
	if SaveData.charges > 0:
		var use := UiKit.big_button(T("REVIVE_USE"), "bolt", false, 38)
		var cs := UiKit.box(UiKit.CYAN, 50, 0, UiKit.LINE, 18)
		for s in ["normal", "hover"]:
			use.add_theme_stylebox_override(s, cs)
		use.add_theme_stylebox_override("pressed", UiKit.box(UiKit.CYAN.darkened(0.15), 50, 0, UiKit.LINE, 18))
		use.custom_minimum_size.y = 116
		use.pressed.connect(cb.use)
		v.add_child(use)
		v.add_child(UiKit.label(T("REVIVE_HAVE") % SaveData.charges, 26, UiKit.SUB))
		use.pivot_offset = Vector2(296, 58)
		var tw := use.create_tween().set_loops()
		tw.tween_property(use, "scale", Vector2.ONE * 1.04, 0.35)
		tw.tween_property(use, "scale", Vector2.ONE, 0.35)
	else:
		v.add_child(UiKit.label(T("REVIVE_NONE"), 28, UiKit.SUB))
		v.add_child(_primary(T("REVIVE_GET"), "bag", cb.store))
	var give := UiKit.button(T("REVIVE_GIVEUP"), true, 28)
	give.pressed.connect(cb.give_up)
	v.add_child(give)
	return bar


# ---------- نهاية المرحلة ----------

static func end_screen(parent: Control, r: Dictionary, cb: Dictionary) -> void:
	var v := UiKit.overlay(parent, 648.0)
	var ok: bool = r.ok
	var title := T("END_FELL")
	if ok:
		title = (T("END_WIN_PERFECT") if r.stars == 3 else T("END_WIN")) % r.name
	v.add_child(UiKit.label(title, 46, UiKit.GOLD if ok else UiKit.PURPLE, true, true))
	v.add_child(_stars_row(r.stars, 100.0, true))
	if r.new_best and r.score > 0:
		var nb := UiKit.label(T("END_NEW_BEST"), 30, UiKit.GREEN, true)
		v.add_child(nb)

	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 12)
	for item in [[r.score, "END_SCORE"], [r.got, "END_ORBS"], [r.best, "END_BEST"]]:
		var p := UiKit.inset(Color(1, 1, 1, 0.06), 12, 24)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", -4)
		c.add_child(UiKit.label(str(item[0]), 40, UiKit.INK, true))
		c.add_child(UiKit.label(T(item[1]), 22, UiKit.SUB))
		p.add_child(c)
		grid.add_child(p)
	v.add_child(grid)

	var tip := ""
	if ok:
		tip = T("END_GIFT_CHARGE") % r.charges
		if r.stars < 3:
			tip += "\n" + T("END_TIP_STAR")
	elif r.gate:
		tip = T("END_TIP_GATE")
	elif r.charges > 0:
		tip = T("END_TIP_RESCUE") % r.charges
	else:
		tip = T("END_TIP_CRYSTAL")
	v.add_child(UiKit.label(tip, 25, UiKit.SUB, false, true))

	for g: Dictionary in r.gifts:
		var gp := UiKit.inset(Color(1, 0.79, 0.24, 0.12), 16, 26, 2, Color(1, 0.79, 0.24, 0.45))
		var gh := HBoxContainer.new()
		gh.add_theme_constant_override("separation", UiKit.GAP)
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(68, 68)
		sw.add_theme_stylebox_override("panel", UiKit.box(g.body, 34, 6, g.wing))
		gh.add_child(sw)
		var gv := VBoxContainer.new()
		gv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gv.add_child(UiKit.start_label(T("END_NEW_SKIN") % T(g.name), 28, UiKit.GOLD, true))
		gv.add_child(UiKit.start_label(T("END_SKIN_HINT"), 22, UiKit.SUB))
		gh.add_child(gv)
		gp.add_child(gh)
		v.add_child(gp)

	if r.has_next:
		v.add_child(_primary(T("NEXT"), "play", cb.next))
	elif not ok:
		if r.gate and SaveData.charges < 3:
			v.add_child(_primary(T("REVIVE_GET"), "bag", cb.store))
	var retry_ghost: bool = ok or (r.gate and SaveData.charges < 3)
	var retry := UiKit.big_button(T("RETRY"), "restore", retry_ghost, 30)
	retry.pressed.connect(cb.retry)
	var menu := UiKit.big_button(T("MENU"), "", true, 30)
	menu.pressed.connect(cb.menu)
	v.add_child(_pair(retry, menu))


# ---------- الإيقاف المؤقت ----------

static func pause_screen(parent: Control, cb: Dictionary) -> void:
	var v := UiKit.overlay(parent, 560.0)
	v.add_child(UiKit.icon("pause", 72, UiKit.GOLD))
	v.add_child(UiKit.label(T("PAUSE_TITLE"), 52, UiKit.GOLD, true))
	v.add_child(UiKit.spacer(8))
	v.add_child(_primary(T("RESUME"), "play", cb.resume))
	v.add_child(_primary(T("SETTINGS"), "gear", cb.settings, true))
	v.add_child(_primary(T("MENU"), "", cb.menu, true))


# ---------- الإعدادات ----------

static func _section(v: VBoxContainer, title: String, icon_name := "") -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if icon_name != "":
		h.add_child(UiKit.icon(icon_name, 32, UiKit.GOLD))
	h.add_child(UiKit.start_label(title, 30, UiKit.GOLD, true))
	v.add_child(UiKit.spacer(4))
	v.add_child(h)


## أزرار متجاورة يُختار واحد منها.
static func _segment(options: Array, current: int, on_pick: Callable) -> HBoxContainer:
	var row := UiKit.row(10)
	var group := ButtonGroup.new()
	for i in options.size():
		var b := UiKit.button(options[i], i != current, 28)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == current
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggled.connect(func(on: bool):
			b.theme_type_variation = &"" if on else &"GhostButton"
			if on:
				Sfx.play("click")
				on_pick.call(i))
		row.add_child(b)
	return row


static func _toggle_row(text: String, key: String, after: Callable = Callable()) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := UiKit.start_label(text, 30)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var t := UiKit.button("", false, 26)
	t.custom_minimum_size = Vector2(176, 80)
	t.toggle_mode = true
	var paint := func(on: bool):
		t.text = T("ON") if on else T("OFF")
		t.theme_type_variation = &"" if on else &"GhostButton"
	t.button_pressed = bool(SaveData.setting(key))
	paint.call(t.button_pressed)
	t.toggled.connect(func(on: bool):
		paint.call(on)
		Sfx.play("click")
		SaveData.set_setting(key, on)
		Game.apply_settings()
		if after.is_valid():
			after.call(on))
	h.add_child(t)
	return h


static func settings_screen(parent: Control, cb: Dictionary) -> void:
	var v := UiKit.screen(parent, T("SETTINGS"), cb.close)
	_section(v, T("SET_LANGUAGE"), "globe")
	var langs := ["English", "العربية"]
	v.add_child(_segment(langs, Game.LANGUAGES.find(Game.language()), func(i: int):
		Game.set_language(Game.LANGUAGES[i])))

	_section(v, T("SET_STEER"), "arrow")
	v.add_child(_segment([T("Q_LOW"), T("Q_MED"), T("Q_HIGH")], int(SaveData.setting("steer")), func(i: int):
		SaveData.set_setting("steer", i)))
	v.add_child(UiKit.start_label(T("SET_STEER_HINT"), 22, UiKit.SUB, false, true))

	_section(v, T("SET_QUALITY"), "eye")
	var qn := []
	for q in Game.QUALITY:
		qn.append(T(q.name))
	v.add_child(_segment(qn, int(SaveData.setting("quality")), func(i: int):
		SaveData.set_setting("quality", i)
		Game.apply_settings()))
	v.add_child(UiKit.start_label(T("SET_QUALITY_HINT"), 22, UiKit.SUB, false, true))
	v.add_child(_toggle_row(T("SET_ADAPTIVE"), "adaptive"))

	_section(v, T("SET_FPS"), "bolt")
	var fps_names := []
	for f in Game.FPS_OPTIONS:
		fps_names.append("%d FPS" % f)
	v.add_child(_segment(fps_names, maxi(0, Game.FPS_OPTIONS.find(int(SaveData.setting("fps")))), func(i: int):
		SaveData.set_setting("fps", Game.FPS_OPTIONS[i])
		Game.apply_settings()))
	v.add_child(UiKit.start_label(T("SET_FPS_HINT"), 22, UiKit.SUB, false, true))

	_section(v, T("SET_SOUND"), "play")
	v.add_child(_toggle_row(T("SET_SOUND"), "sound"))
	v.add_child(_toggle_row(T("SET_MUSIC"), "music"))
	var styles := []
	for k in Sfx.MUSIC_STYLES:
		styles.append(T(k))
	v.add_child(_segment(styles, int(SaveData.setting("music_style")), func(i: int):
		SaveData.set_setting("music_style", i)
		Game.apply_settings()))
	v.add_child(_toggle_row(T("SET_VOICES"), "voices", func(on: bool):
		if on:
			Sfx.voice("go", 1.0, true)))
	v.add_child(UiKit.start_label(T("SET_VOICES_HINT"), 22, UiKit.SUB, false, true))
	v.add_child(_toggle_row(T("SET_VIBRATION"), "vibration", func(on: bool):
		if on:
			Game.vibrate(60)))

	v.add_child(UiKit.spacer(8))
	var restore := UiKit.big_button(T("SET_RESTORE"), "restore", true, 28)
	restore.pressed.connect(cb.restore)
	v.add_child(restore)
	v.add_child(UiKit.label(T("VERSION") % ProjectSettings.get_setting("application/config/version", "1.0"), 22, Color(UiKit.INK, 0.5)))


# ---------- هدية اليوم ----------

static func daily_popup(parent: Control, cb: Dictionary) -> void:
	var v := UiKit.overlay(parent, 648.0)
	v.add_child(UiKit.icon("gift", 96, UiKit.GREEN))
	v.add_child(UiKit.label(T("DAILY_TITLE"), 50, UiKit.GOLD, true))
	v.add_child(UiKit.label(T("DAILY_SUB"), 25, UiKit.SUB, false, true))
	var can := Daily.can_claim()
	var today := Daily.next_day()
	var streak := int(SaveData.data.daily.streak) if not can else today - 1
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for d in 7:
		var day := d + 1
		var done := day <= streak
		var is_today := can and day == today
		var big := day == 7
		var fill := Color(UiKit.GREEN, 0.18) if is_today else (Color(1, 1, 1, 0.1) if done else Color(1, 1, 1, 0.05))
		var border := UiKit.GREEN if is_today else (UiKit.GOLD if big else UiKit.LINE)
		var p := UiKit.inset(fill, 8, 22, 4 if is_today else 2, border)
		p.custom_minimum_size = Vector2(134, 150)
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 2)
		tv.add_child(UiKit.label(T("DAILY_DAY") % day, 22, UiKit.SUB, true))
		if done:
			tv.add_child(UiKit.icon("check", 52, UiKit.GREEN))
		else:
			tv.add_child(UiKit.icon("bolt", 52 if not big else 60, UiKit.CYAN if not big else UiKit.GOLD))
		tv.add_child(UiKit.label("+%d" % Daily.REWARDS[d], 30, UiKit.INK, true))
		p.add_child(tv)
		if done:
			p.modulate.a = 0.65
		grid.add_child(p)
	v.add_child(grid)
	if can:
		var claim := _primary(T("DAILY_CLAIM"), "gift", cb.claim)
		v.add_child(claim)
	else:
		var later := UiKit.button(T("DAILY_TOMORROW"), true, 28)
		later.disabled = true
		v.add_child(later)
	var close := UiKit.button(T("CLOSE"), true, 28)
	close.pressed.connect(cb.close)
	v.add_child(close)


# ---------- ألوان الجناحين ----------

static func skins_screen(parent: Control, cb: Dictionary) -> void:
	var v := UiKit.screen(parent, T("SKINS_TITLE"), cb.close, UiKit.chip("star", str(SaveData.total_stars()), UiKit.GOLD))
	v.add_child(UiKit.start_label(T("SKINS_HINT"), 25, UiKit.SUB, false, true))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", UiKit.GAP)
	var total := SaveData.total_stars()
	var list := Skins.list()
	for i in list.size():
		var sk: Dictionary = list[i]
		var lock: bool = total < sk.need
		var sel: bool = int(SaveData.data.skin) == i
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(200, 228)
		var st := UiKit.box(Color(1, 1, 1, 0.1) if sel else Color(1, 1, 1, 0.04), 28, 4 if sel else 2, UiKit.GOLD if sel else UiKit.LINE)
		for s in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(s, st)
		var tv := VBoxContainer.new()
		tv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 8)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(96, 96)
		sw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sw.add_theme_stylebox_override("panel", UiKit.box(sk.body, 48, 8, sk.wing))
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if lock:
			sw.modulate = Color(0.4, 0.4, 0.4)
			var li := UiKit.icon("lock", 44, UiKit.INK)
			li.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			sw.add_child(li)
		elif sel:
			var ci := UiKit.icon("check", 52, UiKit.INK)
			ci.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			sw.add_child(ci)
		tv.add_child(sw)
		var nl := UiKit.label(T(sk.name), 24, UiKit.INK if not lock else UiKit.SUB, true, true)
		nl.custom_minimum_size.x = 180
		tv.add_child(nl)
		if lock:
			var nh := UiKit.row(4)
			nh.add_child(UiKit.icon("star", 24, UiKit.GOLD))
			nh.add_child(UiKit.label(str(sk.need), 24, UiKit.GOLD, true))
			tv.add_child(nh)
		b.add_child(tv)
		b.disabled = lock
		b.pressed.connect(func():
			Sfx.play("click")
			cb.pick.call(i))
		grid.add_child(b)
	v.add_child(grid)
