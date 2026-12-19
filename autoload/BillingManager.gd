extends Node

## Google Play Billing autoload wired to GodotGooglePlayBilling v3.3.0 (Play Billing Library 9.1.0).
## Supports Non-Consumable "remove_ads" purchase, automatic acknowledgment, silent restore on startup,
## and safe mock mode in PC Editor / debug builds without the Android plugin.
##
## Sync & Offline Policy:
## - SaveManager.data["remove_ads"] is cached locally so paying players remain ad-free offline.
## - Local entitlement is NEVER aggressively revoked on transient query errors or disconnects.

enum RestoreResult { FOUND, EMPTY, ERROR }

signal store_ready_changed(ready: bool)
signal product_price_updated(product_id: String, formatted_price: String)
signal purchase_succeeded(product_id: String)
signal purchase_pending(product_id: String)
signal purchase_cancelled(product_id: String)
signal purchase_failed(product_id: String, reason: String)
signal restore_completed(status: int, reason: String)

const PRODUCT_REMOVE_ADS: String = "remove_ads"
const PRODUCT_TYPE_INAPP: String = "inapp"
const MOCK_REMOVE_ADS_PRICE: String = "$2.99"
const MAX_RECONNECT_DELAY_SEC: float = 60.0
const BASE_RECONNECT_DELAY_SEC: float = 4.0
const SYNC_COOLDOWN_SEC: float = 10.0

var _client: Object = null
var _is_android_runtime: bool = false
var _is_mock_mode: bool = false
var _store_ready: bool = false
var _purchase_in_flight: bool = false
var _restore_in_flight: bool = false
var _product_details_loaded: bool = false
var _reconnect_attempt: int = 0
var _reconnect_timer: Timer = null
var _price_cache: Dictionary = {}
var _emitted_success_tokens: Dictionary = {}
var _pending_ack_tokens: Dictionary = {}
var _ack_in_flight_tokens: Dictionary = {}
var _is_release_override: int = -1
var _last_sync_msec: int = -1


func _is_release_build() -> bool:
	if _is_release_override == 1:
		return true
	if _is_release_override == 0:
		return false
	return not OS.is_debug_build()


func _log_event(event_tag: String, detail: String = "") -> void:
	var msg: String = "[BillingManager] %s" % event_tag if detail.is_empty() else "[BillingManager] %s: %s" % [event_tag, detail]
	print(msg)
	if is_inside_tree() and has_node("/root/CrashlyticsManager"):
		CrashlyticsManager.log_breadcrumb("iap_%s" % event_tag)


func _ready() -> void:
	_setup_reconnect_timer()
	var on_android: bool = (OS.get_name() == "Android")
	var has_singleton: bool = Engine.has_singleton("GodotGooglePlayBilling")
	if on_android and has_singleton:
		_is_android_runtime = true
		_is_mock_mode = false
		_client = BillingClient.new()
		_connect_client_signals(_client)
		if _client is Node:
			add_child(_client as Node)
		_start_connection()
	elif on_android and _is_release_build():
		# Android release build without plugin singleton: NEVER grant free entitlement.
		_is_android_runtime = false
		_is_mock_mode = false
		_set_store_ready(false)
		_log_event("unavailable", "GodotGooglePlayBilling singleton missing on Android release")
	else:
		_is_android_runtime = false
		_is_mock_mode = true
		_price_cache[PRODUCT_REMOVE_ADS] = MOCK_REMOVE_ADS_PRICE
		_set_store_ready(true)
		_log_event("mock_mode", "Editor/debug mode active (%s)" % MOCK_REMOVE_ADS_PRICE)


func _exit_tree() -> void:
	_stop_reconnect_timer()
	_purchase_in_flight = false
	_restore_in_flight = false
	_ack_in_flight_tokens.clear()
	_set_store_ready(false)
	if _client != null:
		_disconnect_client_signals(_client)
		if _client.has_method("end_connection"):
			_client.call("end_connection")
		if _client is Node and is_instance_valid(_client):
			(_client as Node).queue_free()
		_client = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		if _store_ready and _client != null and not is_busy() and _ack_in_flight_tokens.is_empty() and (not SaveManager.is_ads_removed() or not _pending_ack_tokens.is_empty()):
			_query_existing_purchases()


