extends Node
## الأصوات والموسيقى والهتافات.
## - المؤثرات (نغمات وأصوات كوميدية) تُصنع بالكود.
## - الخلفية: آهات بلا آلات (ملف assets/music/nasheed.ogg يصنعه tools/make_nasheed.py)
##   أو اللحن القديم المصنوع بالكود.
## - الهتافات البشرية ("يلا يلا!"، "Go go!") ملفات في assets/voice/<اللغة>/.

enum Wave { SINE, SQUARE, SAW, TRIANGLE }

const RATE := 22050
const MUSIC_RATE := 16000

var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var sound_on := true
var music_on := true
var voices_on := true
var music_style := 0          ## 0 = آهات (نشيد بلا آلات)، 1 = لحن
var _music_task := -1
var _melody: AudioStreamWAV
var _voice: AudioStreamPlayer
var _voice_cache := {}
var _last_voice := -100.0

const MUSIC_STYLES := ["MUSIC_VOCAL", "MUSIC_MELODY"]
const NASHEED := "res://assets/music/nasheed.ogg"
## أسماء الهتافات المتوفرة (لكل لغة نفس الأسماء).
const VOICES := ["go", "comeon", "great", "excellent", "nice", "wow", "oh", "laugh"]
const VOICE_GAP := 2.2        ## أقل فاصل بين هتافين بالثواني حتى لا تزعج


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("SFX")
	_ensure_bus("Music")
	_ensure_bus("Voice")
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = -10.0
	add_child(_music)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Voice"
	_voice.volume_db = 0.0
	add_child(_voice)


func _exit_tree() -> void:
	if _music_task != -1:
		WorkerThreadPool.wait_for_task_completion(_music_task)


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")


func set_enabled(sound: bool, music: bool, voices := true, style := 0) -> void:
	sound_on = sound
	music_on = music
	voices_on = voices
	AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), not sound)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not music)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Voice"), not voices)
	style = clampi(style, 0, MUSIC_STYLES.size() - 1)
	if style != music_style or _music.stream == null:
		music_style = style
		_load_music()
	elif music and _music.stream and not _music.playing:
		_music.play()


func _load_music() -> void:
	if music_style == 0:
		var s: AudioStream = load(NASHEED)
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		_music.volume_db = -8.0
		_start_music(s)
	elif _melody:
		_music.volume_db = -10.0
		_start_music(_melody)
	elif _music_task == -1:
		# اللحن يُصنع في خيط جانبي حتى لا يتأخر شيء.
		_music_task = WorkerThreadPool.add_task(_build_music)


func _start_music(s: AudioStream) -> void:
	_music.stop()
	_music.stream = s
	if music_on and s:
		_music.play()


## هتاف بشري قصير. chance احتمال التشغيل (لتنويع التكرار).
## force يتجاوز الفاصل الزمني (للأحداث المهمة مثل الفوز).
func voice(name: String, chance := 1.0, force := false) -> void:
	if not voices_on or randf() > chance:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if not force and now - _last_voice < VOICE_GAP:
		return
	var s := voice_stream(name)
	if s == null:
		return
	_last_voice = now
	_voice.stream = s
	_voice.pitch_scale = randf_range(0.97, 1.04)
	_voice.play()


func voice_stream(name: String) -> AudioStream:
	var lang := "ar" if str(SaveData.setting("language")) == "ar" else "en"
	var key := lang + "/" + name
	if not _voice_cache.has(key):
		var path := "res://assets/voice/%s.ogg" % key
		_voice_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return _voice_cache[key]


