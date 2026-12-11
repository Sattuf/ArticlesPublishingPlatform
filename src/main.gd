extends Node3D
## نقطة البداية: تصنع عالم اللعبة والواجهة وتربطهما ببعض.
## وتتعامل مع أحداث الجوال: خروج التطبيق للخلفية، وزر الرجوع في أندرويد.

var world: GameWorld
var ui: UiRoot


func _ready() -> void:
	world = GameWorld.new()
	add_child(world)
	ui = UiRoot.new()
	add_child(ui)
	ui.setup(world)

	ui.level_chosen.connect(_start)
	ui.next_pressed.connect(func(): _start(world.world_index, world.level_index + 1))
	ui.retry_pressed.connect(func(): _start(world.world_index, world.level_index))
	ui.menu_pressed.connect(_to_menu)
	ui.resume_pressed.connect(_resume)
	world.pause_requested.connect(_pause)
	world.level_finished.connect(ui.show_end)
	_to_menu()
	# أدوات الاختبار (لا تعمل إلا بأوامر خاصة من سطر الأوامر)
	var args := OS.get_cmdline_user_args()
	if "--autotest" in args:
		add_child(load("res://tools/auto_test.gd").new())
	elif "--unit" in args:
		add_child(load("res://tools/unit_tests.gd").new())
	elif "--shots" in args:
		add_child(load("res://tools/screenshots.gd").new())


func _start(w: int, l: int) -> void:
	world.start_level(w, l)
	ui.show_hud()


func _to_menu() -> void:
	# نختار أول مرحلة لم تُكمل بعد لتكون "الحالية" في الخريطة.
	var w := clampi(int(SaveData.data.last_world), 0, Worlds.all().size() - 1)
	var wd := Worlds.get_world(w)
	var cur := 9
	for i in SaveData.LEVELS:
		if SaveData.star(wd.id, i) == 0:
			cur = i
			break
	world.enter_menu(w, cur)
	ui.show_menu(w, cur)


func _pause() -> void:
	if world.state == GameWorld.State.PLAY:
		world.pause()
		ui.show_pause()


func _resume() -> void:
	world.resume()
	ui.show_hud()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			# زر الرجوع: أثناء اللعب = إيقاف، في الإيقاف = متابعة، في القائمة = خروج.
			if world == null:
				return
			match world.state:
				GameWorld.State.PLAY:
					_pause()
				GameWorld.State.PAUSE:
					_resume()
				GameWorld.State.END:
					_to_menu()
				GameWorld.State.MENU:
					if ui.overlay_open():
						_to_menu()
					else:
						get_tree().quit()