func _setup_reconnect_timer() -> void:
	if _reconnect_timer != null:
		return
	_reconnect_timer = Timer.new()
	_reconnect_timer.one_shot = true
	_reconnect_timer.timeout.connect(_start_connection)
	add_child(_reconnect_timer)


func _stop_reconnect_timer() -> void:
	if _reconnect_timer != null and not _reconnect_timer.is_stopped():
		_reconnect_timer.stop()


func _schedule_reconnect() -> void:
	if _is_mock_mode or _client == null or _reconnect_timer == null:
		return
	var delay: float = minf(BASE_RECONNECT_DELAY_SEC * pow(2.0, float(_reconnect_attempt)), MAX_RECONNECT_DELAY_SEC)
	_reconnect_attempt = mini(_reconnect_attempt + 1, 10)
	_reconnect_timer.start(delay)
	_log_event("reconnect_scheduled", "attempt=%d delay=%.1fs" % [_reconnect_attempt, delay])


func _connect_client_signals(client: Object) -> void:
	if client == null:
		return
	if client.has_signal("connected") and not client.is_connected("connected", _on_billing_connected):
		client.connect("connected", _on_billing_connected)
	if client.has_signal("disconnected") and not client.is_connected("disconnected", _on_billing_disconnected):
		client.connect("disconnected", _on_billing_disconnected)
	if client.has_signal("connect_error") and not client.is_connected("connect_error", _on_billing_connect_error):
		client.connect("connect_error", _on_billing_connect_error)
	if client.has_signal("query_product_details_response") and not client.is_connected("query_product_details_response", _on_query_product_details_response):
		client.connect("query_product_details_response", _on_query_product_details_response)
	if client.has_signal("query_purchases_response") and not client.is_connected("query_purchases_response", _on_query_purchases_response):
		client.connect("query_purchases_response", _on_query_purchases_response)
	if client.has_signal("on_purchase_updated") and not client.is_connected("on_purchase_updated", _on_purchase_updated):
		client.connect("on_purchase_updated", _on_purchase_updated)
	if client.has_signal("acknowledge_purchase_response") and not client.is_connected("acknowledge_purchase_response", _on_acknowledge_purchase_response):
		client.connect("acknowledge_purchase_response", _on_acknowledge_purchase_response)


func _disconnect_client_signals(client: Object) -> void:
	if client == null:
		return
	if client.has_signal("connected") and client.is_connected("connected", _on_billing_connected):
		client.disconnect("connected", _on_billing_connected)
	if client.has_signal("disconnected") and client.is_connected("disconnected", _on_billing_disconnected):
		client.disconnect("disconnected", _on_billing_disconnected)
	if client.has_signal("connect_error") and client.is_connected("connect_error", _on_billing_connect_error):
		client.disconnect("connect_error", _on_billing_connect_error)
	if client.has_signal("query_product_details_response") and client.is_connected("query_product_details_response", _on_query_product_details_response):
		client.disconnect("query_product_details_response", _on_query_product_details_response)
	if client.has_signal("query_purchases_response") and client.is_connected("query_purchases_response", _on_query_purchases_response):
		client.disconnect("query_purchases_response", _on_query_purchases_response)
	if client.has_signal("on_purchase_updated") and client.is_connected("on_purchase_updated", _on_purchase_updated):
		client.disconnect("on_purchase_updated", _on_purchase_updated)
	if client.has_signal("acknowledge_purchase_response") and client.is_connected("acknowledge_purchase_response", _on_acknowledge_purchase_response):
		client.disconnect("acknowledge_purchase_response", _on_acknowledge_purchase_response)


