extends SceneTree
## Türkçe karakter içeren oyun metinlerini İngilizceye çevirip hâlâ Türkçe kalanları listeler.
## Kullanım: Godot --headless --path . --script res://tools/en_eksik.gd -- dosya=<json listesi>
func _init() -> void:
	var path: String = ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("dosya="):
			path = str(a).substr(6)
	var txt: String = FileAccess.get_file_as_string(path)
	var arr: Variant = JSON.parse_string(txt)
	var LD: GDScript = load("res://scripts/LocaleData.gd")
	var re := RegEx.new()
	re.compile("[çğıöşüİÇĞÖŞÜ]")
	var n: int = 0
	for s in arr:
		var en: String = LD.translate_text(str(s), "en")
		if re.search(en) != null or OS.get_cmdline_user_args().has("hepsi"):
			n += 1
			print("EKSIK\t", s, "\t=>\t", en)
	print("TOPLAM_EKSIK ", n, " / ", (arr as Array).size())
	quit()
