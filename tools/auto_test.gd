extends Node
## اختبار آلي: "طيار آلي" يلعب مراحل كاملة ويتأكد أن الفوز والسقوط والحفظ تعمل.
## التشغيل: godot --headless --fixed-fps 60 res://scenes/main.tscn -- --autotest
## (لا يعمل في النسخة المنشورة؛ فقط عندما نمرر --autotest)

var main: Node
var world: GameWorld
var phase := 0
var t := 0.0
var results := []
var fails := 0
var rescued := false
var events := {}


var revive_seen := 0

## المراحل: [العالم، المرحلة، النوع، الوصف]. النوع: win = يجب الفوز، info = للمعلومة فقط.
const RUNS := [
	[0, 0, "win", "forest level 1 autopilot (expect win)"],
	[0, 4, "info", "forest level 5 GATE autopilot (info only)"],
	[0, 9, "info", "forest level 10 GATE autopilot (info only)"],
	[1, 0, "win", "snow level 1 autopilot with wind (expect win)"],
	[2, 0, "win", "desert level 1 autopilot with bats (expect win)"],
	[1, 4, "info", "snow level 5 GATE (info only)"],
	[2, 4, "info", "desert level 5 GATE (info only)"],
]
const DIVE := 7         # سقوط بلا شحنات: بطاقة الإنقاذ ثم السقوط (= عدد RUNS)
const REVIVE := 8       # سقوط مع شحنات: نستخدم البطاقة
const RESCUE := 9       # زر الإنقاذ العادي
const LAST := RESCUE


func _ready() -> void:
	main = get_parent()
	world = main.world
	main.ui.auto_daily = false
	world.level_finished.connect(_on_finish)
	world.revive_offer.connect(func(on: bool):
		if on:
			revive_seen += 1)
	world.popup.connect(func(txt: String, _c: Color):
		if not txt.begins_with("+"):
			events[txt] = events.get(txt, 0) + 1)
	print("[test] start")
	_next()


func _next() -> void:
	t = 0.0
	rescued = false
	revive_seen = 0
	if phase < RUNS.size():
		var r: Array = RUNS[phase]
		print("[test] ", r[3])
		SaveData.charges = 6
		main._start(r[0], r[1])
		return
	match phase:
		DIVE:
			print("[test] dive with no energy and no charges (expect revive card, timeout, fall, lose)")
			SaveData.charges = 0
			main._start(0, 0)
			world.energy = 0.0
		REVIVE:
			print("[test] dive with no energy but 2 charges (use the revive card)")
			SaveData.charges = 2
			main._start(0, 0)
			world.energy = 0.0
		RESCUE:
			print("[test] rescue charge")
			SaveData.charges = 3
			main._start(0, 0)
			world.pos.y = 8.0
			world.energy = 10.0
		_:
			_done()


func _process(delta: float) -> void:
	if phase > LAST:
		return
	t += delta
	if phase == REVIVE and world.state == GameWorld.State.REVIVE and not rescued:
		rescued = true
		_check(main.ui._revive != null, "revive card shown")
		var before := SaveData.charges
		world.rescue()
		_check(world.state == GameWorld.State.PLAY and SaveData.charges == before - 1, "revive card used a charge and play continued")
		_check(main.ui._revive == null, "revive card closed")
	if world.state == GameWorld.State.PLAY:
		if phase < RUNS.size():
			_autopilot()
		elif phase == DIVE or (phase == REVIVE and not rescued):
			world.in_x = 0.0
			world.in_y = -1.0
			world.energy = 0.0
		elif phase == REVIVE and rescued:
			world.in_y = 0.3
			if t > 3.0:
				_check(world.pos.y > 3.0, "flying again after revive (y=%.1f)" % world.pos.y)
				phase += 1
				_next()
		elif phase == RESCUE:
			world.in_y = 0.0
			if t > 0.5 and not rescued:
				rescued = true
				var before := SaveData.charges
				world.rescue()
				_check(SaveData.charges == before - 1, "rescue used a charge")
				_check(world.energy >= 65.0, "rescue refilled energy")
				_check(world.vy > 20.0, "rescue boosted up")
			if t > 1.5:
				_check(world.pos.y > 8.0, "player rose after rescue (y=%.1f)" % world.pos.y)
				phase += 1
				_next()
	if t > 240.0:
		_check(false, "phase %d timed out (state=%d dist=%.0f y=%.1f e=%.0f)" % [phase, world.state, world.village_dist, world.pos.y, world.energy])
		phase += 1
		_next()