## كل أصوات اللعبة بأسمائها. arg رقم اختياري (مثلاً طول السلسلة لرفع النغمة).
func play(sound: String, arg := 0) -> void:
	if not sound_on:
		return
	match sound:
		"orb": tone(520.0 + mini(arg, 12) * 35.0, 0.12)
		"gold": tone(880.0, 0.14)
		"crystal":
			tone(660.0, 0.2)
			tone(990.0, 0.25, Wave.SINE, 0.25, 0.1)
		"rescue":
			tone(440.0, 0.15)
			tone(700.0, 0.25, Wave.SINE, 0.25, 0.09)
			tone(990.0, 0.3, Wave.SINE, 0.25, 0.18)
		"tree":
			sweep(220.0, 90.0, 0.12, Wave.SQUARE, 0.14)          # "بونك"
			sweep(180.0, 520.0, 0.38, Wave.SINE, 0.22, 0.08, 14.0, 0.1)   # "بوينغ"
		"bite":
			tone(80.0, 0.35, Wave.SAW, 0.22)
			sweep(900.0, 1400.0, 0.12, Wave.TRIANGLE, 0.12, 0.0, 0.0, 0.05)  # صرخة صغيرة
		"grab": tone(90.0, 0.35, Wave.SQUARE, 0.16)
		"growl": tone(70.0 + randf() * 30.0, 0.5, Wave.SAW, 0.14)
		"storm": tone(100.0, 0.35, Wave.SAW, 0.2)
		"thunder": tone(48.0, 0.9, Wave.SAW, 0.12)
		"fall": sweep(1400.0, 160.0, 1.3, Wave.SINE, 0.24, 0.02, 6.0)   # صفّارة منزلقة كرتونية
		"win":
			tone(660.0, 0.4)
			tone(880.0, 0.4, Wave.SINE, 0.2, 0.14)
			tone(1320.0, 0.5, Wave.SINE, 0.18, 0.28)
		"lose":   # "واه واه واااه" الكوميدية
			sweep(311.0, 294.0, 0.36, Wave.SAW, 0.16, 0.006, 5.0)
			sweep(294.0, 277.0, 0.36, Wave.SAW, 0.16, 0.006, 5.0, 0.42)
			sweep(277.0, 233.0, 1.0, Wave.SAW, 0.16, 0.02, 6.0, 0.84)
		"click": tone(1100.0, 0.05, Wave.SINE, 0.12)
		"wind":
			tone(180.0, 1.2, Wave.TRIANGLE, 0.08)
			tone(240.0, 1.0, Wave.TRIANGLE, 0.06, 0.3)
		"bat":
			tone(1800.0, 0.06, Wave.SQUARE, 0.06)
			tone(2100.0, 0.06, Wave.SQUARE, 0.06, 0.08)
		"pop": sweep(500.0, 1500.0, 0.09, Wave.SINE, 0.22)
		"squeak":   # اصطدام بخفاش
			sweep(1300.0, 2200.0, 0.1, Wave.TRIANGLE, 0.14)
			sweep(2200.0, 1100.0, 0.14, Wave.TRIANGLE, 0.12, 0.0, 0.0, 0.1)
		"buy":
			tone(784.0, 0.15)
			tone(1046.0, 0.2, Wave.SINE, 0.22, 0.1)
			tone(1568.0, 0.35, Wave.SINE, 0.2, 0.2)


func tone(freq: float, dur: float, wave := Wave.SINE, vol := 0.25, delay := 0.0) -> void:
	if delay > 0.0:
		get_tree().create_timer(delay, true, false, true).timeout.connect(tone.bind(freq, dur, wave, vol, 0.0))
		return
	var key := "%d_%d_%d_%d" % [roundi(freq), roundi(dur * 100.0), wave, roundi(vol * 100.0)]
	var s: AudioStreamWAV = _cache.get(key)
	if s == null:
		s = _make_tone(freq, dur, wave, vol)
		_cache[key] = s
	_play_stream(s)


## نغمة ينزلق ترددها من f0 إلى f1 (للأصوات الكوميدية)، مع اهتزاز اختياري.
func sweep(f0: float, f1: float, dur: float, wave := Wave.SINE, vol := 0.25,
		vib := 0.0, vib_rate := 0.0, delay := 0.0) -> void:
	if delay > 0.0:
		get_tree().create_timer(delay, true, false, true).timeout.connect(
			sweep.bind(f0, f1, dur, wave, vol, vib, vib_rate, 0.0))
		return
	var key := "sw%d_%d_%d_%d_%d_%d_%d" % [roundi(f0), roundi(f1), roundi(dur * 100.0), wave,
		roundi(vol * 100.0), roundi(vib * 1000.0), roundi(vib_rate)]
	var s: AudioStreamWAV = _cache.get(key)
	if s == null:
		s = _make_sweep(f0, f1, dur, wave, vol, vib, vib_rate)
		_cache[key] = s
	_play_stream(s)


