extends Node
## الحفظ: كل تقدّم اللاعب محفوظ في ملف واحد داخل الجهاز (user://save.json).
## النجوم وأفضل النتائج وشحنات الإنقاذ ولون الجناحين والإعدادات.
## نكتب أولاً في ملف مؤقت ثم نستبدل القديم، حتى لا يضيع الحفظ لو أُغلق التطبيق فجأة.

signal changed

const PATH := "user://save.json"
const LEVELS := 10
const VERSION := 2

var data: Dictionary = {}
var path := PATH  ## tests point this to a scratch file


func _ready() -> void:
	load_game()


func _defaults() -> Dictionary:
	return {
		"version": VERSION,
		"stars": {},
		"best": {},
		"charges": 3,
		"skin": 0,
		"view": "tp",
		"last_world": 0,
		"settings": {"quality": 1, "sound": true, "music": true, "vibration": true,
			"language": _default_language(), "fps": 60, "adaptive": true, "steer": 1,
			"voices": true, "music_style": 0},
		"daily": {"last_claim": "", "streak": 0},
		"store": {"tokens": [], "pending": []},
		"stats": {"plays": 0, "wins": 0, "revives": 0, "charges_bought": 0},
	}


func _default_language() -> String:
	return "ar" if OS.get_locale_language() == "ar" else "en"


func load_game() -> void:
	data = load_from_text(FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "")


## يقرأ نص الحفظ ويرقّيه للإصدار الحالي (منفصلة لتسهيل الاختبار).
func load_from_text(text: String) -> Dictionary:
	var d := _defaults()
	if text.is_empty():
		return d
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_warning("Save file is damaged, starting fresh")
		return d
	var old_version := int((parsed as Dictionary).get("version", 1))
	for k: String in parsed:
		if not d.has(k) or k == "version":
			continue
		if d[k] is Dictionary and parsed[k] is Dictionary:
			(d[k] as Dictionary).merge(parsed[k], true)
		elif typeof(d[k]) == typeof(parsed[k]) or (d[k] is int and parsed[k] is float):
			d[k] = parsed[k]
	if old_version < 2:
		# الإصدار 1 (الخطوة الأولى) كان عربياً فقط: نُبقي العربية لمن لعب سابقاً.
		d.settings.language = "ar"
	d.version = VERSION
	return d


func save_game() -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write the save file")
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(path)
		DirAccess.rename_absolute(tmp, path)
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


func add_stat(key: String, n := 1) -> void:
	data.stats[key] = int(data.stats.get(key, 0)) + n


func set_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	save_game()
