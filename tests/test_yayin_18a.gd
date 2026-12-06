extends SceneTree
## Grup 18a (Türkçe font ve glif doğrulama) testleri.
## Çalıştırma: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_yayin_18a.gd

const TURKISH_CHARS: Array[String] = ["Ş", "ş", "Ğ", "ğ", "İ", "ı", "Ö", "ö", "Ü", "ü", "Ç", "ç"]

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _check_font_file_turkish(path: String) -> void:
	_assert(ResourceLoader.exists(path), "Font dosyası mevcut: " + path)
	var f: FontFile = load(path)
	_assert(f != null, "Font yüklendi: " + path)
	if f == null:
		return
	var missing: Array[String] = []
	for ch in TURKISH_CHARS:
		if not f.has_char(ch.unicode_at(0)):
			missing.append(ch)
	_assert(missing.is_empty(), "%s tüm Türkçe harfleri (ŞşĞğİıÖöÜüÇç) içeriyor (eksik: %s)" % [path.get_file(), str(missing)])


func _check_shaped_turkish(label: String, font: Font) -> void:
	_assert(font != null, label + " fontu null değil")
	if font == null:
		return
	var ts := TextServerManager.get_primary_interface()
	var sample := "ŞşĞğİıÖöÜüÇç"
	var rid := ts.create_shaped_text()
	ts.shaped_text_add_string(rid, sample, font.get_rids(), 32, {}, "tr")
	ts.shaped_text_shape(rid)
	var glyphs := ts.shaped_text_get_glyphs(rid)
	ts.free_rid(rid)
	var decomposed: Array[String] = []
	for g in glyphs:
		if int(g.get("count", 1)) > 1:
			var s_idx: int = int(g.get("start", 0))
			var e_idx: int = int(g.get("end", s_idx + 1))
			decomposed.append(sample.substr(s_idx, e_idx - s_idx))
	_assert(decomposed.is_empty(), "%s Türkçe harfleri ayrıştırmadan (precomposed) çiziyor (decomposed: %s)" % [label, str(decomposed)])
	_assert(glyphs.size() == TURKISH_CHARS.size(), "%s tam %d glif üretiyor (üretilen: %d)" % [label, TURKISH_CHARS.size(), glyphs.size()])


func _run() -> void:
	await process_frame
	var tm := root.get_node_or_null("/root/ThemeManager")
	_assert(tm != null, "ThemeManager autoload erişilebilir")
	if tm == null:
		quit(1)
		return

	# 1. Tüm aktif font dosyaları Türkçe karakterleri eksiksiz içermeli
	_check_font_file_turkish(tm.FONT_BODY_PATH)
	_check_font_file_turkish(tm.FONT_DISPLAY_PATH)
	_check_font_file_turkish(tm.FONT_ROUND_PATH)

	# 2. OFL lisans dosyası mevcut olmalı
	_assert(FileAccess.file_exists("res://assets/fonts/OFL-Nunito.txt"), "OFL-Nunito.txt lisans dosyası mevcut")

	# 3. Açık Hamur (clay) temasında body ve display fontları
	tm.appearance_mode = "light"
	tm.dark_mode = false
	tm.apply_theme("pastel_light")
	tm._setup_fonts()
	_check_shaped_turkish("pastel_light font_body", tm.font_body)
	_check_shaped_turkish("pastel_light font_display", tm.font_display)

	# 4. Koyu Hamur (clay) temasında body ve display fontları
	tm.appearance_mode = "dark"
	tm.dark_mode = true
	tm.apply_theme("pastel_dark")
	tm._setup_fonts()
	_check_shaped_turkish("pastel_dark font_body", tm.font_body)
	_check_shaped_turkish("pastel_dark font_display", tm.font_display)

	# 5. Klasik (non-clay) temada Rubik + Cinzel
	tm.apply_theme("emerald_temple")
	tm._setup_fonts()
	_check_shaped_turkish("emerald_temple font_body", tm.font_body)
	_check_shaped_turkish("emerald_temple font_display", tm.font_display)

	if _failures.is_empty():
		print("=== ALL GROUP 18a TESTS PASSED ===")
		quit(0)
	else:
		print("=== GROUP 18a TESTS FAILED (%d) ===" % _failures.size())
		for f in _failures:
			print("  - ", f)
		quit(1)