func _play_stream(s: AudioStream) -> void:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = s
	p.play()


func _make_sweep(f0: float, f1: float, dur: float, wave: int, vol: float, vib: float, vib_rate: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / dur
		# انزلاق أُسّي يُسمع طبيعياً، وغلاف ناعم بلا طقطقة.
		var f := f0 * pow(f1 / f0, k) * (1.0 + vib * sin(TAU * vib_rate * t))
		var g := vol * minf(1.0, t / 0.008) * minf(1.0, (dur - t) / 0.05)
		ph = fmod(ph + f / RATE, 1.0)
		var s := 0.0
		match wave:
			Wave.SINE: s = sin(TAU * ph)
			Wave.SQUARE: s = 0.6 if ph < 0.5 else -0.6
			Wave.SAW: s = (ph * 2.0 - 1.0) * 0.7
			Wave.TRIANGLE: s = 1.0 - 4.0 * absf(ph - 0.5)
		if wave == Wave.SAW:
			lp += (s - lp) * 0.25   # أنعم، أقرب إلى صوت البوق
			s = lp
		bytes.encode_s16(i * 2, int(clampf(s * g, -1.0, 1.0) * 32767.0))
	return _wav(bytes)


func _wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w


func _make_tone(freq: float, dur: float, wave: int, vol: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		# صعود سريع جداً ثم خفوت أُسّي (مثل النموذج).
		var g := vol * pow(0.001 / vol, t / dur) * minf(1.0, t / 0.004)
		ph = fmod(ph + freq / RATE, 1.0)
		var s := 0.0
		match wave:
			Wave.SINE: s = sin(TAU * ph)
			Wave.SQUARE: s = 0.6 if ph < 0.5 else -0.6
			Wave.SAW: s = (ph * 2.0 - 1.0) * 0.7
			Wave.TRIANGLE: s = 1.0 - 4.0 * absf(ph - 0.5)
		bytes.encode_s16(i * 2, int(clampf(s * g, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w


# ---------- اللحن الهادئ القديم (خيار "لحن" في الإعدادات) ----------

func _build_music() -> void:
	var bpm := 92.0
	var beat := 60.0 / bpm
	var bars := 8
	var n := int(bars * 4 * beat * MUSIC_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	# تتابع الأوتار: ري، سي صغير، صول، لا (مرتين).
	var chords := [[62, 66, 69], [59, 62, 66], [55, 59, 62], [57, 61, 64]]
	var arp := [0, 1, 2, 1, 2, 0, 1, 2]
	for bar in bars:
		var ch: Array = chords[bar % 4]
		var bar_start := bar * 4 * beat
		_note(buf, n, _midi(ch[0] - 24), bar_start, 2.2, 0.16, 0.0)
		for k in 8:
			var m: int = ch[arp[k]] + (12 if k == 4 and bar % 2 == 1 else 0)
			_note(buf, n, _midi(m), bar_start + k * beat * 0.5, 0.9, 0.07, 0.35)
	var peak := 0.001
	for v in buf:
		peak = maxf(peak, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(buf[i] / peak * 0.6 * 32767.0))
	call_deferred("_set_music", bytes, n)


func _midi(m: int) -> float:
	return 440.0 * pow(2.0, (m - 69) / 12.0)


func _note(buf: PackedFloat32Array, n: int, freq: float, start: float, length: float, vol: float, harm: float) -> void:
	var s0 := int(start * MUSIC_RATE)
	var len_s := int(length * MUSIC_RATE)
	var step := TAU * freq / MUSIC_RATE
	for i in len_s:
		var t := float(i) / MUSIC_RATE
		var env := exp(-t * 3.2 / length) * minf(1.0, t / 0.01)
		var x := i * step
		var idx := (s0 + i) % n
		buf[idx] += (sin(x) + harm * sin(x * 2.0)) * env * vol


func _set_music(bytes: PackedByteArray, n: int) -> void:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MUSIC_RATE
	w.stereo = false
	w.data = bytes
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	_melody = w
	_music_task = -1
	if music_style == 1:
		_music.volume_db = -10.0
		_start_music(w)
