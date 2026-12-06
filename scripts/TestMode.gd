extends RefCounted
## Test yalıtımı. Oyun res://tests/ altındaki bir test betiğiyle (-s) çalıştırılınca
## bütün kayıtlar oyuncunun gerçek kayıtları yerine user://_test/ klasörüne gider ve
## bu klasör her test sürecinin başında bir kez boşaltılır. Böylece:
##   - testler geliştiricinin kendi ilerlemesini silmez ya da değiştirmez,
##   - her test temiz kayıtla başlar; sıra ve tekrar çalıştırma sonucu değiştirmez.
## Ölçüm araçları (res://tools/ altındaki botlar) da aynı şekilde yalıtılır ama ayrı klasöre
## (user://_tools/) yazar: araç ile test aynı anda çalışırsa birbirinin kaydını silmez.
## Normal oyunda (test betiği yokken) yollar aynen kalır.
## Kullanım: const TestMode := preload("res://scripts/TestMode.gd"); var SAVE_PATH: String = TestMode.p("user://x.json")

const TEST_DIR: String = "user://_test/"
const TOOLS_DIR: String = "user://_tools/"

static var _checked: bool = false
static var _active: bool = false
static var _dir: String = TEST_DIR


static func _kind_of(path: String) -> String:
	var pth: String = path.replace("\\", "/")
	if pth.begins_with("res://tests/") or pth.begins_with("tests/"):
		return "test"
	if pth.begins_with("res://tools/") or pth.begins_with("tools/"):
		return "tool"
	return ""


static func is_active() -> bool:
	if not _checked:
		var decided: bool = false
		# 1) Komut satırı: "-s res://tests/..." (en erken, test betiği yüklenirken bile bilinir)
		for a in OS.get_cmdline_args():
			var kind: String = _kind_of(str(a))
			if kind != "":
				_active = true
				_dir = TOOLS_DIR if kind == "tool" else TEST_DIR
				decided = true
		# 2) Ana döngü betiği (komut satırı farklı yazılmışsa)
		if not decided:
			var ml: MainLoop = Engine.get_main_loop()
			if ml != null:
				var sc: Script = ml.get_script()
				var kind2: String = _kind_of(sc.resource_path) if sc != null else ""
				_active = kind2 != ""
				_dir = TOOLS_DIR if kind2 == "tool" else TEST_DIR
				decided = true
		if not decided:
			return false  # henüz bilinmiyor: karar önbelleğe alınmaz
		_checked = true
		if _active:
			_wipe()
	return _active


## "user://dosya" yolunu test modunda "user://_test/dosya" (araçlarda "user://_tools/dosya") yapar.
static func p(path: String) -> String:
	if is_active() and path.begins_with("user://") and not path.begins_with(_dir):
		return _dir + path.substr(7)
	return path


## Kayıtların bulunduğu klasör ("user://", "user://_test/" ya da "user://_tools/").
static func dir() -> String:
	return _dir if is_active() else "user://"


static func _wipe() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	var d := DirAccess.open(_dir)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
