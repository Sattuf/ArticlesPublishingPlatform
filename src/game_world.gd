class_name GameWorld
extends Node3D
## قلب اللعبة: حركة الطائر، الطاقة، الاصطدامات، النقاط، الكاميرا، والسقوط.
## كل الأرقام هنا منقولة كما هي من النموذج (forest-flyer-game.html) حتى يبقى الإحساس نفسه.

signal popup(text: String, color: Color)
signal level_finished(result: Dictionary)
signal joystick(active: bool, origin: Vector2, offset: Vector2)
signal pause_requested
signal view_changed
signal revive_offer(active: bool)   ## بطاقة "أنت تسقط!" تظهر/تختفي

enum State { MENU, PLAY, PAUSE, FALL, END, REVIVE }

const REVIVE_TIME := 4.0    ## ثوانٍ (حقيقية) لاتخاذ القرار قبل السقوط
const REVIVE_SLOW := 0.25

const START_Y := 36.0
const START_ENERGY := 75.0
const DANGER_Y := 16.0
const WIN_RADIUS := 30.0
const JOY_RANGE := 100.0    ## كم بكسل تسحب إصبعك لتصل للحد الأقصى
const DEAD_ZONE := 0.08     ## حركة صغيرة جداً في المنتصف لا تؤثر (رجفة الإصبع)
const STEER_SMOOTH := 10.0  ## سرعة وصول الالتفاف للقيمة المطلوبة (أعلى = أسرع، 10 ≈ عُشر ثانية)
const STEER_SENS := [0.75, 1.0, 1.3]  ## حساسية التحكم: منخفضة / متوسطة / عالية
const CAM_BACK := 7.5
const CAM_UP := 2.4
const FOV_BASE := 54.0      ## زاوية الرؤية الأفقية (الشاشة طولية)

var state: State = State.MENU
var world: WorldDef
var world_index := 0
var level_index := 0
var cfg: LevelDef
var ui_blocks: Callable      ## تعطيها الواجهة: هل هذه النقطة فوق زر؟

# اللاعب
var pos := Vector3(0, START_Y, 0)
var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var vy := 0.0

# الإدخال: من -1 إلى 1
var in_x := 0.0
var in_y := 0.0
var sx := 0.0
var sy := 0.0

# حالة المرحلة
var energy := START_ENERGY
var speed := 30.0
var score := 0
var combo := 0
var combo_t := 0.0
var got := 0
var spawned := 0
var hurt := 0.0
var hit_cd := 0.0
var growl_cd := 0.0
var fall_t := 0.0
var ceiling := 58.0
var village_dist := 0.0
var _near_cheered := false   ## هتاف "يلا!" عند الاقتراب من القرية مرة واحدة
var start_dist := 1.0
var fall_point := Vector3.ZERO
var rescues := 0
var time_scale := 1.0
var clock := 0.0
var flap_ph := 0.0
var village_pos := Vector3(0, 0, -99999)
var wind := Vector3.ZERO  ## تدفع اللاعب جانباً (هبّات الجبال الثلجية)
var hazard: Node3D        ## خطر العالم الخاص (رياح / خفافيش) أو null
var revive_t := 0.0       ## الوقت المتبقي في بطاقة الإنقاذ
var revive_hold := false  ## المتجر مفتوح فوق البطاقة: نوقف العدّاد

var env: SkyEnv
var forest: Forest
var village: Village
var orbs: Orbs
var storms: Storms
var monsters: Monsters
var flyer: Flyer
var cam: Camera3D
var fp_left: Node3D
var fp_right: Node3D
var _rescue_fx: CPUParticles3D
var _cam_pos := Vector3(0, 40, 8)
var _touch := -1
var _touch_origin := Vector2.ZERO


func _ready() -> void:
	env = SkyEnv.new()
	add_child(env)
	forest = Forest.new()
	add_child(forest)
	village = Village.new()
	add_child(village)
	orbs = Orbs.new()
	orbs.runner = self
	add_child(orbs)
	storms = Storms.new()
	add_child(storms)
	monsters = Monsters.new()
	add_child(monsters)
	flyer = Flyer.new()
	add_child(flyer)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.near = 0.05
	cam.far = 650.0
	cam.fov = FOV_BASE
	add_child(cam)
	cam.make_current()
	fp_left = flyer.make_wing(-1, false)
	fp_right = flyer.make_wing(1, false)
	cam.add_child(fp_left)
	cam.add_child(fp_right)
	_rescue_fx = Mats.burst(40, UiKit.CYAN, 0.7, 10.0, 0.8)
	add_child(_rescue_fx)
	get_viewport().size_changed.connect(_layout_fp_wings)
	_layout_fp_wings()
	Game.settings_changed.connect(_apply_quality)
	world = Worlds.get_world(0)
	_apply_quality()


