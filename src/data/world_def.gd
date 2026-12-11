class_name WorldDef
extends RefCounted
## وصف عالم كامل: اسمه، ألوانه، تضاريسه، أسماء مراحله العشر، وأي خطر خاص به.
## لإضافة عالم جديد في تحديث قادم: انسخ world_snow.gd مثلاً، غيّر الألوان والأسماء والتضاريس،
## أضف النصوص في assets/i18n/strings.csv، ثم أضفه إلى القائمة في worlds.gd. هذا كل شيء.

const GATES := [4, 9]  ## المرحلتان 5 و10 (العدّ يبدأ من صفر)

var id := ""
var order := 0              ## ترتيب العالم (0 الأول) — يزيد الصعوبة قليلاً
var key := ""               ## بادئة النصوص: W_<KEY>, W_<KEY>_SUB, L_<KEY>_1..10
var accent := Color("#3d7a46")
var sky_colors: Array[Color] = []
var hazard_key := ""        ## نص يشرح الخطر الخاص (يظهر قبل المرحلة)
var hit_key := "POP_TREE"   ## نص الاصطدام بالتضاريس

# الأرض
var ground_day := Color("#3d7a46")
var ground_day_b := Color("#56914f")
var ground_night := Color("#1f4a30")
var ground_night_b := Color("#2b5a3a")
var clearing := Color("#9db866")

# التضاريس (ألوان بنظام HSL مثل النموذج)
var trunk := Color("#5a3b26")
var foliage_hsl_min := Vector3(0.27, 0.42, 0.20)
var foliage_hsl_max := Vector3(0.37, 0.62, 0.33)
var rock_hsl_min := Vector3(0.08, 0.1, 0.45)
var rock_hsl_max := Vector3(0.12, 0.15, 0.55)
var rock := Color("#8d8a7e")
var snow := 0.0             ## ثلج على القمم (0..1)
var sway := 1.0             ## تمايل الأوراق

# القرية والوحوش
var village_style := "wood"  ## wood | snow | adobe
var monster_body := Color("#4b2a63")
var monster_belly := Color("#7a4e8f")
var monster_eye := Color("#ffe14d")
var dust := Color("#6b5a40")


var title: String:
	get: return tr("W_" + key)

var subtitle: String:
	get: return tr("W_" + key + "_SUB")


func level_name(i: int) -> String:
	return tr("L_%s_%d" % [key, i + 1])


## أرقام المرحلة i. المرحلتان 5 و10 بوابتان: أطول وأسرع استنزافاً وطاقة أقل.
## (انظر docs/03-system-design.md — قسم الصعوبة)
func level(i: int) -> LevelDef:
	var L := LevelDef.new()
	var w := order
	L.world_id = id
	L.index = i
	L.name = level_name(i)
	L.sky = sky_colors[i]
	L.night = maxf(0.0, (i - 5) / 4.0)
	L.angle = 0.0 if i == 0 else fposmod(i * 2.39996 + w * 1.1, TAU) - PI
	L.dist = 800.0 + i * 170.0 + w * 150.0
	L.drain = 4.0 + i * 0.55 + w * 0.4
	L.storms = 1 + i
	L.monster_speed = 7.0 + i * 0.45 + w * 0.5
	L.is_gate = i in GATES
	if L.is_gate:
		L.dist *= 1.4
		L.drain += 1.4
		L.storms = mini(12, L.storms + 3)
		L.monster_speed += 2.0
		L.gold_chance = 0.14
		L.crystal_chance = 0.04
	if w == 0 and i < 2:
		# مساعدة خفيفة للاعب الجديد في أول مرحلتين: الطاقة تنفد أبطأ قليلاً
		L.drain *= 0.85
	configure_level(L)
	return L


## كل عالم يضيف أرقام خطره الخاص هنا.
func configure_level(_L: LevelDef) -> void:
	pass


## التضاريس: {tall: [نوعان طويلان], decor: [نوعان للزينة]} — انظر Terrain.spec
func terrain() -> Dictionary:
	return {}


## مخاطر خاصة بالعالم (الرياح في الجبال الثلجية، الخفافيش في الصحراء).
## تُنشئ عقدة تحت اللاعب وتعيدها؛ اللعبة تحذفها عند نهاية المرحلة.
func make_hazard(_L: LevelDef) -> Node3D:
	return null


static func hsl(h: float, s: float, l: float) -> Color:
	var c := (1.0 - absf(2.0 * l - 1.0)) * s
	var hp := fposmod(h, 1.0) * 6.0
	var x := c * (1.0 - absf(fmod(hp, 2.0) - 1.0))
	var rgb := Vector3.ZERO
	if hp < 1.0: rgb = Vector3(c, x, 0)
	elif hp < 2.0: rgb = Vector3(x, c, 0)
	elif hp < 3.0: rgb = Vector3(0, c, x)
	elif hp < 4.0: rgb = Vector3(0, x, c)
	elif hp < 5.0: rgb = Vector3(x, 0, c)
	else: rgb = Vector3(c, 0, x)
	var m := l - c / 2.0
	return Color(rgb.x + m, rgb.y + m, rgb.z + m)


static func _rand_hsl(a: Vector3, b: Vector3) -> Color:
	return hsl(randf_range(a.x, b.x), randf_range(a.y, b.y), randf_range(a.z, b.z))


func random_foliage() -> Color:
	return _rand_hsl(foliage_hsl_min, foliage_hsl_max)


func random_rock() -> Color:
	return _rand_hsl(rock_hsl_min, rock_hsl_max)
