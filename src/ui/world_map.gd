class_name WorldMap
extends Control
## خريطة العوالم: لكل عالم بطاقة فيها مراحله العشر (ترتيب ثعباني مثل النموذج).
## مرحلتا البوابة (5 و10) لهما تاج برتقالي. العالم المقفل يشرح كيف يُفتح.

signal level_chosen(world: int, level: int)
signal back_pressed

var current_world := 0
var current_level := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func refresh() -> void:
	for c in get_children():
		c.queue_free()
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	chips.add_child(UiKit.chip("star", str(SaveData.total_stars()), UiKit.GOLD))
	chips.add_child(UiKit.chip("bolt", str(SaveData.charges), UiKit.CYAN))
	var v := UiKit.screen(self, tr("WORLDS"), func(): back_pressed.emit(), chips)
	for wi in Worlds.all().size():
		v.add_child(_world_card(wi))


func _world_card(wi: int) -> Control:
	var w := Worlds.get_world(wi)
	var unlocked := Worlds.is_unlocked(wi)
	var p := UiKit.inset(Color(w.accent.darkened(0.35), 0.55), 20, 32, 2, Color(w.accent.lightened(0.35), 0.55))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiKit.GAP)
	p.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UiKit.box(w.accent, 30, 3, Color(UiKit.INK, 0.6)))
	badge.custom_minimum_size = Vector2(60, 60)
	badge.add_child(UiKit.label(str(wi + 1), 32, UiKit.INK, true))
	head.add_child(badge)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UiKit.start_label(w.title, 36, UiKit.GOLD, true))
	tv.add_child(UiKit.start_label(w.subtitle, 23, UiKit.SUB))
	head.add_child(tv)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 4)
	sh.add_child(UiKit.icon("star", 28, UiKit.GOLD))
	sh.add_child(UiKit.label("%d/30" % SaveData.world_stars(w.id), 28, UiKit.INK, true))
	head.add_child(sh)
	v.add_child(head)
	if not unlocked:
		var lh := HBoxContainer.new()
		lh.add_theme_constant_override("separation", 12)
		lh.add_child(UiKit.icon("lock", 40, UiKit.SUB))
		var lt := UiKit.start_label(tr("LOCKED_WORLD") % Worlds.get_world(wi - 1).title, 25, UiKit.SUB, false, true)
		lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lh.add_child(lt)
		v.add_child(lh)
		p.modulate = Color(1, 1, 1, 0.8)
		return p
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 18)
	# ترتيب ثعباني: الصف الأول 1..5 والثاني 10..6 (في العربية ينعكس تلقائياً)
	for i in [0, 1, 2, 3, 4, 9, 8, 7, 6, 5]:
		grid.add_child(_level_node(wi, w, i))
	v.add_child(grid)
	return p


func _level_node(wi: int, w: WorldDef, i: int) -> Control:
	var lock := not Worlds.level_unlocked(w, i)
	var cur := wi == current_world and i == current_level and not lock
	var gate := i in WorldDef.GATES
	var stars := SaveData.star(w.id, i)
	var b := Button.new()
	b.custom_minimum_size = Vector2(104, 112)
	b.focus_mode = Control.FOCUS_NONE
	var border := UiKit.GOLD if cur else (UiKit.GATE if gate else UiKit.LINE)
	var fill := UiKit.NODE if not gate else Color("#5a3a1f")
	if stars > 0:
		fill = fill.lightened(0.08)
	var st := UiKit.box(fill, 52, 5 if cur else (4 if gate else 2), border)
	for s in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(s, st)
	var sp := st.duplicate() as StyleBoxFlat
	sp.bg_color = fill.lightened(0.15)
	b.add_theme_stylebox_override("pressed", sp)
	b.disabled = lock
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if lock:
		v.add_child(UiKit.icon("lock", 36, Color(UiKit.INK, 0.45)))
		b.modulate.a = 0.6
	else:
		v.add_child(UiKit.label(str(i + 1), 38, UiKit.INK, true))
		var sr := HBoxContainer.new()
		sr.alignment = BoxContainer.ALIGNMENT_CENTER
		sr.add_theme_constant_override("separation", 0)
		sr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in 3:
			sr.add_child(UiKit.icon("star" if k < stars else "star_empty", 22, UiKit.GOLD if k < stars else Color(1, 1, 1, 0.35)))
		v.add_child(sr)
	b.add_child(v)
	if gate:
		var crown := UiKit.icon("crown", 34, UiKit.GATE)
		crown.position = Vector2(35, -20)
		crown.size = Vector2(34, 34)
		b.add_child(crown)
	b.pressed.connect(func():
		Sfx.play("click")
		level_chosen.emit(wi, i))
	return b
