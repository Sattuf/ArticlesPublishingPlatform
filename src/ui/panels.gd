class_name Panels
extends RefCounted
## شاشات صغيرة فوق اللعبة: نهاية المرحلة، الإيقاف المؤقت، والإعدادات.


## شاشة نهاية المرحلة. buttons: قاموس من الإشارات {next, retry, menu} → Callable
static func end_screen(parent: Control, r: Dictionary, on_next: Callable, on_retry: Callable, on_menu: Callable) -> void:
	var v := UiKit.overlay(parent, 640.0)
	var ok: bool = r.ok
	var title := "سقطت بين الوحوش"
	if ok:
		title = ("وصلت إلى %s بامتياز!" if r.stars == 3 else "وصلت إلى %s!") % r.name
	v.add_child(UiKit.label(title, 50, UiKit.GOLD, true, true))

	var stars := UiKit.row(6)
	for i in 3:
		var s := UiKit.label("★", 96, UiKit.GOLD if i < r.stars else Color(1, 1, 1, 0.18), true)
		stars.add_child(s)
		if i < r.stars:
			s.pivot_offset = Vector2(48, 60)
			s.scale = Vector2.ZERO
			var tw := s.create_tween()
			tw.tween_interval(0.15 + i * 0.25)
			tw.tween_property(s, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	v.add_child(stars)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	for item in [[r.score, "النقاط"], [r.got, "طاقة جُمعت"], [r.best, "أفضل نتيجة"]]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.06), 24, 0, UiKit.LINE, 12))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", -4)
		c.add_child(UiKit.label(str(item[0]), 40, UiKit.INK, true))
		c.add_child(UiKit.label(item[1], 22, Color(UiKit.INK, 0.85)))
		p.add_child(c)
		grid.add_child(p)
	v.add_child(grid)

	var tip := ""
	if ok:
		tip = "أهل القرية أهدوك شحنة إنقاذ جديدة. لديك الآن %d." % r.charges
		if r.stars < 3:
			tip += "\nابقَ فوق القمم واجمع كرات أكثر لتحصل على نجمة إضافية."
	elif r.charges > 0:
		tip = "لديك %d شحنة. اضغط «أنقذني» عندما تقترب من الأرض." % r.charges
	else:
		tip = "اجمع البلّورات الخضراء لتحصل على شحنات إنقاذ."
	v.add_child(UiKit.label(tip, 25, Color(UiKit.INK, 0.85), false, true))

	for g: Dictionary in r.gifts:
		var gp := PanelContainer.new()
		gp.add_theme_stylebox_override("panel", UiKit.box(Color(1, 0.79, 0.24, 0.12), 26, 2, Color(1, 0.79, 0.24, 0.45), 16))
		var gh := HBoxContainer.new()
		gh.add_theme_constant_override("separation", 16)
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(64, 64)
		sw.add_theme_stylebox_override("panel", UiKit.box(g.body, 16, 5, g.wing))
		gh.add_child(sw)
		var gv := VBoxContainer.new()
		var gt := UiKit.label("هدية جديدة: %s" % g.name, 28, UiKit.GOLD, true)
		gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		gv.add_child(gt)
		var gs := UiKit.label("اختر هذا اللون من القائمة", 22, Color(UiKit.INK, 0.85))
		gs.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		gv.add_child(gs)
		gh.add_child(gv)
		gp.add_child(gh)
		v.add_child(gp)

	var row := UiKit.row(14)
	row.add_theme_constant_override("separation", 12)
	if r.has_next:
		var nb := UiKit.button("المرحلة التالية")
		nb.pressed.connect(on_next)
		row.add_child(nb)
	var rb := UiKit.button("إعادة", true)
	rb.pressed.connect(on_retry)
	row.add_child(rb)
	var mb := UiKit.button("القائمة", true)
	mb.pressed.connect(on_menu)
	row.add_child(mb)
	for b: Button in row.get_children():
		b.custom_minimum_size.x = 170
	v.add_child(row)


static func pause_screen(parent: Control, on_resume: Callable, on_settings: Callable, on_menu: Callable) -> void:
	var v := UiKit.overlay(parent, 560.0)
	v.add_child(UiKit.label("استراحة قصيرة", 54, UiKit.GOLD, true))
	var a := UiKit.button("متابعة")
	a.pressed.connect(on_resume)
	v.add_child(a)
	var s := UiKit.button("الإعدادات", true)
	s.pressed.connect(on_settings)
	v.add_child(s)
	var m := UiKit.button("القائمة", true)
	m.pressed.connect(on_menu)
	v.add_child(m)


static func settings_screen(parent: Control, on_close: Callable) -> void:
	var v := UiKit.overlay(parent, 600.0)
	v.add_child(UiKit.label("الإعدادات", 54, UiKit.GOLD, true))

	v.add_child(UiKit.label("جودة الرسوم", 28, UiKit.INK, true))
	var qrow := UiKit.row(10)
	var group := ButtonGroup.new()
	var cur := int(SaveData.setting("quality"))
	for i in Game.QUALITY.size():
		var b := UiKit.button(Game.QUALITY[i].name, i != cur, 28)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == cur
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggled.connect(func(on: bool):
			b.theme_type_variation = &"" if on else &"GhostButton"
			if on:
				SaveData.set_setting("quality", i)
				Game.apply_settings())
		qrow.add_child(b)
	v.add_child(qrow)
	v.add_child(UiKit.label("إذا كانت اللعبة بطيئة على جوالك اختر «منخفضة».", 22, Color(UiKit.INK, 0.7), false, true))

	for item in [["sound", "الأصوات"], ["music", "الموسيقى"], ["vibration", "الاهتزاز"]]:
		var key: String = item[0]
		var h := HBoxContainer.new()
		var l := UiKit.label(item[1], 32)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
		var t := UiKit.button("", false, 28)
		t.custom_minimum_size = Vector2(190, 84)
		t.toggle_mode = true
		var paint := func(on: bool):
			t.text = "مفعّل" if on else "متوقف"
			t.theme_type_variation = &"" if on else &"GhostButton"
		t.button_pressed = bool(SaveData.setting(key))
		paint.call(t.button_pressed)
		t.toggled.connect(func(on: bool):
			paint.call(on)
			SaveData.set_setting(key, on)
			Game.apply_settings()
			if key == "vibration" and on:
				Game.vibrate(60))
		h.add_child(t)
		v.add_child(h)

	var close := UiKit.button("تم")
	close.pressed.connect(on_close)
	v.add_child(close)
