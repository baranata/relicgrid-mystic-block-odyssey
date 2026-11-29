extends Node
## Oturum, Tutundurma (D1/D7) ve Huni (Funnel) Analitik Yöneticisi.
## Yerel olarak user://analytics.json dosyasında tutar; Android üzerinde
## FirebaseAnalytics eklentisi mevcutsa olayları otomatik olarak Firebase'e iletir.

const ANALYTICS_PATH: String = "user://analytics.json"

var first_day: String = ""
var sessions_count: int = 0
var active_days: Array = []
var milestones: Dictionary = {}
var _firebase: Object = null
var _session_start_msec: int = 0


func _ready() -> void:
	_session_start_msec = Time.get_ticks_msec()
	if Engine.has_singleton("FirebaseAnalytics"):
		_firebase = Engine.get_singleton("FirebaseAnalytics")
	_load()
	var today: String = GameState.get_today_key()
	if first_day == "":
		first_day = today
	if not active_days.has(today):
		active_days.append(today)
	sessions_count += 1
	_save()
	log_event("session_start", {"session": sessions_count, "days_active": active_days.size()})


func log_event(event_name: String, params: Dictionary = {}) -> void:
	if _firebase != null and _firebase.has_method("log_event"):
		_firebase.call("log_event", event_name, params)
	if not milestones.has(event_name):
		milestones[event_name] = {
			"first_at": GameState.get_today_key(),
			"count": 1
		}
	else:
		milestones[event_name]["count"] = int(milestones[event_name].get("count", 0)) + 1
	_save()


func get_session_seconds() -> int:
	return int((Time.get_ticks_msec() - _session_start_msec) / 1000)


func _save() -> void:
	var payload: Dictionary = {
		"first_day": first_day,
		"sessions_count": sessions_count,
		"active_days": active_days,
		"milestones": milestones
	}
	var f := FileAccess.open(ANALYTICS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func _load() -> void:
	if not FileAccess.file_exists(ANALYTICS_PATH):
		return
	var f := FileAccess.open(ANALYTICS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	first_day = str(d.get("first_day", ""))
	sessions_count = maxi(0, int(d.get("sessions_count", 0)))
	var raw_days: Variant = d.get("active_days", [])
	if typeof(raw_days) == TYPE_ARRAY:
		active_days = raw_days
	var raw_m: Variant = d.get("milestones", {})
	if typeof(raw_m) == TYPE_DICTIONARY:
		milestones = raw_m
