extends SceneTree
## Normal Sonsuz modda 3'lü tur bitince (reklam baskısı doluysa) hediyeli reklam teklifi çıkıyor mu?
var _f := 0
var gs_scene: Node = null

func _find_modal(n: Node) -> bool:
	for ch in n.get_children():
		if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("NoticeModal.gd"):
			return true
		if _find_modal(ch):
			return true
	return false

func _process(_d: float) -> bool:
	_f += 1
	var gs = root.get_node("GameState")
	var ad = root.get_node("AdManager")
	if _f == 3:
		gs.first_launch_done = true
		gs.endless_tutorial_done = true
		gs.no_ads = false
		gs.active_mode = gs.PlayMode.MODE_NORMAL_ENDLESS
		change_scene_to_file("res://scenes/GameScene.tscn")
	if _f == 30:
		gs_scene = current_scene
		ad._total_play_seconds = 9999.0
		ad._session_play_seconds = 9999.0
		ad._play_seconds_since_ad = 9999.0
		ad._play_seconds_since_decline = 9999.0
		ad._pressure = 99999.0
		# Tepsiyi boşalt ve sıradan (kombosuz) bir yerleştirme bildir
		var tray = gs_scene.piece_tray
		tray.slots = [{}, {}, {}]
		gs_scene._record_zone_active = false
		gs_scene._on_turn_finished({"lines_cleared": 0, "streak_count": 0, "score_gained": 10, "occupied_count": 5}, true)
	if _f == 45:
		var ok: bool = ad.is_showing() and _find_modal(root)
		print(("PASS " if ok else "FAIL ") + "Normal Sonsuz modda tur sonunda hediyeli reklam teklifi çıktı")
		quit()
	return false