## يتجه إلى أقرب كرة أمامه، وإن لم توجد فإلى القرية.
func _autopilot() -> void:
	var f := world.fwd()
	var best: Vector3 = Vector3.INF
	var best_d := 1e9
	for os: Array in world.orbs.groups:
		for o: Dictionary in os:
			if not o.alive:
				continue
			var p: Vector3 = (o.node as Node3D).position
			var rel := p - world.pos
			var ahead := rel.x * f.x + rel.z * f.z
			if ahead < 6.0 or ahead > 120.0 or p.y < 20.0 or p.y > world.ceiling - 1.0:
				continue
			var side := absf(rel.x * -f.z + rel.z * f.x)
			if side > ahead * 0.8:
				continue
			var d := ahead + side * 2.0
			if d < best_d:
				best_d = d
				best = p
	var tgt_y := 40.0
	var ang := world.compass_angle()
	if best != Vector3.INF and world.village_dist > 150.0:
		var rel := best - world.pos
		var orb_ang := atan2(rel.x * -f.z + rel.z * f.x, rel.x * f.x + rel.z * f.z)
		# نطارد الكرة فقط إذا كانت تقريباً في طريق القرية (حتى لا ندور بلا نهاية)
		if absf(wrapf(orb_ang - ang, -PI, PI)) < 0.7 or world.energy < 35.0:
			ang = orb_ang
		tgt_y = best.y
	tgt_y = minf(tgt_y, world.ceiling - 2.0)
	# تجنّب غيوم العاصفة القريبة أمامنا
	for st: Dictionary in world.storms.list:
		if not st.on:
			continue
		var sp: Vector3 = (st.node as Node3D).position
		var rel := sp - world.pos
		var ahead := rel.x * f.x + rel.z * f.z
		var side := rel.x * -f.z + rel.z * f.x
		if ahead > 0.0 and ahead < 45.0 and absf(side) < 12.0 and absf(rel.y) < 10.0:
			ang = -1.0 if side > 0.0 else 1.0
			tgt_y = sp.y - 12.0 if world.pos.y < sp.y else sp.y + 10.0
	if world.rescue_hot():
		world.rescue()
	world.in_x = _drag_for(clampf(ang * 2.5, -1.0, 1.0))
	world.in_y = _drag_for(clampf((tgt_y - world.pos.y) / 6.0, -1.0, 1.0))


## مثل لاعب حقيقي: يسحب أبعد قليلاً ليحصل على الالتفاف الذي يريده (عكس منحنى التحكم).
func _drag_for(want: float) -> float:
	var y := absf(want)
	if y < 0.001:
		return 0.0
	var v := (-0.35 + sqrt(0.1225 + 2.6 * y)) / 1.3
	return signf(want) * minf(1.0, GameWorld.DEAD_ZONE + v * (1.0 - GameWorld.DEAD_ZONE))


func _on_finish(r: Dictionary) -> void:
	print("[test]   events: ", events)
	events.clear()
	print("[test]   finished ok=%s stars=%d score=%d got=%d/%d time=%.1fs" % [r.ok, r.stars, r.score, r.got, world.spawned, t])
	if phase < RUNS.size():
		var run: Array = RUNS[phase]
		if run[2] == "win":
			_check(r.ok, "autopilot reached the village (%s)" % run[3])
		else:
			print("[test]   (info) %s" % ("won" if r.ok else "lost"))
	elif phase == DIVE:
		_check(revive_seen == 1, "revive card offered before the fall")
		_check(not r.ok and world.fall_t > 3.0, "fall cinematic played then lost")
	phase += 1
	await get_tree().create_timer(0.5).timeout
	_next()


