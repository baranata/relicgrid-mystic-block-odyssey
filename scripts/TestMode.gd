extends RefCounted
## Test yalıtımı. Oyun res://tests/ altındaki bir test betiğiyle (-s) çalıştırılınca
## bütün kayıtlar oyuncunun gerçek kayıtları yerine user://_test/ klasörüne gider ve
## bu klasör her test sürecinin başında bir kez boşaltılır. Böylece:
##   - testler geliştiricinin kendi ilerlemesini silmez ya da değiştirmez,
##   - her test temiz kayıtla başlar; sıra ve tekrar çalıştırma sonucu değiştirmez.
## Normal oyunda (test betiği yokken) yollar aynen kalır.
## Kullanım: const TestMode := preload("res://scripts/TestMode.gd"); var SAVE_PATH: String = TestMode.p("user://x.json")

const TEST_DIR: String = "user://_test/"

static var _checked: bool = false
static var _active: bool = false


static func is_active() -> bool:
	if not _checked:
		var decided: bool = false
		# 1) Komut satırı: "-s res://tests/..." (en erken, test betiği yüklenirken bile bilinir)
		for a in OS.get_cmdline_args():
			if str(a).begins_with("res://tests/") or str(a).replace("\\", "/").begins_with("tests/"):
				_active = true
				decided = true
		# 2) Ana döngü betiği (komut satırı farklı yazılmışsa)
		if not decided:
			var ml: MainLoop = Engine.get_main_loop()
			if ml != null:
				var sc: Script = ml.get_script()
				_active = sc != null and sc.resource_path.begins_with("res://tests/")
				decided = true
		if not decided:
			return false  # henüz bilinmiyor: karar önbelleğe alınmaz
		_checked = true
		if _active:
			_wipe()
	return _active


## "user://dosya" yolunu test modunda "user://_test/dosya" yapar.
static func p(path: String) -> String:
	if is_active() and path.begins_with("user://") and not path.begins_with(TEST_DIR):
		return TEST_DIR + path.substr(7)
	return path


## Kayıtların bulunduğu klasör ("user://" ya da "user://_test/").
static func dir() -> String:
	return TEST_DIR if is_active() else "user://"


static func _wipe() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_DIR))
	var d := DirAccess.open(TEST_DIR)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
