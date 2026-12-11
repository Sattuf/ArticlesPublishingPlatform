class_name TestBackend
extends StoreBackend
## Test store used on desktop, in the editor and in automatic tests (no real money).
## متجر تجريبي: يحاكي كل نتائج الشراء. next_result يحدد ماذا يحدث في الشراء القادم.

enum Result { SUCCESS, CANCEL, PENDING, ERROR }

var next_result := Result.SUCCESS
var delay := 0.4
var unconsumed: Array = []   ## purchases "owned" but not consumed yet (to test restore)
var consume_calls: Array[String] = []
var _n := 0


func is_test() -> bool:
	return true


func start() -> void:
	_later(func(): connected.emit())


func retry() -> void:
	start()


func query_prices(ids: PackedStringArray) -> void:
	var fake := {"charges_5": "$0.99", "charges_15": "$1.99", "charges_40": "$3.99"}
	var list := []
	for id in ids:
		list.append({"id": id, "price": fake.get(id, "$?")})
	_later(func(): prices.emit(list))


func restore() -> void:
	var list := unconsumed.duplicate(true)
	_later(func(): purchases.emit(list, true))


func buy(id: String) -> void:
	_n += 1
	var token := "test-%d-%d" % [Time.get_ticks_msec(), _n]
	match next_result:
		Result.SUCCESS:
			var p := {"token": token, "ids": [id], "state": "purchased"}
			unconsumed.append(p)
			_later(func(): purchases.emit([p], false))
		Result.CANCEL:
			_later(func(): cancelled.emit(id))
		Result.PENDING:
			var p := {"token": token, "ids": [id], "state": "pending"}
			unconsumed.append(p)
			_later(func(): purchases.emit([p], false))
		Result.ERROR:
			_later(func(): failed.emit(id, "STORE_ERR_GENERIC"))


## Test helper: a pending payment finishes (Google sends a new update).
func complete_pending() -> void:
	for p: Dictionary in unconsumed:
		if p.state == "pending":
			p.state = "purchased"
			purchases.emit([p], false)


func consume(token: String) -> void:
	consume_calls.append(token)
	for i in range(unconsumed.size() - 1, -1, -1):
		if unconsumed[i].token == token:
			unconsumed.remove_at(i)
	_later(func(): consumed.emit(token, true))


func _later(f: Callable) -> void:
	if delay <= 0.0:
		f.call()
	else:
		get_tree().create_timer(delay, true).timeout.connect(f)