func fwd() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func _apply_quality() -> void:
	var q := Game.quality()
	env.set_quality(q)
	forest.build(world, q.trees, q.bushes, q.shadows)
	orbs.set_quality(q)
	flyer.set_quality(q)


# ---------- الانتقال بين الحالات ----------

func _clear_hazard() -> void:
	if hazard:
		hazard.queue_free()
		hazard = null
	wind = Vector3.ZERO


func enter_menu(w: int, preview_level: int) -> void:
	_clear_hazard()
	Game.monitoring = false
	state = State.MENU
	world_index = w
	world = Worlds.get_world(w)
	cfg = world.level(preview_level)
	_prepare_world()
	village.hide_all()
	village_pos = Vector3(0, 0, -99999)
	forest.set_clearings(Vector2(0, -99999), Vector2(0, -99999))
	env.set_village(village_pos)
	storms.clear()
	monsters.clear()
	pos.y = START_Y
	roll = 0.0
	pitch = 0.0
	vy = 0.0
	energy = START_ENERGY
	hurt = 0.0
	fall_t = 0.0
	orbs.reset()
	_end_touch()
	_apply_view()


func start_level(w: int, l: int) -> void:
	_clear_hazard()
	world_index = w
	world = Worlds.get_world(w)
	level_index = l
	cfg = world.level(l)
	SaveData.data.last_world = w
	pos = Vector3(0, START_Y, 0)
	yaw = 0.0
	pitch = 0.0
	roll = 0.0
	vy = 0.0
	sx = 0.0
	sy = 0.0
	energy = START_ENERGY
	speed = 30.0
	score = 0
	combo = 0
	combo_t = 0.0
	got = 0
	hurt = 0.0
	hit_cd = 0.0
	growl_cd = 0.0
	fall_t = 0.0
	rescues = 0
	time_scale = 1.0
	wind = Vector3.ZERO
	village_pos = Vector3(-sin(cfg.angle) * cfg.dist, 0, -cos(cfg.angle) * cfg.dist)
	_prepare_world()
	forest.set_clearings(Vector2(village_pos.x, village_pos.z), Vector2(0, -99999))
	env.set_village(village_pos)
	village.place(village_pos, cfg.night, world.village_style)
	state = State.MENU  # حتى لا تُحسب الكرات الأولى مرتين
	orbs.reset()
	storms.reset(self, cfg.storms)
	monsters.clear()
	spawned = Orbs.GROUPS * Orbs.PER
	start_dist = Vector2(village_pos.x, village_pos.z).length()
	village_dist = start_dist
	_near_cheered = false
	_cam_pos = Vector3(0, START_Y + 2.4, CAM_BACK)
	state = State.PLAY
	Game.start_monitoring()
	hazard = world.make_hazard(cfg)
	if hazard:
		add_child(hazard)
	_end_touch()
	_apply_view()
	Sfx.voice("go", 1.0, true)


func _prepare_world() -> void:
	var q := Game.quality()
	forest.build(world, q.trees, q.bushes, q.shadows)
	monsters.build(world)
	env.apply(world, cfg)


func pause() -> void:
	if state == State.PLAY:
		state = State.PAUSE
		Game.monitoring = false
		_end_touch()


func resume() -> void:
	if state == State.PAUSE:
		state = State.PLAY
		Game.start_monitoring()


func toggle_view() -> void:
	SaveData.data.view = "tp" if SaveData.data.view == "fp" else "fp"
	SaveData.save_game()
	_apply_view()
	view_changed.emit()


func _fp_view() -> bool:
	return SaveData.data.view == "fp" and (state == State.PLAY or state == State.PAUSE or state == State.REVIVE or (state == State.END and fall_t <= 0.0))


func _apply_view() -> void:
	var fp := _fp_view()
	fp_left.visible = fp
	fp_right.visible = fp
	flyer.visible = not fp


# ---------- شحنة الإنقاذ ----------

func can_rescue() -> bool:
	return (state == State.PLAY or state == State.REVIVE) and SaveData.charges > 0


