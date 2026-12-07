extends SceneTree
## Macera yıldızları hamle sayısına göre; hamle sayısı kaydedilip geri yükleniyor; HUD'da gösteriliyor.
var _f := 0
var _fails := 0

func ok(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		_fails += 1

func _process(_d: float) -> bool:
	_f += 1
	var gs = root.get_node("GameState")
	if _f == 3:
		gs.first_launch_done = true
		gs.endless_tutorial_done = true
		gs.active_mode = gs.PlayMode.CAMPAIGN
		gs.selected_stage = 40
		gs.unlocked_stage = 50
		change_scene_to_file("res://scenes/GameScene.tscn")
	if _f == 30:
		var sc = current_scene
		var sm: Array = sc.level_config.get("star_moves", [])
		ok(sm.size() == 2 and int(sm[0]) > 0 and int(sm[1]) > int(sm[0]), "bölüm 40 hamle hedefleri var %s" % str(sm))
		ok(sc.moves_used == 0, "hamle sayacı 0'dan başlıyor")
		sc._on_piece_placed({"lines_cleared": 0, "streak_count": 0, "score_gained": 10, "occupied_count": 5})
		ok(sc.moves_used == 1, "parça yerleşince hamle sayacı artıyor")
		ok(str(sc._goal_info_lbl.text).contains("★★★") and (str(sc._goal_info_lbl.text).contains("1/%d" % int(sm[0])) or (sc.move_limit() > 0 and str(sc._goal_info_lbl.text).contains("≤ %d" % int(sm[0])))), "HUD 3 yıldız hamle hedefini gösteriyor: %s" % sc._goal_info_lbl.text)
		ok(sc._compute_earned_stars() == 3, "hedef içinde bitirince 3 yıldız")
		sc.moves_used = int(sm[0]) + 1
		ok(sc._compute_earned_stars() == 2, "3 yıldız hedefi aşılınca 2 yıldız")
		sc.moves_used = int(sm[1]) + 1
		ok(sc._compute_earned_stars() == 1, "2 yıldız hedefi de aşılınca 1 yıldız")
		sc.moves_used = 17
		sc.save_current_progress()
		sc.moves_used = 0
		var data: Dictionary = root.get_node("BoardSaveManager").load_run(int(gs.active_mode), 40)
		ok(int(data.get("moves_used", -1)) == 17, "hamle sayısı yarım oyun kaydına yazılıyor")
		var LG = load("res://scripts/LevelGenerator.gd")
		var d: Dictionary = LG.generate_daily_level({"year": 2026, "month": 12, "day": 2})
		ok((d.get("star_moves", []) as Array).size() == 2, "günlük bulmacada hamle hedefi var %s" % str(d.get("star_moves")))
		var t: Dictionary = LG.generate_campaign_level(3)
		ok((t.get("star_moves", []) as Array).size() == 2, "öğretici bölümler hamle yıldızlarını kullanıyor")
		print("BITTI hatalar=%d" % _fails)
		quit()
	return false
