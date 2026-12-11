class_name StoreBackend
extends Node
## Common interface for the store backends (Google Play / test).
## الواجهة المشتركة: المتجر يتعامل معها فقط، فلا يهمّه إن كان الدفع حقيقياً أو تجريبياً.

signal connected
signal connect_failed
signal prices(list: Array)                    ## [{id, price}]
signal purchases(list: Array, restore: bool)  ## [{token, ids, state}] state: "purchased"|"pending"
signal cancelled(id: String)
signal failed(id: String, message_key: String)
signal consumed(token: String, ok: bool)


func start() -> void:
	pass


## إعادة المحاولة بعد انقطاع الاتصال.
func retry() -> void:
	pass


func query_prices(_ids: PackedStringArray) -> void:
	pass


func restore() -> void:
	pass


func buy(_id: String) -> void:
	pass


func consume(_token: String) -> void:
	pass


func is_test() -> bool:
	return false
