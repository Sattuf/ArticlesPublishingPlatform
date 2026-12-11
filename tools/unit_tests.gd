extends Node
## Unit tests for the save, the store and the daily reward (no real money, no real save file).
## اختبارات الوحدات. التشغيل:
## godot --headless res://scenes/main.tscn -- --unit

var fails := 0
var passes := 0


func check(cond: bool, name: String) -> void:
	if cond:
		passes += 1
	else:
		fails += 1
		print("[unit] FAIL ", name)


func _ready() -> void:
	SaveData.path = "user://unit_test_save.json"
	await _save_tests()
	await _daily_tests()
	await _store_tests()
	await extra_tests()
	DirAccess.remove_absolute(SaveData.path)
	print("[unit] passes=%d fails=%d" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)


## Later features add their own checks here.
func extra_tests() -> void:
	var levels := load("res://tools/unit_tests_extra.gd") if ResourceLoader.exists("res://tools/unit_tests_extra.gd") else null
	if levels:
		await levels.new().run(self)


func _fresh() -> void:
	SaveData.data = SaveData.load_from_text("")


func _save_tests() -> void:
	# v1 save from step 1 → v2
	var v1 := '{"stars":{"forest":[3,2,0,0,0,0,0,0,0,0]},"charges":7,"skin":2,"settings":{"quality":2,"sound":false}}'
	var d := SaveData.load_from_text(v1)
	check(int(d.version) == 2, "migration sets version 2")
	check(int(d.charges) == 7, "migration keeps charges")
	check(int(d.skin) == 2, "migration keeps skin")
	check(d.settings.sound == false and int(d.settings.quality) == 2, "migration keeps settings")
	check(d.settings.language == "ar", "v1 player keeps Arabic")
	check(d.settings.has("fps") and d.has("daily") and d.store.tokens.is_empty(), "migration adds new fields")
	check(int(d.stars.forest[0]) == 3, "migration keeps stars")
	var bad := SaveData.load_from_text("{not json")
	check(int(bad.charges) == 3, "damaged save starts fresh")
	# round trip through disk
	_fresh()
	SaveData.charges = 11
	SaveData.data.store.tokens.append("abc")
	SaveData.save_game()
	SaveData.data = {}
	SaveData.load_game()
	check(SaveData.charges == 11 and "abc" in SaveData.data.store.tokens, "save round trip")
	SaveData.charges = -5
	check(SaveData.charges == 0, "charges never negative")


func _daily_tests() -> void:
	_fresh()
	SaveData.charges = 0
	Daily.today_override = "2026-03-01"
	check(Daily.can_claim(), "daily: first day claimable")
	check(Daily.claim() == 1 and SaveData.charges == 1, "daily: day 1 gives 1")
	check(not Daily.can_claim() and Daily.claim() == 0, "daily: no double claim same day")
	var total := 1
	for i in range(2, 8):
		Daily.today_override = "2026-03-%02d" % i
		total += Daily.claim()
	check(int(SaveData.data.daily.streak) == 7 and total == 13, "daily: full week = 13 charges (got %d)" % total)
	Daily.today_override = "2026-03-08"
	check(Daily.next_day() == 1 and Daily.claim() == 1, "daily: week 2 starts over at day 1")
	Daily.today_override = "2026-03-09"
	check(Daily.next_day() == 2, "daily: streak continues")
	Daily.today_override = "2026-03-12"
	check(Daily.next_day() == 1, "daily: missed day resets streak")
	Daily.today_override = "2026-02-28"
	check(Daily.next_day() == 1, "daily: clock moved back is safe")
	Daily.today_override = "2026-03-31"
	SaveData.data.daily.last_claim = "2026-03-30"
	SaveData.data.daily.streak = 3
	Daily.today_override = "2026-03-31"
	check(Daily.next_day() == 4, "daily: month boundary")
	Daily.today_override = ""


func _wait(sec := 0.05) -> void:
	await get_tree().create_timer(sec).timeout