func _set_store_ready(ready: bool) -> void:
	if _store_ready == ready:
		return
	_store_ready = ready
	store_ready_changed.emit(ready)


func _start_connection() -> void:
	if _client == null or not _client.has_method("start_connection"):
		return
	_log_event("connecting")
	_client.call("start_connection")


func _query_product_details() -> void:
	if _client == null or not _client.has_method("query_product_details"):
		return
	var products := PackedStringArray([PRODUCT_REMOVE_ADS])
	_client.call("query_product_details", products, BillingClient.ProductType.INAPP)


func _query_existing_purchases() -> void:
	if _client == null or not _client.has_method("query_purchases"):
		return
	_last_sync_msec = Time.get_ticks_msec()
	_client.call("query_purchases", BillingClient.ProductType.INAPP)


func is_android_billing_available() -> bool:
	return _is_android_runtime and _client != null


func is_store_ready() -> bool:
	return _store_ready


func is_busy() -> bool:
	return _purchase_in_flight or _restore_in_flight


func get_formatted_price(product_id: String = PRODUCT_REMOVE_ADS) -> String:
	if _price_cache.has(product_id):
		return str(_price_cache[product_id])
	if _is_mock_mode and product_id == PRODUCT_REMOVE_ADS:
		return MOCK_REMOVE_ADS_PRICE
	return ""


func purchase_remove_ads() -> void:
	if is_busy():
		return
	if SaveManager.is_ads_removed():
		return
	if _is_mock_mode:
		_log_event("mock_purchase_ok", PRODUCT_REMOVE_ADS)
		SaveManager.set_ads_removed(true)
		purchase_succeeded.emit(PRODUCT_REMOVE_ADS)
		return
	if not is_android_billing_available() or not _store_ready:
		_log_event("purchase_error", "store_unavailable")
		purchase_failed.emit(PRODUCT_REMOVE_ADS, "unavailable")
		return
	if not _product_details_loaded:
		_query_product_details()
	_purchase_in_flight = true
	var launch_res: Variant = _client.call("purchase", PRODUCT_REMOVE_ADS)
	if launch_res is Dictionary:
		var code: int = int((launch_res as Dictionary).get("response_code", BillingClient.BillingResponseCode.OK))
		if code != BillingClient.BillingResponseCode.OK:
			_purchase_in_flight = false
			if code == BillingClient.BillingResponseCode.USER_CANCELED:
				_log_event("purchase_cancelled", "launch_cancelled")
				purchase_cancelled.emit(PRODUCT_REMOVE_ADS)
			elif code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED:
				_log_event("purchase_already_owned", PRODUCT_REMOVE_ADS)
				SaveManager.set_ads_removed(true)
				_query_existing_purchases()
				purchase_succeeded.emit(PRODUCT_REMOVE_ADS)
			else:
				var reason: String = "code_%d" % code
				_log_event("purchase_error", reason)
				purchase_failed.emit(PRODUCT_REMOVE_ADS, reason)


func restore_purchases() -> void:
	if is_busy():
		return
	if _is_mock_mode:
		var owned: bool = SaveManager.is_ads_removed()
		_log_event("mock_restore", "found=%s" % str(owned))
		restore_completed.emit(RestoreResult.FOUND if owned else RestoreResult.EMPTY, "")
		return
	if not is_android_billing_available() or not _store_ready:
		_log_event("restore_unavailable")
		restore_completed.emit(RestoreResult.ERROR, "unavailable")
		return
	_restore_in_flight = true
	_query_existing_purchases()


func sync_purchases_if_needed() -> void:
	if not _store_ready or is_busy():
		return
	if not is_android_billing_available():
		return
	if SaveManager.is_ads_removed() and _pending_ack_tokens.is_empty():
		return
	var now_msec: int = Time.get_ticks_msec()
	if _last_sync_msec >= 0 and (now_msec - _last_sync_msec) < int(SYNC_COOLDOWN_SEC * 1000.0):
		return
	_query_existing_purchases()


