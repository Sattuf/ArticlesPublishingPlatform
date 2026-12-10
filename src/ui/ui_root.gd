class_name UiRoot
extends CanvasLayer
## يجمع كل الواجهات ويقرر أيّها يظهر: القائمة، اللعب (HUD)، الإيقاف، النهاية، الإعدادات.
## يحترم "المنطقة الآمنة" في الجوال (النتوء/الكاميرا الأمامية وشريط الإيماءات).

signal level_chosen(world: int, level: int)
signal resume_pressed
signal menu_pressed
signal next_pressed
signal retry_pressed

var world: GameWorld
var root: Control       ## داخل المنطقة الآمنة
var hud: Hud
var menu: MenuScreen
var joystick: Joystick
var _overlay: Control   ## الشاشة المفتوحة حالياً فوق اللعبة (إيقاف/نهاية/إعدادات)
var _back_to := ""      ## إلى أين نعود بعد الإعدادات


func setup(w: GameWorld) -> void:
	world = w
	var full := Control.new()
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.layout_direction = Control.LAYOUT_DIRECTION_RTL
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

	menu = MenuScreen.new()
	root.add_child(menu)
	menu.level_chosen.connect(func(wi: int, li: int): level_chosen.emit(wi, li))
	menu.settings_pressed.connect(func(): show_settings("menu"))

	world.ui_blocks = hud.blocks
	world.popup.connect(hud.pop)
	world.joystick.connect(joystick.show_at)
	world.view_changed.connect(func(): hud.set_view_label(SaveData.data.view == "fp"))
	SaveData.changed.connect(func(): world.flyer.set_skin(int(SaveData.data.skin)))

	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


## المنطقة الآمنة: نبعد الواجهة عن حواف الشاشة التي يغطيها النتوء أو أزرار النظام.
func _apply_safe_area() -> void:
	var top := 0.0
	var bottom := 0.0
	var left := 0.0
	var right := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var screen := Vector2(DisplayServer.window_get_size())
		var vp := root.get_viewport_rect().size
		if screen.x > 0 and screen.y > 0 and safe.size.x > 0:
			var k := vp / screen
			top = safe.position.y * k.y
			left = safe.position.x * k.x
			right = (screen.x - safe.end.x) * k.x
			bottom = (screen.y - safe.end.y) * k.y
	root.offset_top = top
	root.offset_bottom = -bottom
	root.offset_left = left
	root.offset_right = -right


func _process(_delta: float) -> void:
	if hud.visible and world.state != GameWorld.State.MENU:
		hud.update_from(world, world.clock)


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


func _new_overlay() -> Control:
	_close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_overlay)
	return _overlay


func show_menu(current_world: int, current_level: int) -> void:
	_close_overlay()
	hud.visible = false
	menu.current_world = current_world
	menu.current_level = current_level
	menu.refresh()
	menu.visible = true


func show_hud() -> void:
	_close_overlay()
	menu.visible = false
	hud.reset(world)
	hud.visible = true


func show_pause() -> void:
	Panels.pause_screen(_new_overlay(),
		func(): resume_pressed.emit(),
		func(): show_settings("pause"),
		func(): menu_pressed.emit())


func show_end(r: Dictionary) -> void:
	hud.visible = false
	Panels.end_screen(_new_overlay(), r,
		func(): next_pressed.emit(),
		func(): retry_pressed.emit(),
		func(): menu_pressed.emit())


func show_settings(back_to: String) -> void:
	_back_to = back_to
	menu.visible = false
	Panels.settings_screen(_new_overlay(), func():
		if _back_to == "pause":
			show_pause()
		else:
			_close_overlay()
			menu.refresh()
			menu.visible = true)


func is_paused_screen() -> bool:
	return _overlay != null and world.state == GameWorld.State.PAUSE


func overlay_open() -> bool:
	return _overlay != null
