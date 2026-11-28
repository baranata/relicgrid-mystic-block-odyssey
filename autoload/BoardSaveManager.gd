extends Node
## Otomatik oyun içi durum kaydı ve kaldığın yerden devam yöneticisi.
## Her oyun modunun kendi kayıt yuvası vardır (user://saved_run_<mod>.json),
## kampanyada ise her bölüm ayrı kaydedilir (user://saved_run_0_s<bolum>.json):
## başka bir bölüme veya moda başlamak yarım kalan kaydı silmez.

const SAVED_RUN_TEMPLATE: String = "user://saved_run_%d.json"
const SAVED_CAMPAIGN_TEMPLATE: String = "user://saved_run_0_s%d.json"
const LEGACY_SAVED_RUN_PATH: String = "user://saved_run.json"


func _ready() -> void:
	_migrate_legacy_save()


func _path_for_mode(mode: int, stage: int = 0) -> String:
	if mode == int(GameState.PlayMode.CAMPAIGN) and stage > 0:
		return SAVED_CAMPAIGN_TEMPLATE % stage
	return SAVED_RUN_TEMPLATE % mode


## Eski tek yuvalı kayıtları yeni yuvaya (kampanyada bölüm bazlı yuvaya) taşır.
func _migrate_legacy_save() -> void:
	if FileAccess.file_exists(LEGACY_SAVED_RUN_PATH):
		var data: Dictionary = _read_json(LEGACY_SAVED_RUN_PATH)
		if not data.is_empty() and data.has("mode"):
			var target: String = _path_for_mode(int(data["mode"]), int(data.get("stage", 0)))
			if not FileAccess.file_exists(target):
				_write_json(target, data)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_SAVED_RUN_PATH))

	var legacy_campaign_path: String = SAVED_RUN_TEMPLATE % int(GameState.PlayMode.CAMPAIGN)
	if FileAccess.file_exists(legacy_campaign_path):
		var cdata: Dictionary = _read_json(legacy_campaign_path)
		if not cdata.is_empty():
			var st: int = int(cdata.get("stage", 0))
			if st > 0:
				var ctarget: String = _path_for_mode(int(GameState.PlayMode.CAMPAIGN), st)
				if not FileAccess.file_exists(ctarget):
					_write_json(ctarget, cdata)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_campaign_path))


func has_saved_run(mode: int, stage: int = 0) -> bool:
	return FileAccess.file_exists(_path_for_mode(mode, stage))


func save_run(payload: Dictionary) -> void:
	if payload.is_empty() or not payload.has("mode"):
		return
	var data: Dictionary = payload.duplicate()
	data["saved_at"] = int(Time.get_unix_time_from_system())
	var mode: int = int(payload["mode"])
	var stage: int = int(payload.get("stage", 0))
	_write_json(_path_for_mode(mode, stage), data)


func load_run(mode: int, stage: int = 0) -> Dictionary:
	return _read_json(_path_for_mode(mode, stage))


## Ana menüdeki "DEVAM ET" butonu için en son kaydedilen yarım oyunu döndürür.
func get_latest_run() -> Dictionary:
	var latest: Dictionary = {}
	var dir := DirAccess.open("user://")
	if dir == null:
		return latest
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.begins_with("saved_run_") and fname.ends_with(".json"):
			var data: Dictionary = _read_json("user://" + fname)
			if not data.is_empty():
				if latest.is_empty() or int(data.get("saved_at", 0)) > int(latest.get("saved_at", 0)):
					latest = data
		fname = dir.get_next()
	dir.list_dir_end()
	return latest


func clear_saved_run(mode: int, stage: int = 0) -> void:
	var path: String = _path_for_mode(mode, stage)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var raw_text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
