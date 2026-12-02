extends RefCounted
## Güvenli JSON kaydı. Telefon kayıt sırasında kapanırsa ilerleme silinmesin diye:
##   1) Veri önce "<dosya>.tmp" dosyasına yazılır ve boyutu doğrulanır.
##   2) Eski sağlam dosya "<dosya>.bak" olur, .tmp asıl dosyanın yerine geçer.
## Okurken sırayla asıl dosya, .tmp, .bak denenir; ilk sağlam olan kullanılır.
## Hiçbiri okunamazsa bozuk dosya "<dosya>.corrupt" olarak saklanır (silinmez, kurtarılabilir).
## Kullanım: const SafeSave := preload("res://scripts/SafeSave.gd")


static func write_json(path: String, data: Dictionary) -> bool:
	var tmp: String = path + ".tmp"
	var text: String = JSON.stringify(data, "\t")
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.flush()
	var err: int = f.get_error()
	f.close()
	if err != OK:
		return false
	# Yazılan boyutu doğrula (yarım kaldıysa asıl dosyaya dokunma). Eskiden dosya baştan okunup
	# ayrıştırılıyordu: kayıt maliyetinin yarısıydı ve sayfa önbelleğinden okuduğu için ek güvence vermiyordu.
	var check := FileAccess.open(tmp, FileAccess.READ)
	if check == null:
		return false
	var written: int = check.get_length()
	check.close()
	if written != text.to_utf8_buffer().size():
		return false
	var abs_path: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(abs_path + ".bak")
		DirAccess.rename_absolute(abs_path, abs_path + ".bak")
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_path) == OK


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
	for p in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
