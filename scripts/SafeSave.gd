extends RefCounted
## Güvenli JSON kaydı. Telefon kayıt sırasında kapanırsa ilerleme silinmesin diye:
##   1) Veri önce "<dosya>.tmp" dosyasına yazılır ve boyutu doğrulanır.
##   2) Eski sağlam dosya "<dosya>.bak" olur, .tmp asıl dosyanın yerine geçer.
## Okurken sırayla asıl dosya, .tmp, .bak denenir; ilk sağlam olan kullanılır.
## Hiçbiri okunamazsa bozuk dosya "<dosya>.corrupt" olarak saklanır (silinmez, kurtarılabilir).
## Kullanım: const SafeSave := preload("res://scripts/SafeSave.gd")


const BAK_ROTATE_EVERY: int = 20
static var _write_counts: Dictionary = {}


static func write_json(path: String, data: Dictionary) -> bool:
	var tmp: String = path + ".tmp"
	var raw: PackedByteArray = JSON.stringify(data, "\t").to_utf8_buffer()
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(raw)
	f.flush()
	var written: int = f.get_length()
	var err: int = f.get_error()
	f.close()
	if err != OK or written != raw.size():
		return false
	var abs_path: String = ProjectSettings.globalize_path(path)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp)
	var count: int = int(_write_counts.get(path, 0)) + 1
	_write_counts[path] = count
	if FileAccess.file_exists(path):
		var has_bak: bool = FileAccess.file_exists(path + ".bak")
		if not has_bak or (count % BAK_ROTATE_EVERY) == 0:
			if has_bak:
				DirAccess.remove_absolute(abs_path + ".bak")
			DirAccess.rename_absolute(abs_path, abs_path + ".bak")
	if DirAccess.rename_absolute(abs_tmp, abs_path) != OK:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(abs_path)
		if DirAccess.rename_absolute(abs_tmp, abs_path) != OK:
			return false
	return true


static func as_int(d: Dictionary, key: String, default_val: int = 0) -> int:
	var v: Variant = d.get(key, default_val)
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		var fv: float = float(v)
		if is_nan(fv) or is_inf(fv):
			return default_val
		return int(v)
	return default_val


static func as_float(d: Dictionary, key: String, default_val: float = 0.0) -> float:
	var v: Variant = d.get(key, default_val)
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		var fv: float = float(v)
		if is_nan(fv) or is_inf(fv):
			return default_val
		return fv
	return default_val


static func as_bool(d: Dictionary, key: String, default_val: bool = false) -> bool:
	var v: Variant = d.get(key, default_val)
	if typeof(v) == TYPE_BOOL:
		return bool(v)
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		var fv: float = float(v)
		if not is_nan(fv) and not is_inf(fv):
			return int(v) != 0
	return default_val


static func as_str(d: Dictionary, key: String, default_val: String = "") -> String:
	var v: Variant = d.get(key, default_val)
	return str(v) if typeof(v) == TYPE_STRING else default_val


## Sağlam bir sözlük bulursa onu, bulamazsa null döndürür.
static func read_json(path: String) -> Variant:
	for p in [path, path + ".tmp", path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Dictionary:
			if p != path:
				push_warning("SafeSave: %s okunamadı, %s kullanıldı" % [path, p])
			return parsed
	if FileAccess.file_exists(path):
		var abs_path: String = ProjectSettings.globalize_path(path)
		DirAccess.copy_absolute(abs_path, abs_path + ".corrupt")
		push_warning("SafeSave: %s bozuk, .corrupt olarak saklandı" % path)
	return null


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp") or FileAccess.file_exists(path + ".bak")


static func remove(path: String) -> void:
	_write_counts.erase(path)
	for p in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