func _on_billing_connected() -> void:
	_reconnect_attempt = 0
	_stop_reconnect_timer()
	_set_store_ready(true)
	_log_event("connected")
	_query_product_details()
	_query_existing_purchases()


func _on_billing_disconnected() -> void:
	var was_restore: bool = _restore_in_flight
	_purchase_in_flight = false
	_restore_in_flight = false
	_ack_in_flight_tokens.clear()
	_set_store_ready(false)
	_log_event("disconnected")
	if was_restore:
		restore_completed.emit(RestoreResult.ERROR, "unavailable")
	_schedule_reconnect()


func _on_billing_connect_error(response_code: int, debug_message: String) -> void:
	var was_restore: bool = _restore_in_flight
	_purchase_in_flight = false
	_restore_in_flight = false
	_ack_in_flight_tokens.clear()
	_set_store_ready(false)
	_log_event("connect_error", "code=%d msg=%s" % [response_code, debug_message])
	if was_restore:
		restore_completed.emit(RestoreResult.ERROR, "unavailable")
	_schedule_reconnect()


func _on_query_product_details_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	if code != BillingClient.BillingResponseCode.OK:
		_log_event("query_products_error", "code=%d" % code)
		return
	var details_list: Variant = response.get("product_details", [])
	if not (details_list is Array):
		return
	for raw_item: Variant in details_list:
		if not (raw_item is Dictionary):
			continue
		var item: Dictionary = raw_item
		var pid: String = str(item.get("product_id", ""))
		if pid.is_empty():
			continue
		var price: String = _extract_formatted_price(item)
		if not price.is_empty():
			_price_cache[pid] = price
			if pid == PRODUCT_REMOVE_ADS:
				_product_details_loaded = true
			product_price_updated.emit(pid, price)


func _extract_formatted_price(product_dict: Dictionary) -> String:
	# GodotGooglePlayBilling v3.3.0 (Billing Library 9.x) uses one_time_purchase_offer_details_list
	var offers_list: Variant = product_dict.get("one_time_purchase_offer_details_list", null)
	if offers_list is Array and not (offers_list as Array).is_empty():
		var first_offer: Variant = (offers_list as Array)[0]
		if first_offer is Dictionary:
			return str((first_offer as Dictionary).get("formatted_price", ""))
	# Fallback for legacy single-offer payload shape
	var single_offer: Variant = product_dict.get("one_time_purchase_offer_details", null)
	if single_offer is Dictionary:
		return str((single_offer as Dictionary).get("formatted_price", ""))
	return ""


func _purchase_has_product(purchase: Dictionary, target_product_id: String) -> bool:
	var product_ids: Variant = purchase.get("product_ids", [])
	if product_ids is PackedStringArray:
		return (product_ids as PackedStringArray).has(target_product_id)
	if product_ids is Array:
		for pid: Variant in product_ids:
			if str(pid) == target_product_id:
				return true
	return false


func _process_purchase_dict(purchase: Dictionary, emit_success_signal: bool) -> bool:
	if not _purchase_has_product(purchase, PRODUCT_REMOVE_ADS):
		return false
	var state: int = int(purchase.get("purchase_state", BillingClient.PurchaseState.UNSPECIFIED_STATE))
	var token: String = str(purchase.get("purchase_token", ""))
	var acknowledged: bool = bool(purchase.get("is_acknowledged", false))

	if state == BillingClient.PurchaseState.PURCHASED:
		SaveManager.set_ads_removed(true)
		if not acknowledged and not token.is_empty():
			_pending_ack_tokens[token] = true
			if not _ack_in_flight_tokens.has(token) and _client != null and _client.has_method("acknowledge_purchase"):
				_ack_in_flight_tokens[token] = true
				_client.call("acknowledge_purchase", token)
		elif acknowledged and not token.is_empty():
			_pending_ack_tokens.erase(token)
			_ack_in_flight_tokens.erase(token)
		if emit_success_signal:
			var dedupe_key: String = token if not token.is_empty() else PRODUCT_REMOVE_ADS
			if not _emitted_success_tokens.has(dedupe_key):
				_emitted_success_tokens[dedupe_key] = true
				_log_event("purchase_ok", PRODUCT_REMOVE_ADS)
				purchase_succeeded.emit(PRODUCT_REMOVE_ADS)
		return true
	elif state == BillingClient.PurchaseState.PENDING:
		_log_event("purchase_pending", PRODUCT_REMOVE_ADS)
		if emit_success_signal:
			purchase_pending.emit(PRODUCT_REMOVE_ADS)
	return false