func _check(ok: bool, what: String) -> void:
	print("[test]   %s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1


## اختبار دقيق: نضع جوهرة ذهبية وياقوتة حمراء أمام اللاعب مباشرة ونتأكد أنه يلتقطهما.
func _orb_pickup_test() -> void:
	main._start(0, 0)
	await get_tree().process_frame
	var os: Array = world.orbs.groups[0]
	var gold: Dictionary = os[0]
	var cry: Dictionary = os[1]
	gold.kind = Orbs.GOLD
	cry.kind = Orbs.RUBY
	(gold.node as Node3D).position = world.pos + world.fwd() * 4.0
	(cry.node as Node3D).position = world.pos + world.fwd() * 12.0
	var e0 := world.energy
	var c0 := SaveData.charges
	for i in 40:
		world.in_y = 0.0
		await get_tree().process_frame
	_check(world.got >= 2, "orbs in the flight path are collected (got=%d)" % world.got)
	_check(world.energy > e0, "gold orb added energy")
	_check(SaveData.charges == c0 + 1, "ruby added a rescue charge")
	_check(world.score > 0, "orb gave points (%d)" % world.score)


## الرياح: نجبر هبّة ونتأكد أنها تدفع اللاعب جانباً.
func _wind_test() -> void:
	main._start(1, 3)
	await get_tree().process_frame
	var hz := world.hazard as WindHazard
	_check(hz != null, "snow world has a wind hazard")
	if hz == null:
		return
	hz.next = 0.0
	for i in 150:
		world.in_x = 0.0
		world.in_y = 0.0
		world.energy = 80.0
		await get_tree().process_frame
		if hz.phase == WindHazard.Phase.GUST and hz.t > 0.8:
			break
	_check(world.wind.length() > 2.0, "gust pushes the player (wind=%.1f)" % world.wind.length())
	_check(not world.hazard_info().is_empty(), "HUD gets wind info")


## الخفافيش: نضع خفاشاً منقضّاً أمام اللاعب ونتأكد أنه يأخذ طاقة.
func _bat_test() -> void:
	main._start(2, 3)
	await get_tree().process_frame
	await get_tree().process_frame
	var bs := world.hazard as BatSwarm
	_check(bs != null and bs.bats.size() == world.cfg.bats, "desert world has %d bats" % world.cfg.bats)
	if bs == null:
		return
	world.pos.y = 18.0
	var b: Dictionary = bs.bats[0]
	b.state = BatSwarm.DIVE
	b.t = 0.0
	(b.node as Node3D).global_position = world.pos + world.fwd() * 6.0
	b.vel = -world.fwd() * 20.0
	var e0 := world.energy
	for i in 30:
		world.in_y = 0.0
		await get_tree().process_frame
	_check(world.energy < e0 - 8.0, "bat hit takes energy (%.0f -> %.0f)" % [e0, world.energy])


## الواجهة: المتجر التجريبي والشراء واللغة.
func _ui_test() -> void:
	main._to_menu()
	var ui: UiRoot = main.ui
	_check(ui.screen == "home", "home screen shown")
	ui.show_map()
	_check(ui.map.visible, "world map shown")
	ui.show_intro(1, 4)
	await get_tree().process_frame
	_check(ui.overlay_open(), "level intro opened")
	ui.show_store()
	await get_tree().create_timer(0.6).timeout
	_check(Store.state == Store.State.READY and Store.is_test(), "test store ready")
	var c0 := SaveData.charges
	(Store.backend as TestBackend).next_result = TestBackend.Result.SUCCESS
	Store.buy("charges_15")
	await get_tree().create_timer(0.8).timeout
	_check(SaveData.charges == c0 + 15, "buying 15 charges credits them (%d -> %d)" % [c0, SaveData.charges])
	ui.show_daily()
	await get_tree().process_frame
	ui.back()
	ui.back()
	ui.back()
	await get_tree().process_frame
	_check(not ui.overlay_open(), "back button closes overlays")
	var lang := Game.language()
	Game.set_language("ar")
	await get_tree().process_frame
	_check(tr("PLAY") == "العب" and ui.full.layout_direction == Control.LAYOUT_DIRECTION_RTL, "Arabic switches text and direction")
	Game.set_language("en")
	await get_tree().process_frame
	_check(tr("PLAY") == "Play" and ui.full.layout_direction == Control.LAYOUT_DIRECTION_LTR, "English switches back")
	Game.set_language(lang)
	ui.back()


func _done() -> void:
	await _orb_pickup_test()
	await _wind_test()
	await _bat_test()
	await _ui_test()
	_check(FileAccess.file_exists("user://save.json"), "save file written")
	SaveData.load_game()
	_check(SaveData.star("forest", 0) >= 1, "stars saved for level 1")
	print("[test] DONE fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)