func rescue() -> void:
	if not can_rescue():
		return
	SaveData.charges -= 1
	SaveData.add_stat("revives")
	SaveData.save_game()
	rescues += 1
	if state == State.REVIVE:
		state = State.PLAY
		revive_hold = false
		pos.y = maxf(pos.y, 1.3)
		revive_offer.emit(false)
	energy = maxf(energy, 65.0)
	vy = 22.0
	hurt = 0.0
	monsters.send_back()
	_rescue_fx.global_position = pos
	_rescue_fx.restart()
	_rescue_fx.emitting = true
	popup.emit(tr("POP_RESCUE"), UiKit.CYAN)
	Sfx.play("rescue")
	Sfx.voice("comeon", 1.0, true)
	Game.vibrate(120, 0.9)


# ---------- الإدخال: السحب على الشاشة ----------

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).physical_keycode:
			KEY_R, KEY_ENTER: rescue()
			KEY_ESCAPE, KEY_P: pause_requested.emit()
			KEY_V:
				if state == State.PLAY:
					toggle_view()
	if state != State.PLAY:
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and _touch == -1:
			if ui_blocks.is_valid() and ui_blocks.call(t.position):
				return
			_touch = t.index
			_touch_origin = t.position
			joystick.emit(true, _touch_origin, Vector2.ZERO)
		elif not t.pressed and t.index == _touch:
			_end_touch()
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index == _touch:
			var off := d.position - _touch_origin
			in_x = clampf(off.x / JOY_RANGE, -1.0, 1.0)
			in_y = clampf(-off.y / JOY_RANGE, -1.0, 1.0)
			joystick.emit(true, _touch_origin, Vector2(in_x, -in_y))


func _end_touch() -> void:
	_touch = -1
	in_x = 0.0
	in_y = 0.0
	joystick.emit(false, Vector2.ZERO, Vector2.ZERO)


func _keys() -> Vector2:
	var kx := float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)) \
		- float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A))
	var ky := float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_SPACE)) \
		- float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S))
	return Vector2(kx, ky)


# ---------- كل إطار ----------

func _process(delta: float) -> void:
	var raw := minf(delta, 0.033)
	clock += raw
	# الحركة البطيئة: عندما تكون الطاقة قليلة وقريباً من الأرض ولديك شحنة.
	var crit := state == State.PLAY and SaveData.charges > 0 and energy < 14.0 and pos.y < 12.0
	time_scale += ((0.4 if crit else 1.0) - time_scale) * minf(1.0, raw * 6.0)
	var dt := raw * time_scale
	match state:
		State.PLAY:
			_update_play(dt)
			if state == State.PLAY:
				monsters.update(self, dt)
		State.FALL:
			_update_fall(raw)
		State.REVIVE:
			_update_revive(raw)
		State.MENU:
			_update_menu(raw)
		State.END:
			if fall_t > 0.0:
				monsters.update(self, raw * 0.3)
	forest.recenter(pos)
	env.follow(pos)
	village.update_beam(pos)
	_update_pose(raw)
	_update_camera(raw)
	orbs.animate(clock, raw)
	storms.animate(self, raw)
	village.animate(clock)


func _update_play(dt: float) -> void:
	var ef := energy / 100.0
	var k := _keys()
	# التحكم: منطقة ميتة + منحنى (الحركات الصغيرة دقيقة) + تنعيم (انتقال سلس)
	var tx := shape_input(clampf(in_x + k.x, -1.0, 1.0)) * steer_sensitivity()
	var ty := shape_input(clampf(in_y + k.y, -1.0, 1.0))
	sx += (clampf(tx, -1.3, 1.3) - sx) * minf(1.0, dt * STEER_SMOOTH)
	sy = ty  # الصعود منعّم أصلاً عبر السرعة العمودية vy
	speed = 14.0 + 24.0 * ef
	yaw -= sx * 1.25 * dt
	var climb := 0.0
	if sy > 0.0:
		climb = sy * 16.0 * (0.25 + 0.75 * ef) if energy > 0.0 else 0.0
	else:
		climb = sy * 14.0
	vy += ((climb - 3.2) - vy) * minf(1.0, dt * 3.0)
	pos.y += vy * dt
	# السقف: كلما قلّت الطاقة انخفض أقصى ارتفاع تستطيع بلوغه.
	ceiling = 6.0 + ef * 52.0
	if pos.y > ceiling:
		pos.y += (ceiling - pos.y) * minf(1.0, dt * 2.0)
		if vy > 0.0:
			vy *= 0.6
	energy = maxf(0.0, energy - (cfg.drain + (2.0 if sy > 0.2 else 0.0)) * dt)
	var f := fwd()
	pos += f * speed * dt + wind * dt
	hurt = maxf(0.0, hurt - dt)
	hit_cd -= dt
	growl_cd -= dt
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
	if hazard:
		hazard.update(self, dt)

	if pos.y < 1.3:
		if energy <= 0.5:
			_offer_revive()
			return
		pos.y = 1.3
		vy = 12.0
		_damage(15.0, tr("POP_BITE"), UiKit.PURPLE, 1.0)
		Sfx.play("bite")
		Sfx.voice("oh", 0.4)
		Game.vibrate(90, 0.8)
	if hit_cd <= 0.0 and forest.hit(pos):
		hit_cd = 0.9
		_damage(15.0, tr(world.hit_key), UiKit.RED, 0.9)
		yaw += (randf() - 0.5) * 0.6
		vy = maxf(vy, 4.0)
		Sfx.play("tree")
		Sfx.voice("oh", 0.3)
		Game.vibrate(50, 0.6)
	orbs.update_play()
	storms.update_play(self)
	village_dist = Vector2(village_pos.x - pos.x, village_pos.z - pos.z).length()
	if not _near_cheered and progress() > 0.8:
		_near_cheered = true
		Sfx.voice("comeon", 1.0, true)
	if village_dist < WIN_RADIUS:
		_finish(true)


