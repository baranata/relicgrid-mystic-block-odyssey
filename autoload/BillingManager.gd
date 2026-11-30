extends Node
## Google Play Billing (Uygulama İçi Satın Alma) Adaptörü.
## Android üzerinde GodotGooglePlayBilling eklentisi varsa gerçek faturalandırmayı kullanır;
## geliştirme / debug sürümlerinde test amaçlı yerel akışı güvenle çalıştırır.

signal purchase_completed(sku: String, success: bool)

const SKU_NO_ADS: String = "relicgrid_no_ads"
const SKU_PREMIUM_PASS: String = "relicgrid_premium_pass"
const SKU_COINS_500: String = "relicgrid_coins_500"
const SKU_COINS_1500: String = "relicgrid_coins_1500"
const SKU_COINS_5000: String = "relicgrid_coins_5000"

const CONSUMABLE_SKUS: Array[String] = [
	SKU_COINS_500,
	SKU_COINS_1500,
	SKU_COINS_5000
]

var _billing: Object = null
var _connected: bool = false
var _pending_callbacks: Dictionary = {} # sku -> Callable


func _ready() -> void:
	if Engine.has_singleton("GodotGooglePlayBilling"):
		_billing = Engine.get_singleton("GodotGooglePlayBilling")
		if _billing != null:
			_billing.connect("connected", _on_billing_connected)
			_billing.connect("disconnected", _on_billing_disconnected)
			_billing.connect("purchases_updated", _on_purchases_updated)
			_billing.connect("purchase_error", _on_purchase_error)
			_billing.startConnection()


func is_live_billing_available() -> bool:
	return _billing != null and _connected


func purchase_product(sku: String, on_done: Callable) -> void:
	if is_live_billing_available():
		_pending_callbacks[sku] = on_done
		_billing.purchase(sku)
		return

	# Geliştirme / Test ortamı (Play Billing eklentisi yoksa)
	purchase_completed.emit(sku, true)
	if on_done.is_valid():
		on_done.call(true)


func restore_purchases() -> void:
	if is_live_billing_available():
		_billing.queryPurchases("inapp")


func _on_billing_connected() -> void:
	_connected = true
	_billing.querySkuDetails(
		[SKU_NO_ADS, SKU_PREMIUM_PASS, SKU_COINS_500, SKU_COINS_1500, SKU_COINS_5000],
		"inapp"
	)
	restore_purchases()


func _on_billing_disconnected() -> void:
	_connected = false


func _on_purchases_updated(purchases: Array) -> void:
	for p in purchases:
		var sku: String = str(p.get("sku", ""))
		var token: String = str(p.get("purchase_token", ""))
		var state: int = int(p.get("purchase_state", 0))
		if state == 1: # PURCHASED
			if CONSUMABLE_SKUS.has(sku):
				_billing.consumePurchase(token)
			elif not bool(p.get("is_acknowledged", false)):
				_billing.acknowledgePurchase(token)
			_grant_entitlement(sku)
			_finish_callback(sku, true)


func _on_purchase_error(_code: int, _msg: String) -> void:
	for sku in _pending_callbacks.keys():
		_finish_callback(str(sku), false)


func _grant_entitlement(sku: String) -> void:
	match sku:
		SKU_NO_ADS:
			GameState.purchase_no_ads()
		SKU_PREMIUM_PASS:
			BattlePass.purchase_premium()


func _finish_callback(sku: String, ok: bool) -> void:
	purchase_completed.emit(sku, ok)
	if ok:
		AnalyticsManager.log_event("purchase_completed", {"sku": sku})
	if _pending_callbacks.has(sku):
		var cb: Callable = _pending_callbacks[sku]
		_pending_callbacks.erase(sku)
		if cb.is_valid():
			cb.call(ok)
