extends Node
## الحفظ: كل تقدّم اللاعب محفوظ في ملف واحد داخل الجهاز (user://save.json).
## النجوم وأفضل النتائج وشحنات الإنقاذ ولون الجناحين والإعدادات.
## نكتب أولاً في ملف مؤقت ثم نستبدل القديم، حتى لا يضيع الحفظ لو أُغلق التطبيق فجأة.

signal changed

const PATH := "user://save.json"
const LEVELS := 10

var data: Dictionary = {}


func _ready() -> void:
	load_game()


func _defaults() -> Dictionary:
	return {
		"version": 1,
		"stars": {},
		"best": {},
		"charges": 3,
		"skin": 0,
		"view": "tp",
		"last_world": 0,
		"settings": {"quality": 1, "sound": true, "music": true, "vibration": true},
	}


func load_game() -> void:
	data = _defaults()
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not parsed is Dictionary:
		push_warning("ملف الحفظ تالف، بدأنا من جديد")
		return
	for k: String in parsed:
		if not data.has(k):
			continue
		if data[k] is Dictionary and parsed[k] is Dictionary:
			(data[k] as Dictionary).merge(parsed[k], true)
		else:
			data[k] = parsed[k]


func save_game() -> void:
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("تعذّر الحفظ")
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if DirAccess.rename_absolute(tmp, PATH) != OK:
		DirAccess.remove_absolute(PATH)
		DirAccess.rename_absolute(tmp, PATH)
	changed.emit()


# ---------- النجوم وأفضل النتائج ----------

func _list(key: String, world_id: String) -> Array:
	var all: Dictionary = data[key]
	if not all.has(world_id):
		var a := []
		a.resize(LEVELS)
		a.fill(0)
		all[world_id] = a
	var arr: Array = all[world_id]
	while arr.size() < LEVELS:
		arr.append(0)
	return arr


func star(world_id: String, level: int) -> int:
	return int(_list("stars", world_id)[level])


func world_stars(world_id: String) -> int:
	var n := 0
	for s: Variant in _list("stars", world_id):
		n += int(s)
	return n


func total_stars() -> int:
	var n := 0
	for w: String in data.stars:
		n += world_stars(w)
	return n


## يرجع true إذا كانت هذه أفضل نتيجة.
func record(world_id: String, level: int, stars: int, score: int) -> bool:
	var st := _list("stars", world_id)
	if stars > int(st[level]):
		st[level] = stars
	var best := _list("best", world_id)
	if score > int(best[level]):
		best[level] = score
		return true
	return false


func best(world_id: String, level: int) -> int:
	return int(_list("best", world_id)[level])


# ---------- الشحنات والإعدادات ----------

var charges: int:
	get:
		return int(data.charges)
	set(v):
		data.charges = maxi(0, v)


func setting(key: String) -> Variant:
	return data.settings.get(key)


func set_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	save_game()