## يحوّل حركة الإصبع (-1..1) إلى قيمة التحكم: يتجاهل الرجفة الصغيرة،
## ويجعل الحركات الصغيرة لطيفة والكبيرة قوية.
static func shape_input(x: float) -> float:
	var a := absf(x)
	if a < DEAD_ZONE:
		return 0.0
	var v := (a - DEAD_ZONE) / (1.0 - DEAD_ZONE)
	return signf(x) * (0.35 * v + 0.65 * v * v)


func steer_sensitivity() -> float:
	return STEER_SENS[clampi(int(SaveData.setting("steer")), 0, STEER_SENS.size() - 1)]


func _damage(amount: float, text: String, color: Color, hurt_amount: float) -> void:
	energy = maxf(0.0, energy - amount)
	hurt = hurt_amount
	combo = 0
	popup.emit(text, color)


## تُستدعى من Orbs عند التقاط كرة.
func on_orb(kind: int) -> void:
	got += 1
	var gold := kind == Orbs.GOLD
	energy = minf(100.0, energy + Orbs.ENERGY[kind])
	combo = combo + 1 if combo_t > 0.0 else 1
	combo_t = 1.8
	var mult := mini(5, 1 + combo / 4)
	var pts := roundi(Orbs.POINTS[kind] * mult * (1.0 + speed / 38.0))
	score += pts
	if kind == Orbs.RUBY:
		# الياقوت الأحمر: أغلى وأقوى جوهرة — شحنة إنقاذ ونقاط كثيرة.
		SaveData.charges += 1
		SaveData.save_game()
		popup.emit(tr("POP_CHARGE") + "  +%d" % pts, Orbs.HALO[Orbs.RUBY].lightened(0.3))
		Sfx.play("crystal")
		Sfx.voice("wow", 0.8)
		Game.vibrate(30, 0.4)
		return
	popup.emit("+%d" % pts, Color("#ffe066") if gold else Orbs.HALO[kind].lightened(0.55))
	if gold:
		Sfx.play("gold")
		Sfx.voice("wow", 0.35)
	else:
		Sfx.play("orb", combo)
	if combo == 5:
		Sfx.voice("great")
	elif combo >= 10 and combo % 5 == 0:
		Sfx.voice(["wow", "excellent", "great"].pick_random())


func on_bat() -> void:
	if hit_cd > 0.0:
		return
	hit_cd = 0.6
	_damage(10.0, tr("POP_BAT"), UiKit.RED, 0.8)
	Sfx.play("squeak")
	Sfx.voice("oh", 0.25)
	Game.vibrate(70, 0.7)


func on_storm() -> void:
	_damage(18.0, tr("POP_STORM"), UiKit.STORM, 0.9)
	Sfx.play("storm")
	Game.vibrate(60, 0.6)


func on_monster_grab() -> void:
	hit_cd = 1.0
	vy = maxf(vy, 7.0)
	_damage(12.0, tr("POP_GRAB"), UiKit.PURPLE, 1.0)
	Sfx.play("grab")
	Game.vibrate(90, 0.9)


