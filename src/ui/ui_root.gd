class_name UiRoot
extends CanvasLayer
## يجمع كل الواجهات ويقرر أيّها يظهر.
## الشاشات الثابتة: الرئيسية، خريطة العوالم، واجهة اللعب (HUD).
## فوقها "طبقات" تُفتح وتُغلق كمكدّس: بطاقة المرحلة، المتجر، الإعدادات، الإيقاف، النهاية...
## يحترم "المنطقة الآمنة" في الجوال (النتوء/الكاميرا الأمامية وشريط الإيماءات).

signal level_chosen(world: int, level: int)
signal preview(world: int, level: int)   ## غيّر خلفية القائمة لعالم/مرحلة
signal resume_pressed
signal menu_pressed
signal next_pressed
signal retry_pressed

var world: GameWorld
var full: Control
var root: Control       ## داخل المنطقة الآمنة
var hud: Hud
var home: HomeScreen
var map: WorldMap
var joystick: Joystick
var screen := ""        ## home | map | hud
var current_world := 0
var current_level := 0
var auto_daily := true  ## تظهر هدية اليوم تلقائياً مرة في كل جلسة
var _stack: Array[Control] = []
var _revive: Control
var _revive_bar: ProgressBar
var _daily_shown := false


func setup(w: GameWorld) -> void:
	world = w
	world.popup.connect(func(t, c): hud.pop(t, c))
	world.joystick.connect(func(a, o, off): joystick.show_at(a, o, off))
	world.view_changed.connect(func(): hud.set_view_label(SaveData.data.view == "fp"))
	world.revive_offer.connect(_on_revive)
	SaveData.changed.connect(func(): world.flyer.set_skin(int(SaveData.data.skin)))
	Store.purchase_done.connect(func(_id, n):
		Sfx.play("buy")
		Sfx.voice("nice", 1.0, true)
		Game.vibrate(80, 0.6)
		toast(tr("STORE_THANKS") % n, UiKit.CYAN, "bolt")
		_refresh_visible())
	Store.purchase_pending.connect(func(_id): toast(tr("STORE_PENDING_MSG"), UiKit.GOLD))
	Store.purchase_cancelled.connect(func(_id): toast(tr("STORE_CANCELLED"), UiKit.SUB))
	Store.purchase_failed.connect(func(_id, key): toast(tr(key), UiKit.RED))
	Game.quality_lowered.connect(func(): toast(tr("AUTO_QUALITY"), UiKit.SUB, "eye"))
	Game.language_changed.connect(_rebuild)
	get_viewport().size_changed.connect(_apply_safe_area)
	_build()


func _build() -> void:
	full = Control.new()
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.layout_direction = Game.direction()
	# طبقة CanvasLayer تقطع وراثة الثيم من النافذة، فنضعه هنا مباشرة.
	full.theme = Game.theme
	add_child(full)
	joystick = Joystick.new()
	full.add_child(joystick)
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.add_child(root)

	hud = Hud.new()
	root.add_child(hud)
	hud.visible = false
	hud.rescue_pressed.connect(world.rescue)
	hud.pause_pressed.connect(func(): world.pause_requested.emit())
	hud.view_pressed.connect(world.toggle_view)
	world.ui_blocks = hud.blocks

	home = HomeScreen.new()
	root.add_child(home)
	home.visible = false
	home.play_pressed.connect(show_map)
	home.store_pressed.connect(show_store)
	home.daily_pressed.connect(show_daily)
	home.skins_pressed.connect(show_skins)
	home.settings_pressed.connect(show_settings)

	map = WorldMap.new()
	root.add_child(map)
	map.visible = false
	map.back_pressed.connect(show_home)
	map.level_chosen.connect(show_intro)
	_apply_safe_area()


## تغيّرت اللغة: نعيد بناء الواجهة كلها باتجاهها الجديد، ونرجع لنفس المكان.
func _rebuild() -> void:
	_stack.clear()
	_revive = null
	full.queue_free()
	_build()
	if world.state == GameWorld.State.PAUSE:
		show_hud()
		show_pause()
	else:
		show_home()
	show_settings()


## المنطقة الآمنة: نبعد الواجهة عن حواف الشاشة التي يغطيها النتوء أو أزرار النظام.
func _apply_safe_area() -> void:
	if root == null:
		return
	var top := 0.0
	var bottom := 0.0
	var left := 0.0
	var right := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var scr := Vector2(DisplayServer.window_get_size())
		var vp := root.get_viewport_rect().size
		if scr.x > 0 and scr.y > 0 and safe.size.x > 0:
			var k := vp / scr
			top = safe.position.y * k.y
			left = safe.position.x * k.x
			right = (scr.x - safe.end.x) * k.x
			bottom = (scr.y - safe.end.y) * k.y
	root.offset_top = top
	root.offset_bottom = -bottom
	root.offset_left = left
	root.offset_right = -right


func _process(_delta: float) -> void:
	if hud.visible and world.state != GameWorld.State.MENU:
		hud.update_from(world, world.clock)
	if _revive_bar and is_instance_valid(_revive_bar):
		_revive_bar.value = world.revive_t / GameWorld.REVIVE_TIME


# ---------- مكدّس الطبقات ----------

func _push() -> Control:
	var o := Control.new()
	o.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(o)
	_stack.append(o)
	return o