func _store_tests() -> void:
	_fresh()
	SaveData.charges = 0
	var b := TestBackend.new()
	b.delay = 0.0
	Store.use_backend(b)
	await _wait()
	check(Store.state == Store.State.READY, "store: connects")
	check(Store.product("charges_40").price == "$3.99", "store: prices loaded")
	check(Store.product("charges_15").badge == "STORE_POPULAR", "store: badges")
	var got := []
	Store.purchase_done.connect(func(id, n): got.append([id, n]))
	var cancelled := []
	Store.purchase_cancelled.connect(func(id): cancelled.append(id))
	var pend := []
	Store.purchase_pending.connect(func(id): pend.append(id))
	var errs := []
	Store.purchase_failed.connect(func(id, k): errs.append(k))

	Store.buy("charges_5")
	await _wait()
	check(SaveData.charges == 5 and got.size() == 1, "store: success credits 5")
	check(b.unconsumed.is_empty() and b.consume_calls.size() == 1, "store: purchase consumed")
	check(Store.busy_id == "", "store: not busy after success")
	check(int(SaveData.data.stats.charges_bought) == 5, "store: stat counted")

	# same token delivered twice (Google can resend) → credited once
	var tok: String = b.consume_calls[0]
	Store._on_purchases([{"token": tok, "ids": ["charges_5"], "state": "purchased"}], true)
	check(SaveData.charges == 5, "store: duplicate token ignored")

	b.next_result = TestBackend.Result.CANCEL
	Store.buy("charges_15")
	await _wait()
	check(SaveData.charges == 5 and cancelled == ["charges_15"] and Store.busy_id == "", "store: cancel gives nothing")

	b.next_result = TestBackend.Result.ERROR
	Store.buy("charges_15")
	await _wait()
	check(SaveData.charges == 5 and errs == ["STORE_ERR_GENERIC"] and Store.busy_id == "", "store: error gives nothing")

	b.next_result = TestBackend.Result.PENDING
	var consumed_before := b.consume_calls.size()
	Store.buy("charges_40")
	await _wait()
	check(SaveData.charges == 5 and pend == ["charges_40"] and Store.is_pending("charges_40"), "store: pending waits")
	check(b.consume_calls.size() == consumed_before, "store: pending not consumed")
	b.complete_pending()
	await _wait()
	check(SaveData.charges == 45 and not Store.is_pending("charges_40"), "store: pending completes once (%d)" % SaveData.charges)
	b.complete_pending()
	Store.restore()
	await _wait()
	check(SaveData.charges == 45, "store: no extra credit after completion")

	# app killed after paying but before credit → restore on next start credits it
	b.unconsumed.append({"token": "lost-1", "ids": ["charges_15"], "state": "purchased"})
	Store.restore()
	await _wait()
	check(SaveData.charges == 60 and b.unconsumed.is_empty(), "store: restore delivers unfinished purchase")

	# unknown product ids are ignored
	Store._on_purchases([{"token": "x", "ids": ["hack_999"], "state": "purchased"}], true)
	check(SaveData.charges == 60, "store: unknown product ignored")

	# token list stays small
	for i in 60:
		Store._credit("t%d" % i, "charges_5", 0)
	check(SaveData.data.store.tokens.size() == Store.MAX_TOKENS, "store: token list capped")

	b.next_result = TestBackend.Result.SUCCESS
	b.delay = 0.5
	Store.buy("charges_5")
	Store.buy("charges_15")
	check(Store.busy_id == "charges_5", "store: one purchase at a time")
	await _wait(0.7)
	check(Store.busy_id == "", "store: free again")
	check(not PlayBackend.available(), "store: play backend off on desktop")
	Store._set_state(Store.State.UNAVAILABLE)
	b.delay = 0.0
	Store._notification(NOTIFICATION_APPLICATION_RESUMED)
	await _wait()
	check(Store.state == Store.State.READY, "store: reconnects after coming back")