func _update_menu(raw: float) -> void:
	yaw += sin(clock * 0.25) * 0.12 * raw
	pos += fwd() * 12.0 * raw
	pos.y += (START_Y - pos.y) * raw
	vy = 0.0
	sx = sin(clock * 0.25) * -0.25
	sy = 0.0
	orbs.update_menu()


# ---------- بطاقة الإنقاذ الأخيرة ----------
# قبل السقوط: يتباطأ الزمن 4 ثوانٍ ويظهر خيار استخدام شحنة (أو شراء شحنات).

func _offer_revive() -> void:
	state = State.REVIVE
	revive_t = REVIVE_TIME
	revive_hold = false
	pos.y = 1.3
	vy = 0.0
	_end_touch()
	Game.monitoring = false
	revive_offer.emit(true)
	Sfx.play("growl")
	Game.vibrate(150, 0.8)


func _update_revive(raw: float) -> void:
	if not revive_hold:
		revive_t -= raw
	var dt := raw * REVIVE_SLOW
	pos += fwd() * speed * 0.3 * dt
	monsters.update(self, dt)
	if revive_t <= 0.0:
		give_up()


## اللاعب رفض أو انتهى الوقت: يبدأ السقوط.
func give_up() -> void:
	if state != State.REVIVE:
		return
	revive_hold = false
	revive_offer.emit(false)
	_start_fall()


# ---------- السقوط بين الوحوش ----------

func _start_fall() -> void:
	state = State.FALL
	fall_t = 0.0
	var f := fwd()
	fall_point = Vector3(pos.x + f.x * 8.0, 0, pos.z + f.z * 8.0)
	forest.set_clearings(Vector2(village_pos.x, village_pos.z), Vector2(fall_point.x, fall_point.z))
	_end_touch()
	_apply_view()
	monsters.surround(self)
	Sfx.play("fall")
	Sfx.voice("oh", 1.0, true)
	Game.vibrate(400, 1.0)
	popup.emit(tr("POP_FELL"), UiKit.PURPLE)


func _update_fall(dt: float) -> void:
	fall_t += dt
	var f := fwd()
	var k := maxf(0.0, 1.0 - fall_t / 1.2)
	pos += f * 14.0 * k * dt
	vy -= 14.0 * dt
	pos.y = maxf(0.5, pos.y + vy * dt)
	if pos.y <= 0.5:
		vy = 0.0
	roll += dt * 2.5 * k
	pitch = maxf(-1.2, pitch - dt * 1.5)
	monsters.update(self, dt)
	if fall_t > 3.4:
		_finish(false)


func _finish(ok: bool) -> void:
	state = State.END
	Game.monitoring = false
	time_scale = 1.0
	_end_touch()
	_clear_hazard()
	var ratio := float(got) / spawned if spawned > 0 else 0.0
	var stars := 0
	if ok:
		stars = 1 + int(ratio >= 0.2) + int(ratio >= 0.38)
	var before := SaveData.total_stars()
	if ok:
		SaveData.charges += 1
	var new_best := SaveData.record(world.id, level_index, stars, score)
	SaveData.add_stat("plays")
	if ok:
		SaveData.add_stat("wins")
	SaveData.save_game()
	var gifts := Skins.newly_unlocked(before, SaveData.total_stars())
	Sfx.play("win" if ok else "lose")
	if ok:
		Sfx.voice("wow" if stars == 3 else "excellent", 1.0, true)
	else:
		# ضحكة خفيفة بعد "واه واه واااه" الكوميدية.
		get_tree().create_timer(1.7, true, false, true).timeout.connect(Sfx.voice.bind("laugh", 0.7, true))
	Game.vibrate(60 if ok else 200, 0.7)
	level_finished.emit({
		"ok": ok, "stars": stars, "score": score, "got": got, "new_best": new_best,
		"best": SaveData.best(world.id, level_index), "gifts": gifts, "charges": SaveData.charges,
		"name": cfg.name, "has_next": ok and level_index < SaveData.LEVELS - 1,
		"gate": cfg.is_gate, "world": world_index, "level": level_index,
	})


# ---------- وضعية الطائر والكاميرا ----------

