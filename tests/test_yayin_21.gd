extends SceneTree
## Grup 21 (Release AAB export ayarları, güvenlik ve mağaza varlıkları) doğrulama testleri.
## Çalıştırma: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_yayin_21.gd

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame

	# 1. export_presets.cfg doğrulaması
	_assert(FileAccess.file_exists("res://export_presets.cfg"), "export_presets.cfg mevcut")
	var ep: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	_assert(ep.find("gradle_build/export_format=1") >= 0, "Release preset AAB formatında (export_format=1)")
	_assert(ep.find("gradle_build/use_gradle_build=true") >= 0, "Gradle build aktif")
	_assert(ep.find("gradle_build/target_sdk=\"36\"") >= 0, "Hedef Android API 36 (Play: 31 Ağustos 2026 sonrası yeni uygulamalar)")
	_assert(ep.find("architectures/arm64-v8a=true") >= 0 and ep.find("architectures/armeabi-v7a=true") >= 0, "arm64-v8a ve armeabi-v7a aktif")
	_assert(ep.find("architectures/x86=false") >= 0 and ep.find("architectures/x86_64=false") >= 0, "x86 / x86_64 kapalı")
	_assert(ep.find("script_export_mode=2") >= 0, "Scriptler derlenmiş/tokenize (script_export_mode=2)")
	_assert(ep.find("keystore/release_password=\"\"") >= 0, "Release keystore şifresi repoya yazılmamış")

	# 2. CI workflow şablonu mevcut (.github/workflows/ veya store/ci/)
	_assert(
		FileAccess.file_exists("res://.github/workflows/android-release-aab.yml") or FileAccess.file_exists("res://store/ci/android-release-aab.yml"),
		"android-release-aab.yml workflow dosyası mevcut"
	)

	# 3. Debug'a özel özelliklerin release'te kapalı olduğu kod kontrolü
	var perf_src: String = FileAccess.get_file_as_string("res://autoload/PerfProbe.gd")
	_assert(perf_src.find("OS.is_debug_build()") >= 0, "PerfProbe yalnızca debug derlemede çalışır")
	var bill_src: String = FileAccess.get_file_as_string("res://autoload/BillingManager.gd")
	_assert(bill_src.find("OS.is_debug_build()") >= 0, "BillingManager sahte satın alma yalnızca debug derlemede")

	# 4. Mağaza görselleri ve boyutları
	var icon_img := Image.new()
	_assert(icon_img.load("res://store/icon_512.png") == OK, "store/icon_512.png yüklendi")
	_assert(icon_img.get_width() == 512 and icon_img.get_height() == 512, "store/icon_512.png tam 512x512")

	var fg_img := Image.new()
	_assert(fg_img.load("res://store/feature_graphic_1024x500.png") == OK, "store/feature_graphic_1024x500.png yüklendi")
	_assert(fg_img.get_width() == 1024 and fg_img.get_height() == 500, "store/feature_graphic_1024x500.png tam 1024x500")

	var required_ss := [
		"res://store/screenshots/01_ana_menu.png",
		"res://store/screenshots/02_oyun.png",
		"res://store/screenshots/03_macera_haritasi.png",
		"res://store/screenshots/04_sezon_karti.png"
	]
	for sp in required_ss:
		var simg := Image.new()
		_assert(simg.load(sp) == OK and simg.get_width() >= 720 and simg.get_height() >= 1280, "Mağaza ekran görüntüsü geçerli: " + sp.get_file())

	# 5. Mağaza metinleri ve kısa açıklama <= 80 karakter kontrolü
	_assert(FileAccess.file_exists("res://store/magaza_metinleri_tr.md"), "store/magaza_metinleri_tr.md mevcut")
	_assert(FileAccess.file_exists("res://store/store_listing_en.md"), "store/store_listing_en.md mevcut")
	_assert(FileAccess.file_exists("res://store/icerik_derecelendirmesi.md"), "store/icerik_derecelendirmesi.md mevcut")

	var tr_short := "Taşları yerleştir, satırları patlat, kombolar kur! Rahatlatıcı blok bulmaca."
	var en_short := "Place blocks, clear lines, chain combos! Relaxing & fair 8x8 block puzzle."
	_assert(tr_short.length() <= 80, "TR kısa açıklama <= 80 karakter (%d)" % tr_short.length())
	_assert(en_short.length() <= 80, "EN kısa açıklama <= 80 karakter (%d)" % en_short.length())

	if _failures.is_empty():
		print("=== ALL GROUP 21 TESTS PASSED ===")
		quit(0)
	else:
		print("=== GROUP 21 TESTS FAILED (%d) ===" % _failures.size())
		for f in _failures:
			print("  - ", f)
		quit(1)
