extends RefCounted
## Google UMP (User Messaging Platform) onay arka ucu.
## Android'de PoingGodotAdMob / UserMessagingPlatform eklentisi varsa AB/İngiltere için UMP formunu yönetir.
## Kullanıcı zaten karar verdiyse ikinci kez onay istemez; onay verilmeden kişiselleştirilmiş reklam açılmaz.

const SdkConfig := preload("res://scripts/platform/SdkConfig.gd")

var _ump_plugin: Object = null
var _callback: Callable = Callable()
var _finished: bool = false


func _init() -> void:
	_detect_plugin()


func _detect_plugin() -> void:
	if Engine.has_singleton("UserMessagingPlatform"):
		_ump_plugin = Engine.get_singleton("UserMessagingPlatform")
	elif Engine.has_singleton("PoingGodotAdMobUmp"):
		_ump_plugin = Engine.get_singleton("PoingGodotAdMobUmp")
	elif Engine.has_singleton("GodotUmp"):
		_ump_plugin = Engine.get_singleton("GodotUmp")


func set_plugin_for_test(plugin: Object) -> void:
	_ump_plugin = plugin


func is_available() -> bool:
	return _ump_plugin != null and SdkConfig.is_ump_enabled()


## UMP onay akışını başlatır.
## on_done(handled_by_ump: bool, granted: bool) tam bir kez çağrılır:
## - handled_by_ump == true: UMP karar verdi (KVKK modalı ikinci kez gösterilmemeli).
## - handled_by_ump == false: UMP mevcut değil veya gerekmedi (KVKK modalı gösterilebilir).
func request_consent(on_done: Callable) -> void:
	_finished = false
	_callback = on_done
	if not is_available():
		_finish(false, false)
		return
	if _ump_plugin.has_signal("consent_info_updated") and not _ump_plugin.is_connected("consent_info_updated", _on_ump_updated):
		_ump_plugin.connect("consent_info_updated", _on_ump_updated)
	if _ump_plugin.has_signal("consent_form_dismissed") and not _ump_plugin.is_connected("consent_form_dismissed", _on_ump_dismissed):
		_ump_plugin.connect("consent_form_dismissed", _on_ump_dismissed)
	if _ump_plugin.has_signal("consent_error") and not _ump_plugin.is_connected("consent_error", _on_ump_error):
		_ump_plugin.connect("consent_error", _on_ump_error)

	if _ump_plugin.has_method("request_consent_info_update"):
		_ump_plugin.call("request_consent_info_update")
	elif _ump_plugin.has_method("update_consent_info"):
		_ump_plugin.call("update_consent_info")
	else:
		_finish(false, false)


func _on_ump_updated(form_required: bool, can_request_ads: bool) -> void:
	if _finished:
		return
	if form_required and _ump_plugin != null and _ump_plugin.has_method("load_and_show_consent_form"):
		_ump_plugin.call("load_and_show_consent_form")
		return
	# AB/İngiltere dışında form gerekmediyse KVKK akışına bırak (handled_by_ump=false)
	if not form_required:
		_finish(false, can_request_ads)
		return
	_finish(true, can_request_ads)


func _on_ump_dismissed(can_request_personalized: bool) -> void:
	_finish(true, can_request_personalized)


func _on_ump_error(_code: int, _msg: String) -> void:
	# UMP ağ hatasında kişiselleştirilmiş reklamı kapalı tut, KVKK yerel akışına düş
	_finish(false, false)


func _finish(handled_by_ump: bool, granted: bool) -> void:
	if _finished:
		return
	_finished = true
	var cb: Callable = _callback
	_callback = Callable()
	if cb.is_valid():
		cb.call(handled_by_ump, granted)
