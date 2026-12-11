extends Node
## The store: sells rescue-charge packs and makes sure each payment is credited exactly once.
## المتجر: يبيع باقات الشحنات، ويتأكد أن كل دفعة تُضاف مرة واحدة فقط مهما تكررت رسائل Google.
##
## الخطوات: نتصل → نجلب الأسعار → نسترجع أي شراء لم يُسلَّم → عند الشراء:
## "تم الدفع" = نضيف الشحنات ونحفظ رقم العملية ثم "نستهلك" الشراء (حتى يمكن شراؤه مجدداً).
## "معلّق" = ننتظر (الدفع النقدي في المتاجر مثلاً) ونضيفه عندما يكتمل.

signal state_changed
signal products_updated
signal purchase_done(id: String, charges: int)
signal purchase_pending(id: String)
signal purchase_cancelled(id: String)
signal purchase_failed(id: String, message_key: String)

enum State { CONNECTING, READY, UNAVAILABLE }

## يجب أن تطابق المعرّفات ما تكتبه في Play Console تماماً.
const CATALOG := [
	{"id": "charges_5", "charges": 5, "badge": "", "fallback": "$0.99"},
	{"id": "charges_15", "charges": 15, "badge": "STORE_POPULAR", "fallback": "$1.99"},
	{"id": "charges_40", "charges": 40, "badge": "STORE_BEST", "fallback": "$3.99"},
]
const MAX_TOKENS := 50

var state := State.CONNECTING
var products: Array[Dictionary] = []
var backend: StoreBackend
var busy_id := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for c in CATALOG:
		var p: Dictionary = c.duplicate()
		p.price = c.fallback
		products.append(p)
	if PlayBackend.available():
		use_backend(PlayBackend.new())
	elif OS.is_debug_build():
		use_backend(TestBackend.new())
	else:
		## نسخة النشر بلا إضافة Google Play: المتجر مغلق، ولا نستعمل المتجر التجريبي أبداً
		## (وإلا حصل اللاعبون على الشحنات مجاناً).
		_set_state(State.UNAVAILABLE)


func use_backend(b: StoreBackend) -> void:
	if backend:
		backend.queue_free()
	backend = b
	add_child(b)
	b.connected.connect(_on_connected)
	b.connect_failed.connect(func(): _set_state(State.UNAVAILABLE))
	b.prices.connect(_on_prices)
	b.purchases.connect(_on_purchases)
	b.cancelled.connect(func(id: String):
		busy_id = ""
		purchase_cancelled.emit(id))
	b.failed.connect(func(id: String, key: String):
		busy_id = ""
		purchase_failed.emit(id, key))
	b.consumed.connect(func(_t: String, _ok: bool): pass)
	_set_state(State.CONNECTING)
	b.start()


func is_test() -> bool:
	return backend != null and backend.is_test()


func product(id: String) -> Dictionary:
	for p in products:
		if p.id == id:
			return p
	return {}


func buy(id: String) -> void:
	if state != State.READY or busy_id != "":
		return
	busy_id = id
	backend.buy(id)


func restore() -> void:
	if state == State.READY:
		backend.restore()


func is_pending(id: String) -> bool:
	return id in SaveData.data.store.pending


## عند عودة التطبيق من الخلفية: نتحقق من أي دفعة اكتملت أثناء غيابنا.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		if state == State.UNAVAILABLE and backend:
			_set_state(State.CONNECTING)
			backend.retry()
		else:
			restore()


func _set_state(s: State) -> void:
	state = s
	state_changed.emit()


func _on_connected() -> void:
	_set_state(State.READY)
	var ids := PackedStringArray()
	for c in CATALOG:
		ids.append(c.id)
	backend.query_prices(ids)
	backend.restore()


func _on_prices(list: Array) -> void:
	for item: Dictionary in list:
		var p := product(item.id)
		if not p.is_empty() and str(item.price) != "":
			p.price = item.price
	products_updated.emit()


func _on_purchases(list: Array, is_restore: bool) -> void:
	for pu: Dictionary in list:
		var token := str(pu.token)
		for id: String in pu.ids:
			var p := product(id)
			if p.is_empty():
				continue
			if pu.state == "pending":
				if not is_pending(id):
					SaveData.data.store.pending.append(id)
					SaveData.save_game()
				if not is_restore:
					busy_id = ""
					purchase_pending.emit(id)
				continue
			_credit(token, id, int(p.charges))
		if pu.state == "purchased":
			backend.consume(token)


## يضيف الشحنات مرة واحدة فقط لكل رقم عملية.
func _credit(token: String, id: String, charges: int) -> void:
	var tokens: Array = SaveData.data.store.tokens
	var pending: Array = SaveData.data.store.pending
	pending.erase(id)
	if token in tokens:
		return
	tokens.append(token)
	while tokens.size() > MAX_TOKENS:
		tokens.remove_at(0)
	SaveData.charges += charges
	SaveData.add_stat("charges_bought", charges)
	SaveData.save_game()
	if busy_id == id:
		busy_id = ""
	purchase_done.emit(id, charges)