func _update_pose(raw: float) -> void:
	if state == State.PLAY or state == State.MENU:
		roll += ((-sx * 0.35) - roll) * minf(1.0, raw * 4.0)
		pitch += ((vy / 45.0) - pitch) * minf(1.0, raw * 3.0)
	var flapping := state == State.PLAY and sy > 0.15 and energy > 0.0
	flap_ph += raw * (13.0 if flapping else 2.2) + (raw * 20.0 if state == State.FALL else 0.0)
	var amp := 0.38 if flapping else (0.6 if state == State.FALL else 0.05)
	var fl := sin(flap_ph) * amp
	var hs := sin(clock * 60.0) * 0.05 * hurt if hurt > 0.0 else 0.0
	flyer.position = pos
	flyer.rotation = Vector3(pitch * 1.3, yaw, roll * 1.7 + hs * 2.0)
	flyer.animate(fl, flapping, SaveData.charges > 0, clock)
	fp_left.rotation = Vector3(0.38 - sy * 0.1, 0, -(0.14 + fl) - sx * 0.25 + hs)
	fp_right.rotation = Vector3(0.38 - sy * 0.1, 0, (0.14 + fl) - sx * 0.25 + hs)


func _update_camera(raw: float) -> void:
	var f := fwd()
	if _fp_view():
		cam.position = pos
		cam.rotation = Vector3(pitch, yaw, roll)
	else:
		var target: Vector3
		var look: Vector3
		var falling := state == State.FALL or (state == State.END and fall_t > 0.0)
		if falling:
			# كاميرا سينمائية تبتعد وتدور حول مكان السقوط.
			var k := minf(1.0, fall_t / 2.0)
			target = Vector3(fall_point.x - f.x * (11.0 + k * 7.0) - f.z * 8.0 * k,
				maxf(pos.y + 3.0, 6.0 + k * 13.0),
				fall_point.z - f.z * (11.0 + k * 7.0) + f.x * 8.0 * k)
			look = Vector3(pos.x, maxf(1.0, pos.y), pos.z)
		else:
			target = pos - f * CAM_BACK + Vector3(0, CAM_UP, 0)
			look = pos + f * 5.0 + Vector3(0, 0.6, 0)
		target.y = maxf(1.2, target.y)
		var s := minf(1.0, raw * (2.0 if state == State.FALL else 5.0))
		_cam_pos += (target - _cam_pos) * s
		cam.position = _cam_pos
		if _cam_pos.distance_squared_to(look) > 0.01:
			cam.look_at(look, Vector3.UP)
		if state == State.PLAY or state == State.MENU:
			cam.rotate_object_local(Vector3(0, 0, 1), roll * 0.35)
	# زاوية الرؤية تتسع مع السرعة (الطاقة) فتشعر بالاندفاع.
	var tf := FOV_BASE + energy / 100.0 * 12.0 if state == State.PLAY else FOV_BASE + 2.0
	cam.fov += (tf - cam.fov) * minf(1.0, raw * 2.0)


func _layout_fp_wings() -> void:
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(1.0, vp.y)
	var hw := 0.75 * tan(deg_to_rad(FOV_BASE + 8.0) / 2.0)
	var hh := hw / aspect
	var bx := clampf(hw * 0.16, 0.06, 0.12)
	var by := -minf(hh * 0.5, hw * 1.1)
	var bs := clampf(hw * 0.9, 0.26, 0.45)
	fp_left.position = Vector3(-bx, by, -0.75)
	fp_right.position = Vector3(bx, by, -0.75)
	fp_left.scale = Vector3.ONE * bs
	fp_right.scale = Vector3.ONE * bs


# ---------- بيانات للواجهة (HUD) ----------

## زاوية القرية نسبةً لاتجاه الطيران (موجبة = يمين).
func compass_angle() -> float:
	var f := fwd()
	var dx := village_pos.x - pos.x
	var dz := village_pos.z - pos.z
	return atan2(dx * -f.z + dz * f.x, dx * f.x + dz * f.z)


func hazard_info() -> Dictionary:
	if hazard and state == State.PLAY:
		return hazard.hud_info(self)
	return {}


func band_name() -> String:
	if pos.y > 27.0:
		return tr("BAND_HIGH")
	if pos.y > 7.0:
		return tr("BAND_MID")
	return tr("BAND_LOW")


func progress() -> float:
	return clampf(1.0 - village_dist / start_dist, 0.0, 1.0)


func danger_amount() -> float:
	return clampf((DANGER_Y - pos.y) / 12.0, 0.0, 1.0) if pos.y < DANGER_Y else 0.0


func rescue_visible() -> bool:
	return SaveData.charges > 0 and (pos.y < DANGER_Y or energy < 25.0)


func rescue_hot() -> bool:
	return energy < 14.0 and pos.y < 12.0
