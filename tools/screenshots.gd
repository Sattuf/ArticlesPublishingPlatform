extends Node
## يلتقط صوراً للعبة (القائمة، اللعب، الليل، منظور العين، النهاية) للمراجعة.
## التشغيل: godot res://scenes/main.tscn -- --shots <folder>

var main: Node
var world: GameWorld
var out := ""


func _ready() -> void:
	main = get_parent()
	world = main.world
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--shots") + 1]
	_run()


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("[shot] ", name)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _fly(sec: float, x: float, y: float) -> void:
	var t := 0.0
	while t < sec:
		world.in_x = x
		world.in_y = y
		await get_tree().process_frame
		t += get_process_delta_time()


func _perf(tag: String) -> void:
	for q in 3:
		SaveData.data.settings.quality = q
		Game.apply_settings()
		await _fly(0.4, 0.0, 0.2)
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var budget := 150 if q == 0 else 250
		print("[perf] %s quality=%s draw_calls=%d (budget %d) %s objects=%d primitives=%d" % [tag, Game.quality().name, dc, budget,
			"OK" if dc <= budget else "OVER",
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	SaveData.data.settings.quality = 1
	Game.apply_settings()


func _village(w: int, l: int, name: String) -> void:
	main._start(w, l)
	world.pos = world.village_pos + Vector3(0, 26, 55).rotated(Vector3.UP, world.yaw)
	world.yaw = atan2(-(world.village_pos.x - world.pos.x), -(world.village_pos.z - world.pos.z))
	world.set("_cam_pos", world.pos - world.fwd() * GameWorld.CAM_BACK + Vector3(0, GameWorld.CAM_UP, 0))
	await _fly(0.3, 0.0, 0.0)
	await _snap(name)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--lang" in args:
		Game.set_language(args[args.find("--lang") + 1])
	main.ui.auto_daily = false
	SaveData.charges = 7
	main._to_menu()
	await _wait(1.5)
	await _snap("01_home")
	main.ui.toast(tr("STORE_THANKS") % 15, UiKit.CYAN, "bolt")
	await _wait(0.4)
	await _snap("01b_toast_short")
	main.ui.toast(tr("STORE_PENDING_MSG"), UiKit.GOLD)
	await _wait(0.4)
	await _snap("01c_toast_long")
	await _wait(2.6)
	main.ui.show_map()
	await _wait(0.4)
	await _snap("02_map")
	main.ui.show_intro(1, 4)
	await _wait(1.0)
	await _snap("03_intro_gate")
	main.ui.show_store()
	await _wait(0.8)
	await _snap("04_store")
	main.ui.show_daily()
	await _wait(0.4)
	await _snap("05_daily")
	main._to_menu()
	main.ui.show_skins()
	await _wait(0.4)
	await _snap("06_skins")
	main._to_menu()
	main.ui.show_settings()
	await _wait(0.4)
	await _snap("07_settings")
	for sc in main.ui.find_children("*", "ScrollContainer", true, false):
		(sc as ScrollContainer).scroll_vertical = 100000
	await _wait(0.3)
	await _snap("07b_settings_sound")

	main._start(0, 0)
	await _fly(1.8, 0.3, 0.6)
	await _snap("10_forest_day")
	# لقطة قريبة لسلسلة الجواهر: أزرق، أخضر، بنفسجي، ذهبي، ثم الياقوت الأحمر.
	var os: Array = world.orbs.groups[0]
	var r := Vector3(-world.fwd().z, 0, world.fwd().x)
	for k in Orbs.KINDS:
		var o: Dictionary = os[k]
		o.kind = k
		o.alive = true
		(o.node as Node3D).visible = true
		(o.core as MeshInstance3D).mesh = world.orbs._ruby if k == Orbs.RUBY else world.orbs._gem
		(o.core as MeshInstance3D).material_override = world.orbs._core_mats[k]
		(o.halo as MeshInstance3D).material_override = world.orbs._halo_mats[k]
		(o.node as Node3D).position = world.pos + world.fwd() * 16.0 + r * (k - 2) * 3.2 + Vector3(0, 1.5, 0)
	world.time_scale = 0.0
	await _wait(0.3)
	await _snap("10b_gems")
	world.time_scale = 1.0
	await _perf("forest")
	main._start(1, 2)
	await _fly(1.5, 0.2, 0.4)
	(world.hazard as WindHazard).next = 0.0
	await _fly(2.6, 0.0, 0.2)
	await _snap("11_snow_gust")
	await _perf("snow")
	main._start(2, 3)
	world.pos.y = 22.0
	await _fly(2.5, 0.1, 0.0)
	await _snap("12_desert_bats")
	await _perf("desert")
	main._start(0, 0)
	await _fly(2.0, 0.0, -1.0)
	world.energy = 60.0
	await _fly(1.2, -0.2, -0.3)
	await _snap("13_low_monsters")
	main._start(1, 8)
	await _fly(1.5, 0.2, 0.3)
	await _snap("14_snow_night")
	main._start(2, 6)
	await _fly(1.5, 0.2, 0.3)
	await _snap("15_desert_sunset")
	world.toggle_view()
	await _fly(1.0, 0.0, 0.5)
	await _snap("16_first_person")
	world.toggle_view()
	await _village(0, 1, "17_village_forest")
	await _village(1, 1, "18_village_snow")
	await _village(2, 1, "19_village_desert")

	main._start(0, 0)
	SaveData.charges = 2
	world.energy = 0.0
	world.pos.y = 6.0
	var g := 0
	while world.state != GameWorld.State.REVIVE and g < 400:
		world.in_y = -1.0
		await get_tree().process_frame
		g += 1
	await _wait(0.6)
	await _snap("20_revive")
	world.give_up()
	for i in 25:
		await get_tree().process_frame
	await _snap("21_fall")
	var guard := 0
	while world.state != GameWorld.State.END and guard < 400:
		await get_tree().process_frame
		guard += 1
	await _wait(1.2)
	await _snap("22_end_lose")
	main._start(0, 0)
	await _fly(0.5, 0, 0)
	world.score = 1240
	world.got = 30
	world._finish(true)
	await _wait(1.4)
	await _snap("23_end_win")
	main._start(0, 0)
	await _fly(0.5, 0, 0)
	main._pause()
	await _wait(0.5)
	await _snap("24_pause")
	get_tree().quit()
