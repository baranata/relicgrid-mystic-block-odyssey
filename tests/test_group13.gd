extends SceneTree
## Grup 13 (performans) doğrulama testleri: arka plan kaydı güvenli mi, tepsi önbelleği sonucu değiştiriyor mu.
## Çalıştırma: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_group13.gd

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _wait_write(bsm) -> void:
	for _i in range(300):
		if int(bsm._write_task) == -1:
			return
		await process_frame


func _run() -> void:
	var bsm = root.get_node("BoardSaveManager")
	var SafeSave = load("res://scripts/SafeSave.gd")
	var mode: int = 1

	# =========================================================================
	# 1) Ertelenmiş kayıt arka planda yazılıyor ve doğru içerikle diske iniyor
	# =========================================================================
	bsm.clear_saved_run(mode, 0)
	bsm.save_run({"mode": mode, "stage": 0, "score": 111})
	await _frames(1)
	var started: bool = int(bsm._write_task) != -1 or bsm.has_saved_run(mode, 0)
	_assert(started, "Kayıt: ertelenmiş kayıt başladı")
	await _wait_write(bsm)
	await _frames(1)
	var path: String = bsm._path_for_mode(mode, 0)
	var on_disk: Variant = SafeSave.read_json(path)
	_assert(on_disk is Dictionary and int((on_disk as Dictionary).get("score", 0)) == 111, "Kayıt: arka plan yazması dosyaya indi")
	_assert(not FileAccess.get_file_as_string(path).contains("\t"), "Kayıt: JSON girintisiz (daha küçük)")

	# =========================================================================
	# 2) Yazma sürerken silinen kayıt geri gelmez
	# =========================================================================
	for k in range(5):
		bsm.save_run({"mode": mode, "stage": 0, "score": 200 + k})
		bsm._flush_queued_save()
		bsm.clear_saved_run(mode, 0)
		await _frames(1)
	await _wait_write(bsm)
	await _frames(2)
	_assert(not bsm.has_saved_run(mode, 0) and not SafeSave.exists(path), "Kayıt: yazma sürerken silinen kayıt geri gelmedi")

	# =========================================================================
	# 3) Yazılmakta olan kayıt okunabiliyor; art arda kayıtlarda en sonuncusu kalıyor
	# =========================================================================
	bsm.save_run({"mode": mode, "stage": 0, "score": 300})
	bsm._flush_queued_save()
	var mid: Dictionary = bsm.load_run(mode, 0)
	_assert(int(mid.get("score", 0)) == 300, "Kayıt: yazılırken okunan kayıt güncel")
	for k in range(40):
		bsm.save_run({"mode": mode, "stage": 0, "score": 400 + k})
		await _frames(1)
	await _wait_write(bsm)
	await _frames(2)
	bsm._save_now()
	var last: Variant = SafeSave.read_json(path)
	_assert(last is Dictionary and int((last as Dictionary).get("score", 0)) == 439, "Kayıt: art arda 40 kayıtta en sonuncusu diskte")
	_assert(int(bsm.get_latest_run().get("score", 0)) == 439, "Kayıt: DEVAM ET en son kaydı buluyor")

	# =========================================================================
	# 4) Uygulama arka plana giderken bekleyen kayıt hemen yazılıyor
	# =========================================================================
	bsm.save_run({"mode": mode, "stage": 0, "score": 500})
	bsm._flush_queued_save()
	bsm.save_run({"mode": mode, "stage": 0, "score": 501})
	bsm._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var paused: Variant = SafeSave.read_json(path)
	_assert(int(bsm._write_task) == -1 and paused is Dictionary and int((paused as Dictionary).get("score", 0)) == 501, "Kayıt: arka plana geçerken bekleyen kayıt yazıldı")

	# =========================================================================
	# 5) Eşzamanlı yedek yol (async_writes = false) aynen çalışıyor
	# =========================================================================
	bsm.async_writes = false
	bsm.save_run({"mode": mode, "stage": 0, "score": 600})
	await _frames(2)
	var sync_v: Variant = SafeSave.read_json(path)
	_assert(int(bsm._write_task) == -1 and sync_v is Dictionary and int((sync_v as Dictionary).get("score", 0)) == 600, "Kayıt: eşzamanlı yol da çalışıyor")
	bsm.async_writes = true
	bsm.clear_saved_run(mode, 0)

	# =========================================================================
	# 6) Tepsi önbelleği sonucu değiştirmiyor (aynı tahtada aynı parçalar)
	# =========================================================================
	var LG = load("res://scripts/LevelGenerator.gd")
	var same: bool = true
	var checked: int = 0
	for cfg in [LG.generate_special_endless_level(0), LG.generate_campaign_level(60), LG.generate_special_endless_level(LG.ArchType.GRAND_9X9)]:
		var boards: Array = []
		var trays: Array = []
		for k in range(2):
			var bd = load("res://scripts/GridBoard.gd").new()
			bd.size = Vector2(640, 640)
			root.add_child(bd)
			bd.setup_from_level(cfg)
			var tr = load("res://scripts/PieceTray.gd").new()
			root.add_child(tr)
			tr.plan_memo_enabled = k == 0
			tr.setup_tray(bd, 4242, int(cfg.get("max_shape_tier", 2)), true)
			boards.append(bd)
			trays.append(tr)
		var rng := RandomNumberGenerator.new()
		rng.seed = 99
		for i in range(60):
			var occ_p: float = [0.0, 0.2, 0.35, 0.5, 0.65][i % 5]
			for r in range(boards[0].rows):
				for c in range(boards[0].cols):
					var o: bool = rng.randf() < occ_p
					for bd in boards:
						if bool(bd.cells[r][c]["active"]):
							bd.cells[r][c]["occupied"] = o
			trays[0].refill_tray()
			trays[1].refill_tray()
			checked += 1
			for s in range(3):
				if str(trays[0].slots[s].get("id", "")) != str(trays[1].slots[s].get("id", "")):
					same = false
		for n in boards + trays:
			n.queue_free()
	_assert(same and checked == 180, "Tepsi: önbellekli ve önbelleksiz plan aynı parçaları veriyor (%d tepsi)" % checked)

	# =========================================================================
	# 7) Ana kayıt ve günlük görevler de arka planda yazılıyor; sıra ve kapanış güvenli
	# =========================================================================
	var gs = root.get_node("GameState")
	var dq = root.get_node("DailyQuests")
	gs.coins = 1111
	gs.save_game()
	await _frames(1)
	gs.coins = 2222
	gs.save_game()  # ilk yazma sürerken ikinci kayıt: en son değer kalmalı
	for _i in range(300):
		await process_frame
		if not gs._save_writer().busy():
			break
	var gsd: Variant = SafeSave.read_json(gs.SAVE_PATH)
	_assert(gsd is Dictionary and int((gsd as Dictionary).get("coins", 0)) == 2222, "Ana kayıt: arka planda yazıldı, en son değer diskte")
	gs.coins = 3333
	gs.save_game()
	await _frames(1)
	gs.coins = 4444
	gs.save_game_now()  # anlık kayıt, süren yazmayı bekleyip en yeniyi yazar
	await _frames(5)
	gs._save_writer().join()
	var gsd2: Variant = SafeSave.read_json(gs.SAVE_PATH)
	_assert(gsd2 is Dictionary and int((gsd2 as Dictionary).get("coins", 0)) == 4444, "Ana kayıt: anlık kayıttan sonra eski arka plan yazması yeniyi ezmedi")
	gs.coins = 5555
	gs.save_game()
	await _frames(1)
	gs._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var gsd3: Variant = SafeSave.read_json(gs.SAVE_PATH)
	_assert(not gs._save_writer().busy() and gsd3 is Dictionary and int((gsd3 as Dictionary).get("coins", 0)) == 5555, "Ana kayıt: arka plana geçerken yazma tamamlandı")
	dq.bonus_claimed = true
	dq._save()
	await _frames(1)
	dq._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var dqd: Variant = SafeSave.read_json(dq.SAVE_PATH)
	_assert(dqd is Dictionary and bool((dqd as Dictionary).get("bonus_claimed", false)), "Günlük görevler: arka plan kaydı diskte")

	await _frames(2)
	print("\n=== GRUP 13: %d hata ===" % _failures.size())
	quit(1 if _failures.size() > 0 else 0)
