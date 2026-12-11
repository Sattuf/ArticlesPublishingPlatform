class_name StoreScreen
extends Control
## المتجر: ثلاث باقات من شحنات الإنقاذ، والأسعار تأتي من Google Play بعملة اللاعب.
## رسائل النجاح/الإلغاء/الانتظار يعرضها UiRoot (حتى لو أُغلق المتجر قبل اكتمال الدفع).

signal back_pressed
signal daily_pressed

const BOLTS := {"charges_5": 1, "charges_15": 2, "charges_40": 3}

var _v: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Store.state_changed.connect(refresh)
	Store.products_updated.connect(refresh)
	Store.purchase_done.connect(_on_change)
	Store.purchase_pending.connect(_on_change)
	Store.purchase_cancelled.connect(_on_change)
	Store.purchase_failed.connect(_on_fail)
	refresh()


func _on_change(_id: String, _n: Variant = null) -> void:
	refresh()


func _on_fail(_id: String, _k: String) -> void:
	refresh()


func refresh() -> void:
	for c in get_children():
		c.queue_free()
	var chip := UiKit.chip("bolt", str(SaveData.charges), UiKit.CYAN)
	_v = UiKit.screen(self, tr("STORE_TITLE"), func(): back_pressed.emit(), chip)
	var hero := HBoxContainer.new()
	hero.add_theme_constant_override("separation", UiKit.GAP)
	var halo := PanelContainer.new()
	halo.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.CYAN, 0.15), 48, 3, Color(UiKit.CYAN, 0.6), 12))
	halo.add_child(UiKit.icon("bolt", 72, UiKit.CYAN))
	hero.add_child(halo)
	var sub := UiKit.start_label(tr("STORE_SUB"), 26, UiKit.SUB, false, true)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_child(sub)
	_v.add_child(hero)

	if Store.state == Store.State.UNAVAILABLE:
		_v.add_child(UiKit.inset(Color(1, 0.4, 0.3, 0.12), 20, 24, 2, Color(UiKit.RED, 0.5)))
		_v.get_child(-1).add_child(UiKit.label(tr("STORE_OFFLINE"), 26, UiKit.RED, true, true))
	for p: Dictionary in Store.products:
		_v.add_child(_pack(p))

	var daily := Button.new()
	daily.focus_mode = Control.FOCUS_NONE
	daily.custom_minimum_size.y = 104
	var ds := UiKit.box(Color(UiKit.GREEN, 0.1), 28, 2, Color(UiKit.GREEN, 0.45))
	for s in ["normal", "hover", "pressed"]:
		daily.add_theme_stylebox_override(s, ds)
	var dh := HBoxContainer.new()
	dh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dh.offset_left = 20
	dh.offset_right = -20
	dh.add_theme_constant_override("separation", 14)
	dh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dh.add_child(UiKit.icon("gift", 52, UiKit.GREEN))
	var dl := UiKit.start_label(tr("STORE_FREE"), 30, UiKit.INK, true)
	dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dl)
	var arrow := UiKit.icon("back", 30, UiKit.GREEN)
	arrow.mirror = not Game.is_rtl()
	dh.add_child(arrow)
	daily.add_child(dh)
	daily.pressed.connect(func():
		Sfx.play("click")
		daily_pressed.emit())
	_v.add_child(daily)
	if Store.is_test():
		_v.add_child(UiKit.label(tr("STORE_TEST"), 22, Color(UiKit.INK, 0.55)))


func _pack(p: Dictionary) -> Control:
	var best: bool = p.badge == "STORE_BEST"
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", -14)
	if p.badge != "":
		var rb := HBoxContainer.new()
		rb.add_theme_constant_override("separation", 0)
		rb.add_child(UiKit.spacer(0, 28))
		var ribbon := PanelContainer.new()
		var rs := UiKit.box(UiKit.GATE if best else UiKit.GREEN.darkened(0.25), 16, 0, UiKit.LINE, 6)
		rs.content_margin_left = 18
		rs.content_margin_right = 18
		ribbon.add_theme_stylebox_override("panel", rs)
		ribbon.add_child(UiKit.label(tr(p.badge), 22, UiKit.DARK if best else UiKit.INK, true))
		ribbon.z_index = 1
		rb.add_child(ribbon)
		holder.add_child(rb)
	var card := UiKit.inset(Color(1, 0.79, 0.24, 0.12) if best else Color(1, 1, 1, 0.06), 22, 30,
		3 if best else 2, UiKit.GOLD if best else UiKit.LINE)
	card.custom_minimum_size.y = 150
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UiKit.GAP)
	var bolts := HBoxContainer.new()
	bolts.add_theme_constant_override("separation", -18)
	bolts.custom_minimum_size.x = 120
	bolts.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in BOLTS.get(p.id, 1):
		bolts.add_child(UiKit.icon("bolt", 64 + i * 6, UiKit.CYAN.lerp(UiKit.GOLD, i * 0.35)))
	h.add_child(bolts)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_child(UiKit.start_label(tr("STORE_PACK") % p.charges, 38, UiKit.INK, true))
	h.add_child(tv)
	var pending := Store.is_pending(p.id)
	var busy: bool = Store.busy_id == p.id
	var price := UiKit.button(p.price, false, 30)
	price.custom_minimum_size = Vector2(196, UiKit.TOUCH)
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if pending:
		price.text = tr("STORE_PENDING")
		price.add_theme_font_size_override("font_size", 24)
	elif busy or Store.state == Store.State.CONNECTING:
		price.text = "…"
	price.disabled = pending or Store.state != Store.State.READY or Store.busy_id != ""
	price.pressed.connect(func():
		Sfx.play("click")
		Store.buy(p.id)
		refresh())
	h.add_child(price)
	card.add_child(h)
	holder.add_child(card)
	return holder
