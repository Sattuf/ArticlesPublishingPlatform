class_name PlayBackend
extends StoreBackend
## Real Google Play payments through the official Godot Google Play Billing plugin (v3).
## يعمل فقط على جوال أندرويد بعد تثبيت الإضافة في addons/GodotGooglePlayBilling.
## نحمّل BillingClient من مساره (وليس باسمه) حتى لا تتعطل اللعبة إذا لم تكن الإضافة مثبّتة.

const CLIENT_PATH := "res://addons/GodotGooglePlayBilling/BillingClient.gd"
const OK := 0
const USER_CANCELED := 1
const ITEM_ALREADY_OWNED := 7
const PURCHASED := 1
const PENDING := 2

var client: Node
var _buying := ""


static func available() -> bool:
	return Engine.has_singleton("GodotGooglePlayBilling") and ResourceLoader.exists(CLIENT_PATH)


func start() -> void:
	client = load(CLIENT_PATH).new()
	add_child(client)
	client.connected.connect(func(): connected.emit())
	client.connect_error.connect(func(_code: int, _msg: String): connect_failed.emit())
	client.disconnected.connect(func(): connect_failed.emit())
	client.query_product_details_response.connect(_on_details)
	client.query_purchases_response.connect(func(r: Dictionary): _on_purchases(r, true))
	client.on_purchase_updated.connect(func(r: Dictionary): _on_purchases(r, false))
	client.consume_purchase_response.connect(func(r: Dictionary): consumed.emit(str(r.get("token", "")), int(r.get("response_code", -1)) == OK))
	client.start_connection()


func retry() -> void:
	if client:
		client.start_connection()


func query_prices(ids: PackedStringArray) -> void:
	client.query_product_details(ids, 0)  # 0 = BillingClient.ProductType.INAPP


func restore() -> void:
	client.query_purchases(0)


func buy(id: String) -> void:
	_buying = id
	var r: Dictionary = client.purchase(id)
	if not r.is_empty() and int(r.get("response_code", OK)) != OK:
		_fail(int(r.response_code))


func consume(token: String) -> void:
	client.consume_purchase(token)


func _on_details(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != OK:
		return
	var list := []
	for d: Dictionary in r.get("product_details", []):
		var offers: Variant = d.get("one_time_purchase_offer_details_list")
		var price := ""
		if offers is Array and not (offers as Array).is_empty():
			price = str((offers as Array)[0].get("formatted_price", ""))
		list.append({"id": str(d.get("product_id", "")), "price": price})
	prices.emit(list)


func _on_purchases(r: Dictionary, is_restore: bool) -> void:
	var code := int(r.get("response_code", -1))
	if code == OK:
		var list := []
		for p: Dictionary in r.get("purchases", []):
			var st := int(p.get("purchase_state", 0))
			if st != PURCHASED and st != PENDING:
				continue
			list.append({"token": str(p.get("purchase_token", "")), "ids": Array(p.get("product_ids", [])),
				"state": "purchased" if st == PURCHASED else "pending"})
		purchases.emit(list, is_restore)
	elif not is_restore:
		_fail(code)


func _fail(code: int) -> void:
	match code:
		USER_CANCELED:
			cancelled.emit(_buying)
		ITEM_ALREADY_OWNED:
			# اشتراه سابقاً ولم يُسلَّم: نسترجعه ثم نستهلكه.
			restore()
		2, 3, 12, -1, -3:
			failed.emit(_buying, "STORE_ERR_NETWORK")
		4:
			failed.emit(_buying, "STORE_ERR_UNAVAILABLE")
		_:
			failed.emit(_buying, "STORE_ERR_GENERIC")
