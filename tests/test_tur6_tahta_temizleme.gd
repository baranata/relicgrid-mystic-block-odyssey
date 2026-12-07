extends SceneTree
## 6. tur: tahta temizleme araması arka planda çalışır, ana kareyi bekletmez, sonuç tepsiye konur.
## Çalıştırma: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_tur6_tahta_temizleme.gd

var step := 0
var fails := 0
var board
var tray
var t_start := 0


func _check(cond: bool, msg: String) -> void:
	print(("PASS: " if cond else "FAIL: ") + msg)
	if not cond:
		fails += 1


func _process(_d: float) -> bool:
	step += 1
	if step == 2:
		var LG = load("res://scripts/LevelGenerator.gd")
		board = load("res://scripts/GridBoard.gd").new()
		tray = load("res://scripts/PieceTray.gd").new()
		root.add_child(board)
		root.add_child(tray)
		board.size = Vector2(640, 640)
		board.setup_from_level(LG.generate_normal_endless_level())
		tray.setup_tray(board, 11, 2, false)
		for r in range(8):
			for c in range(8):
				board.cells[r][c]["occupied"] = false
		for c in range(4):
			board.cells[0][c]["occupied"] = true
		tray.refill_tray()
		var pool: Array[Dictionary] = load("res://scripts/PieceLibrary.gd").get_all_shapes()
		var t0: int = Time.get_ticks_usec()
		tray._ac_start_async(tray._ac_snapshot(pool))
		var dt: int = Time.get_ticks_usec() - t0
		_check(dt < 2000, "arama başlatmak ana kareyi bekletmez (%d µs)" % dt)
		_check(not tray.last_all_clear_offer, "sonuç aynı karede uygulanmaz")
		t_start = step
	elif step > 2 and step < 200 and tray.last_all_clear_offer:
		var ids: Array = []
		for s in tray.slots:
			ids.append(str(s.get("id", "")))
		_check(true, "arka plan sonucu tepsiye kondu (%d kare sonra): %s" % [step - t_start, str(ids)])
		# Tepsi el değmişse sonuç uygulanmaz
		tray.refill_tray()
		tray.last_all_clear_offer = false
		tray._ac_start_async(tray._ac_snapshot(load("res://scripts/PieceLibrary.gd").get_all_shapes()))
		tray.slots[0] = {}
		step = 500
	elif step > 500 and step < 560:
		if tray._ac_task < 0 and step > 520:
			_check(not tray.last_all_clear_offer, "oyuncu parça koyduysa tepsi değiştirilmez")
			step = 1000
	elif step == 200:
		_check(false, "arka plan sonucu 200 karede gelmedi")
		step = 1000
	if step >= 1000:
		print("=== FAILURES: %d ===" % fails if fails > 0 else "=== ALL ROUND 6 BOARD CLEAR TESTS PASSED ===")
		quit(1 if fails > 0 else 0)
	return false
