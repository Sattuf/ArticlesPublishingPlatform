class_name WorldDef
extends RefCounted
## وصف عالم كامل: اسمه، ألوانه، أسماء مراحله العشر، وأي خطر خاص به.
## لإضافة عالم جديد في تحديث قادم: انسخ world_forest.gd، غيّر الألوان والأسماء،
## ثم أضفه إلى القائمة في worlds.gd. هذا كل شيء.

var id := ""
var title := ""
var subtitle := ""
var accent := Color("#3d7a46")
var level_names: PackedStringArray = PackedStringArray()
var sky_colors: Array[Color] = []

# الأرض
var ground_day := Color("#3d7a46")
var ground_day_b := Color("#56914f")
var ground_night := Color("#1f4a30")
var ground_night_b := Color("#2b5a3a")
var clearing := Color("#9db866")

# الأشجار والنباتات (ألوان الأوراق بنظام HSL مثل النموذج)
var trunk := Color("#5a3b26")
var foliage_hsl_min := Vector3(0.27, 0.42, 0.20)
var foliage_hsl_max := Vector3(0.37, 0.62, 0.33)
var pine_share := 0.65
var bush := Color("#3f7a3a")
var rock := Color("#8d8a7e")

# الوحوش
var monster_body := Color("#4b2a63")
var monster_belly := Color("#7a4e8f")


func level(i: int) -> LevelDef:
	var L := LevelDef.new()
	L.world_id = id
	L.index = i
	L.name = level_names[i]
	L.sky = sky_colors[i]
	L.night = maxf(0.0, (i - 5) / 4.0)
	L.dist = 800.0 + i * 170.0
	L.angle = 0.0 if i == 0 else fposmod(i * 2.39996, TAU) - PI
	L.drain = 4.0 + i * 0.55
	L.storms = 1 + i
	L.monster_speed = 7.0 + i * 0.45
	return L


## مخاطر خاصة بالعالم (الرياح في الجبال الثلجية، الخفافيش في الصحراء).
## الغابة لا تحتاجها، فتبقى هذه الدوال فارغة.
func setup_hazards(_runner: Node3D) -> void:
	pass


func update_hazards(_runner: Node3D, _dt: float) -> void:
	pass


func clear_hazards(_runner: Node3D) -> void:
	pass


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


func random_foliage() -> Color:
	return hsl(randf_range(foliage_hsl_min.x, foliage_hsl_max.x),
		randf_range(foliage_hsl_min.y, foliage_hsl_max.y),
		randf_range(foliage_hsl_min.z, foliage_hsl_max.z))
