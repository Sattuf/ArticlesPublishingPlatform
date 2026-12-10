class_name MenuScreen
extends Control
## الشاشة الرئيسية: العنوان، النجوم والشحنات، خريطة العوالم بمراحلها العشر، ألوان الجناحين، والإعدادات.

signal level_chosen(world: int, level: int)
signal settings_pressed

var _card: VBoxContainer
var current_world := 0
var current_level := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card = UiKit.overlay(self)


func refresh() -> void:
	for c in _card.get_children():
		c.queue_free()
	_card.add_child(UiKit.label("طائر الغابة", 88, UiKit.GOLD, true))
	_card.add_child(UiKit.label("في كل مرحلة قرية مختبئة في اتجاه مختلف. اتبع البوصلة والمنارة الذهبية، واجمع الطاقة لتبقى عالياً بعيداً عن الوحوش.", 27, Color(UiKit.INK, 0.88), false, true))

	var tot := UiKit.row(32)
	tot.add_child(_rich("النجوم: ", "%d من %d" % [SaveData.total_stars(), Worlds.max_stars()], UiKit.GOLD))
	tot.add_child(_rich("شحنات الإنقاذ: ", str(SaveData.charges), UiKit.CYAN))
	_card.add_child(tot)

	for wi in Worlds.all().size():
		_card.add_child(_world_section(wi))
	for cs: Dictionary in Worlds.COMING_SOON:
		_card.add_child(_coming_soon(cs))

	_card.add_child(UiKit.label("لون الجناحين والخوذة: هدية تُفتح كلما جمعت نجوماً أكثر", 24, Color(UiKit.INK, 0.8), false, true))
	_card.add_child(_skins_row())

	var how := VBoxContainer.new()
	how.add_theme_constant_override("separation", 6)
	for line in [
		"• اسحب إصبعك يميناً ويساراً للالتفاف، وللأعلى لترتفع. اترك الشاشة لتنزلق نزولاً.",
		"• كلما اقتربت من الأرض خرجت الوحوش نحوك. لا تسقط بينها!",
		"• عند الخطر اضغط «أنقذني» لتستخدم شحنة. البلّورات الخضراء تمنحك شحنات جديدة.",
	]:
		var l := UiKit.label(line, 24, Color(UiKit.INK, 0.82), false, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		how.add_child(l)
	_card.add_child(how)

	var settings := UiKit.button("الإعدادات", true, 30)
	settings.pressed.connect(func(): settings_pressed.emit())
	_card.add_child(settings)


func _rich(caption: String, value: String, color: Color) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.add_child(UiKit.label(caption, 26, Color(UiKit.INK, 0.9)))
	h.add_child(UiKit.label(value, 26, color, true))
	return h


func _world_section(wi: int) -> Control:
	var w := Worlds.get_world(wi)
	var unlocked := Worlds.is_unlocked(wi)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color(w.accent, 0.22), 30, 2, Color(w.accent.lightened(0.3), 0.5), 18))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var head := HBoxContainer.new()
	var t := UiKit.label("%d. %s" % [wi + 1, w.title], 36, UiKit.GOLD, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(t)
	head.add_child(UiKit.label("★ %d/30" % SaveData.world_stars(w.id), 28, UiKit.GOLD))
	v.add_child(head)
	if not unlocked:
		v.add_child(UiKit.label("اجمع نجمة في المرحلة العاشرة من العالم السابق لفتحه", 24, Color(UiKit.INK, 0.7), false, true))
		return p
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 14)
	# ترتيب ثعباني مثل النموذج: الصف الأول 1..5، الثاني 10..6
	for i in [0, 1, 2, 3, 4, 9, 8, 7, 6, 5]:
		grid.add_child(_level_node(wi, w, i))
	v.add_child(grid)
	return p


func _level_node(wi: int, w: WorldDef, i: int) -> Control:
	var lock := not Worlds.level_unlocked(w, i)
	var cur := wi == current_world and i == current_level
	var b := Button.new()
	b.custom_minimum_size = Vector2(96, 96)
	b.focus_mode = Control.FOCUS_NONE
	var st := UiKit.box(UiKit.NODE, 48, 4 if cur else 2, UiKit.GOLD if cur else UiKit.LINE)
	for s in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(s, st)
	b.disabled = lock
	if lock:
		b.modulate.a = 0.35
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UiKit.label(str(i + 1), 36, UiKit.INK, true))
	v.add_child(UiKit.label(UiKit.stars_text(SaveData.star(w.id, i)), 18, UiKit.GOLD))
	b.add_child(v)
	b.pressed.connect(func(): level_chosen.emit(wi, i))
	return b


func _coming_soon(cs: Dictionary) -> Control:
	var p := PanelContainer.new()
	var c := Color(cs.color)
	p.add_theme_stylebox_override("panel", UiKit.box(Color(c, 0.12), 30, 2, Color(c, 0.35), 18))
	var h := HBoxContainer.new()
	var t := UiKit.label(cs.title, 32, Color(UiKit.INK, 0.6), true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(t)
	h.add_child(UiKit.label("قريباً", 26, Color(c, 0.9), true))
	p.add_child(h)
	return p


func _skins_row() -> Control:
	var h := UiKit.row(16)
	var total := SaveData.total_stars()
	var list := Skins.list()
	for i in list.size():
		var sk: Dictionary = list[i]
		var lock: bool = total < sk.need
		var sel: bool = int(SaveData.data.skin) == i
		var b := Button.new()
		b.custom_minimum_size = Vector2(78, 78)
		b.focus_mode = Control.FOCUS_NONE
		var st := UiKit.box(sk.body, 39, 6, UiKit.GOLD if sel else sk.wing)
		for s in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(s, st)
		if lock:
			b.text = "★%d" % sk.need
			b.modulate = Color(0.45, 0.45, 0.45)
			b.add_theme_font_size_override("font_size", 22)
			for c in ["font_color", "font_disabled_color"]:
				b.add_theme_color_override(c, Color.WHITE)
		b.tooltip_text = sk.name
		b.pressed.connect(func():
			if not lock:
				SaveData.data.skin = i
				SaveData.save_game()
				refresh())
		h.add_child(b)
	return h
