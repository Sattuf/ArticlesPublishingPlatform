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


func _ready() -> void:
	main = get_parent()
	world = main.world
	world.level_finished.connect(_on_finish)
	world.popup.connect(func(txt: String, _c: Color):
		if not txt.begins_with("+"):
			events[txt] = events.get(txt, 0) + 1)
	SaveData.charges = 6
	print("[test] start")
	_next()


func _next() -> void:
	t = 0.0
	match phase:
		0:
			print("[test] level 1 autopilot (expect win)")
			main._start(0, 0)
		1:
			print("[test] level 5 autopilot (info only)")
			SaveData.charges = 6
			main._start(0, 4)
		2:
			print("[test] level 10 autopilot (info only: night + 10 storms, hardest)")
			SaveData.charges = 6
			main._start(0, 9)
		3:
			print("[test] dive with no energy (expect fall + lose)")
			main._start(0, 0)
			world.energy = 0.0
		4:
			print("[test] rescue charge")
			SaveData.charges = 3
			main._start(0, 0)
			world.pos.y = 8.0
			world.energy = 10.0
		_:
			_done()


func _process(delta: float) -> void:
	if phase > 4:
		return
	t += delta
	if world.state == GameWorld.State.PLAY:
		match phase:
			0, 1, 2:
				_autopilot()
			3:
				world.in_x = 0.0
				world.in_y = -1.0
				world.energy = 0.0
			4:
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
		ang = atan2(rel.x * -f.z + rel.z * f.x, rel.x * f.x + rel.z * f.z)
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
	world.in_x = clampf(ang * 2.5, -1.0, 1.0)
	world.in_y = clampf((tgt_y - world.pos.y) / 6.0, -1.0, 1.0)


func _on_finish(r: Dictionary) -> void:
	print("[test]   events: ", events)
	events.clear()
	print("[test]   finished ok=%s stars=%d score=%d got=%d/%d time=%.1fs" % [r.ok, r.stars, r.score, r.got, world.spawned, t])
	match phase:
		0: _check(r.ok, "autopilot reached the village")
		1: print("[test]   (info) level 5 %s" % ("won" if r.ok else "lost"))
		2: print("[test]   (info) level 10 %s" % ("won" if r.ok else "lost"))
		3: _check(not r.ok and world.fall_t > 3.0, "fall cinematic played then lost")
	phase += 1
	await get_tree().create_timer(0.5).timeout
	_next()


func _check(ok: bool, what: String) -> void:
	print("[test]   %s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1


## اختبار دقيق: نضع كرة ذهبية وبلّورة أمام اللاعب مباشرة ونتأكد أنه يلتقطهما.
func _orb_pickup_test() -> void:
	main._start(0, 0)
	await get_tree().process_frame
	var os: Array = world.orbs.groups[0]
	var gold: Dictionary = os[0]
	var cry: Dictionary = os[1]
	gold.kind = Orbs.GOLD
	cry.kind = Orbs.CRYSTAL
	(gold.node as Node3D).position = world.pos + world.fwd() * 4.0
	(cry.node as Node3D).position = world.pos + world.fwd() * 12.0
	var e0 := world.energy
	var c0 := SaveData.charges
	for i in 40:
		world.in_y = 0.0
		await get_tree().process_frame
	_check(world.got >= 2, "orbs in the flight path are collected (got=%d)" % world.got)
	_check(world.energy > e0, "gold orb added energy")
	_check(SaveData.charges == c0 + 1, "crystal added a rescue charge")
	_check(world.score > 0, "orb gave points (%d)" % world.score)


func _done() -> void:
	await _orb_pickup_test()
	_check(FileAccess.file_exists("user://save.json"), "save file written")
	SaveData.load_game()
	_check(SaveData.star("forest", 0) >= 1, "stars saved for level 1")
	print("[test] DONE fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)