func _pop() -> void:
	if _stack.is_empty():
		return
	var o: Control = _stack.pop_back()
	if o == _revive:
		_revive = null
		_revive_bar = null
	o.queue_free()
	_after_pop()


func _clear_stack() -> void:
	for o in _stack:
		o.queue_free()
	_stack.clear()
	_revive = null
	_revive_bar = null


func _after_pop() -> void:
	# رجعنا من المتجر إلى بطاقة الإنقاذ: نكمل العدّ ونحدّث عدد الشحنات.
	if world.state == GameWorld.State.REVIVE and _revive == null:
		world.revive_hold = false
		_show_revive_card()
	elif _stack.is_empty():
		_refresh_visible()


func overlay_open() -> bool:
	return not _stack.is_empty()


func _refresh_visible() -> void:
	if not _stack.is_empty():
		return
	if screen == "home":
		home.refresh()
	elif screen == "map":
		map.refresh()


func toast(text: String, color := UiKit.INK, icon_name := "") -> void:
	UiKit.toast(root, text, color, icon_name)


# ---------- الشاشات ----------

func _show_screen(s: String) -> void:
	screen = s
	home.visible = s == "home"
	map.visible = s == "map"
	hud.visible = s == "hud"


func show_menu(w: int, l: int) -> void:
	current_world = w
	current_level = l
	show_home()


func show_home() -> void:
	_clear_stack()
	var w := Worlds.get_world(current_world)
	home.continue_text = tr("CONTINUE_LEVEL") % ("%s · %d" % [w.title, current_level + 1])
	home.refresh()
	_show_screen("home")
	if auto_daily and not _daily_shown and Daily.can_claim():
		_daily_shown = true
		get_tree().create_timer(0.7).timeout.connect(func():
			if auto_daily and screen == "home" and _stack.is_empty():
				show_daily())


func show_map() -> void:
	_clear_stack()
	map.current_world = current_world
	map.current_level = current_level
	map.refresh()
	_show_screen("map")


func show_intro(w: int, l: int) -> void:
	preview.emit(w, l)
	Panels.level_intro(_push(), w, l, {
		"go": func(): level_chosen.emit(w, l),
		"store": show_store,
		"back": _pop,
	})


func show_hud() -> void:
	_clear_stack()
	hud.reset(world)
	_show_screen("hud")


func show_pause() -> void:
	Panels.pause_screen(_push(), {
		"resume": func(): resume_pressed.emit(),
		"settings": show_settings,
		"menu": func(): menu_pressed.emit(),
	})


func show_end(r: Dictionary) -> void:
	_clear_stack()
	hud.visible = false
	Panels.end_screen(_push(), r, {
		"next": func(): next_pressed.emit(),
		"retry": func(): retry_pressed.emit(),
		"menu": func(): menu_pressed.emit(),
		"store": show_store,
	})


func show_store() -> void:
	if world.state == GameWorld.State.REVIVE:
		world.revive_hold = true
		if _revive:
			_stack.erase(_revive)
			_revive.queue_free()
			_revive = null
			_revive_bar = null
	var o := _push()
	var s := StoreScreen.new()
	o.add_child(s)
	s.back_pressed.connect(_pop)
	s.daily_pressed.connect(func():
		_pop()
		show_daily())


func show_daily() -> void:
	var o := _push()
	var build := func(self_ref: Callable) -> void:
		for c in o.get_children():
			c.queue_free()
		Panels.daily_popup(o, {
			"claim": func():
				var n := Daily.claim()
				if n > 0:
					Sfx.play("buy")
					Game.vibrate(60, 0.5)
					toast(tr("DAILY_GOT") % n, UiKit.GREEN, "gift")
				self_ref.call(self_ref),
			"close": _pop,
		})
	build.call(build)


func show_skins() -> void:
	var o := _push()
	var build := func(self_ref: Callable) -> void:
		for c in o.get_children():
			c.queue_free()
		Panels.skins_screen(o, {
			"close": _pop,
			"pick": func(i: int):
				SaveData.data.skin = i
				SaveData.save_game()
				self_ref.call(self_ref),
		})
	build.call(build)


func show_settings() -> void:
	var o := _push()
	Panels.settings_screen(o, {
		"close": _pop,
		"restore": func():
			Store.restore()
			toast(tr("SET_RESTORE_DONE"), UiKit.GREEN, "check"),
	})


# ---------- الإنقاذ الأخير ----------

func _on_revive(active: bool) -> void:
	if active:
		_show_revive_card()
	else:
		# انتهت البطاقة: أغلق المتجر إن كان مفتوحاً فوقها
		while not _stack.is_empty():
			var o: Control = _stack.pop_back()
			o.queue_free()
		_revive = null
		_revive_bar = null


func _show_revive_card() -> void:
	_revive = _push()
	_revive_bar = Panels.revive_card(_revive, {
		"use": world.rescue,
		"store": show_store,
		"give_up": world.give_up,
	})


## زر الرجوع في أندرويد. ترجع true إذا تعاملت الواجهة معه.
func back() -> bool:
	if world.state == GameWorld.State.REVIVE:
		if _revive == null:
			_pop()
		return true
	if not _stack.is_empty():
		if world.state == GameWorld.State.PAUSE and _stack.size() == 1:
			resume_pressed.emit()
		elif world.state == GameWorld.State.END and _stack.size() == 1:
			menu_pressed.emit()
		else:
			_pop()
		return true
	if screen == "map":
		show_home()
		return true
	return false
