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


func _run() -> void:
	await _wait(1.5)
	await _snap("1_menu")
	main._start(0, 0)
	await _fly(1.8, 0.3, 0.6)
	await _snap("2_play_day")
	for q in 3:
		SaveData.data.settings.quality = q
		Game.apply_settings()
		await _fly(0.3, 0.0, 0.2)
		print("[perf] quality=%s draw_calls=%d objects=%d primitives=%d" % [Game.quality().name,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	SaveData.data.settings.quality = 1
	Game.apply_settings()
	await _fly(2.0, 0.0, -1.0)
	world.energy = 60.0
	await _fly(1.2, -0.2, -0.3)
	await _snap("3_low_monsters")
	main._start(0, 3)
	await _fly(1.5, 0.0, 0.3)
	await _snap("4_sunset")
	main._start(0, 8)
	await _fly(1.5, 0.2, 0.3)
	await _snap("5_night")
	world.toggle_view()
	await _fly(1.0, 0.0, 0.5)
	await _snap("6_first_person")
	world.toggle_view()
	# قرب القرية
	main._start(0, 1)
	world.pos = world.village_pos + Vector3(0, 26, 55).rotated(Vector3.UP, world.yaw)
	world.yaw = atan2(-(world.village_pos.x - world.pos.x), -(world.village_pos.z - world.pos.z))
	world.set("_cam_pos", world.pos - world.fwd() * GameWorld.CAM_BACK + Vector3(0, GameWorld.CAM_UP, 0))
	await _fly(0.3, 0.0, 0.0)
	await _snap("7_village")
	main._start(0, 0)
	world.energy = 0.0
	world.pos.y = 6.0
	var g := 0
	while world.state != GameWorld.State.FALL and g < 400:
		world.in_y = -1.0
		await get_tree().process_frame
		g += 1
	for i in 25:
		await get_tree().process_frame
	await _snap("8_fall")
	var guard := 0
	while world.state != GameWorld.State.END and guard < 400:
		world.in_y = -1.0
		await get_tree().process_frame
		guard += 1
	await _wait(1.0)
	await _snap("9_end")
	main._start(0, 0)
	await _fly(0.5, 0, 0)
	main._pause()
	await _wait(0.5)
	await _snap("10_pause")
	main.ui.show_settings("pause")
	await _wait(0.5)
	await _snap("11_settings")
	get_tree().quit()
