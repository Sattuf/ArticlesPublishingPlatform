extends RefCounted
## اختبارات إضافية: أرقام المراحل ومراحل البوابة، واكتمال الترجمة.


func run(u: Node) -> void:
	# المراحل والبوابات
	for w in Worlds.all():
		for i in SaveData.LEVELS:
			var L := w.level(i)
			u.check(L.name != "" and not L.name.begins_with("L_"), "%s level %d has a translated name" % [w.id, i + 1])
		var normal := w.level(3)
		var gate := w.level(4)
		u.check(gate.is_gate and not normal.is_gate, "%s level 5 is a gate" % w.id)
		u.check(gate.drain > normal.drain + 1.0 and gate.dist > normal.dist * 1.3, "%s gate is harder" % w.id)
		u.check(gate.gold_chance < normal.gold_chance and gate.crystal_chance < normal.crystal_chance, "%s gate has fewer bonuses" % w.id)
		u.check(w.level(9).is_gate, "%s level 10 is a gate" % w.id)
	u.check(Worlds.get_world(1).level(0).wind > 0.0, "snow levels have wind")
	u.check(Worlds.get_world(2).level(0).bats >= 3, "desert levels have bats")
	u.check(Worlds.get_world(1).level(3).drain > Worlds.get_world(0).level(3).drain, "later worlds are harder")
	u.check(Worlds.max_stars() == 90, "90 stars in total")

	# التحكم
	u.check(GameWorld.shape_input(0.05) == 0.0, "steering: dead zone ignores finger jitter")
	u.check(GameWorld.shape_input(0.3) < 0.2 and GameWorld.shape_input(0.3) > 0.0, "steering: small moves are gentle")
	u.check(is_equal_approx(GameWorld.shape_input(1.0), 1.0) and is_equal_approx(GameWorld.shape_input(-1.0), -1.0), "steering: full drag = full turn")
	u.check(Worlds.get_world(0).level(0).drain < 4.0, "beginner help: level 1 drains slower")

	# الترجمة: كل سطر له إنجليزي وعربي، وكل مفتاح في الكود موجود
	var keys := {}
	var f := FileAccess.open("res://assets/i18n/strings.csv", FileAccess.READ)
	f.get_csv_line()
	var incomplete := []
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 3 or row[0] == "":
			continue
		keys[row[0]] = true
		if row[1].strip_edges() == "" or row[2].strip_edges() == "":
			incomplete.append(row[0])
	u.check(incomplete.is_empty(), "every string has English and Arabic %s" % str(incomplete))
	var missing := []
	var re := RegEx.create_from_string("\\b(?:tr|T)\\(\"([A-Z0-9_]+)\"\\)")
	for path in _scripts("res://src"):
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			if not keys.has(m.get_string(1)):
				missing.append(m.get_string(1))
	u.check(missing.is_empty(), "every key used in code exists %s" % str(missing))
	var skin_missing := []
	for sk in Skins.list():
		if not keys.has(sk.name):
			skin_missing.append(sk.name)
	u.check(skin_missing.is_empty(), "skin names translated")
	TranslationServer.set_locale("ar")
	u.check(TranslationServer.translate("PLAY") == "العب", "Arabic translation loads")

	# الأصوات: كل الهتافات موجودة باللغتين، والآهات تُحمَّل وتتكرر.
	var no_voice := []
	for lang in ["en", "ar"]:
		for v in Sfx.VOICES:
			if not ResourceLoader.exists("res://assets/voice/%s/%s.ogg" % [lang, v]):
				no_voice.append(lang + "/" + v)
	u.check(no_voice.is_empty(), "every cheer exists in both languages %s" % str(no_voice))
	var nasheed: AudioStream = load(Sfx.NASHEED)
	u.check(nasheed is AudioStreamOggVorbis and nasheed.get_length() > 30.0, "vocal background loads")
	u.check(SaveData._defaults().settings.voices == true and SaveData._defaults().settings.music_style == 0, "cheers on and vocals by default")
	TranslationServer.set_locale(Game.language())


func _scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out