func _on_query_purchases_response(response: Dictionary) -> void:
	var was_restore: bool = _restore_in_flight
	_restore_in_flight = false
	var code: int = int(response.get("response_code", -1))
	if code != BillingClient.BillingResponseCode.OK:
		var reason: String = "unavailable" if (
			code == BillingClient.BillingResponseCode.SERVICE_UNAVAILABLE
			or code == BillingClient.BillingResponseCode.BILLING_UNAVAILABLE
			or code == BillingClient.BillingResponseCode.NETWORK_ERROR
		) else ("code_%d" % code)
		_log_event("query_purchases_error", reason)
		if was_restore:
			restore_completed.emit(RestoreResult.ERROR, reason)
		return

	var had_ads_removed: bool = SaveManager.is_ads_removed()
	var found_remove_ads: bool = false
	var purchases_list: Variant = response.get("purchases", [])
	if purchases_list is Array:
		for raw_purchase: Variant in purchases_list:
			if not (raw_purchase is Dictionary):
				continue
			if _process_purchase_dict(raw_purchase as Dictionary, false):
				found_remove_ads = true
	if was_restore:
		_log_event("restore_ok" if found_remove_ads else "restore_empty")
		restore_completed.emit(RestoreResult.FOUND if found_remove_ads else RestoreResult.EMPTY, "")
	elif found_remove_ads and not had_ads_removed:
		_log_event("silent_restore_ok")
		restore_completed.emit(RestoreResult.FOUND, "")


func _on_purchase_updated(response: Dictionary) -> void:
	_purchase_in_flight = false
	var code: int = int(response.get("response_code", -1))
	if code == BillingClient.BillingResponseCode.OK:
		var purchases_list: Variant = response.get("purchases", [])
		if purchases_list is Array:
			for raw_purchase: Variant in purchases_list:
				if raw_purchase is Dictionary:
					_process_purchase_dict(raw_purchase as Dictionary, true)
	elif code == BillingClient.BillingResponseCode.USER_CANCELED:
		_log_event("purchase_cancelled", "user_canceled")
		purchase_cancelled.emit(PRODUCT_REMOVE_ADS)
	elif code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED:
		_log_event("purchase_already_owned", PRODUCT_REMOVE_ADS)
		SaveManager.set_ads_removed(true)
		_query_existing_purchases()
		purchase_succeeded.emit(PRODUCT_REMOVE_ADS)
	elif code == BillingClient.BillingResponseCode.SERVICE_UNAVAILABLE or code == BillingClient.BillingResponseCode.BILLING_UNAVAILABLE or code == BillingClient.BillingResponseCode.NETWORK_ERROR:
		_log_event("purchase_error", "unavailable_code_%d" % code)
		purchase_failed.emit(PRODUCT_REMOVE_ADS, "unavailable")
	else:
		_log_event("purchase_error", "code_%d" % code)
		purchase_failed.emit(PRODUCT_REMOVE_ADS, "code_%d" % code)


func _on_acknowledge_purchase_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	var token: String = str(response.get("token", ""))
	if not token.is_empty():
		_ack_in_flight_tokens.erase(token)
	else:
		_ack_in_flight_tokens.clear()
	if code == BillingClient.BillingResponseCode.OK:
		if not token.is_empty():
			_pending_ack_tokens.erase(token)
		_log_event("purchase_ack_ok")
	else:
		_log_event("purchase_ack_error", "code=%d" % code)
