extends SceneTree
## 6. tur: Macera hamle sınırı, patron bölümleri ve tahta temizleme hesabı.
## Çalıştırma: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_tur6_macera.gd

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _initialize() -> void:
	call_deferred("_run")


## Parçaları gerçek GridBoard'da sırayla dener; bir yerleşim "all_clear" verirse true.
func _real_all_clear(board, shapes: Array, occ_cols: Array) -> bool:
	var rng := RandomNumberGenerator.new()
	return _try_seq(board, shapes, 0, occ_cols, rng)


func _try_seq(board, shapes: Array, i: int, occ_cols: Array, rng: RandomNumberGenerator) -> bool:
	if i >= shapes.size():
		return false
	var snap: Array = []
	for r in range(board.rows):
		var row: Array = []
		for c in range(board.cols):
			row.append(bool(board.cells[r][c]["occupied"]))
		snap.append(row)
	for r in range(board.rows):
		for c in range(board.cols):
			var piece: Dictionary = load("res://scripts/PieceLibrary.gd").create_piece_instance(shapes[i], rng, false, {})
			if not board.can_place_piece(piece, Vector2i(c, r)):
				continue
			var s: Dictionary = board.place_piece(piece, Vector2i(c, r))
			if bool(s.get("all_clear", false)):
				return true
			if i + 1 < shapes.size() and _try_seq(board, shapes, i + 1, occ_cols, rng):
				return true
			for rr in range(board.rows):
				for cc in range(board.cols):
					board.cells[rr][cc]["occupied"] = snap[rr][cc]
	return false


func _run() -> void:
	var LG = load("res://scripts/LevelGenerator.gd")

	# Hamle sınırı 30. bölümden başlar
	_assert(int(LG.generate_campaign_level(29).get("move_limit", 0)) == 0, "29. bölümde hamle sınırı yok")
	var bad_limit: Array = []
	var bad_stars: Array = []
	for st in range(30, LG.MAX_STAGE + 1):
		var cfg: Dictionary = LG.generate_campaign_level(st)
		var lim: int = int(cfg["move_limit"])
		var sm: Array = cfg["star_moves"]
		if lim <= int(sm[0]):
			bad_limit.append(st)
		if int(sm[1]) < int(sm[0]) or int(sm[1]) > lim:
			bad_stars.append(st)
	_assert(bad_limit.is_empty(), "sınır her bölümde 3 yıldız hedefinden büyük %s" % str(bad_limit))
	_assert(bad_stars.is_empty(), "2 yıldız hedefi 3 yıldız ile sınır arasında %s" % str(bad_stars))

	# Patron bölümleri
	_assert(LG.is_boss_stage(40) and LG.is_boss_stage(50) and LG.is_boss_stage(200), "40, 50, 200 patron bölümü")
	_assert(not LG.is_boss_stage(30) and not LG.is_boss_stage(41), "30 ve 41 patron bölümü değil (ilk hamle sınırıyla çakışmaz)")
	var boss_ok: bool = true
	var boss_full_line: Array = []
	for st in range(40, LG.MAX_STAGE + 1, 10):
		var c1: Dictionary = LG.generate_campaign_level(st)
		var c2: Dictionary = LG.generate_campaign_level(st)
		if not bool(c1["boss"]) or (c1["initial_cells"] as Array).is_empty() or str(c1["initial_cells"]) != str(c2["initial_cells"]):
			boss_ok = false
		# Hiçbir satır/sütunda 2'den az boş aktif hücre kalmaz
		var rows: int = int(c1["rows"])
		var cols: int = int(c1["cols"])
		var mask: Array = c1["active_mask"]
		var filled: Dictionary = {}
		for cell in c1["initial_cells"]:
			filled[Vector2i(int(cell["col"]), int(cell["row"]))] = true
		for r in range(rows):
			var free_n: int = 0
			var act_n: int = 0
			for c in range(cols):
				if bool((mask[r] as Array)[c]):
					act_n += 1
					if not filled.has(Vector2i(c, r)):
						free_n += 1
			if act_n > 0 and free_n < 2:
				boss_full_line.append(st)
		for c in range(cols):
			var free_c: int = 0
			var act_c: int = 0
			for r in range(rows):
				if bool((mask[r] as Array)[c]):
					act_c += 1
					if not filled.has(Vector2i(c, r)):
						free_c += 1
			if act_c > 0 and free_c < 2:
				boss_full_line.append(st)
	_assert(boss_ok, "patron bölümleri dolu başlar ve her açılışta aynıdır")
	_assert(boss_full_line.is_empty(), "patron tahtasında her satır/sütunda en az 2 boş hücre %s" % str(boss_full_line))
	_assert(not bool(LG.generate_campaign_level(31)["boss"]) and (LG.generate_campaign_level(31)["initial_cells"] as Array).is_empty(), "normal bölüm boş başlar")

	# Tahta temizleme hesabı (bit maskeli): satır 0'da 5 taş + yatay 3'lü = tahta boşalır
	var PT = load("res://scripts/PieceTray.gd")
	var occ := PackedInt64Array([31, 0, 0, 0, 0, 0, 0, 0])
	var act := PackedInt64Array([255, 255, 255, 255, 255, 255, 255, 255])
	var trio := PackedInt64Array([7])
	var res: Array = PT._ac_place(occ, act, 255, trio, 5, 0)
	_assert(res.size() == 3 and int(res[1]) == 0 and int(res[2]) == 1, "5 taş + 3'lü: 1 satır, tahta boş")
	_assert(PT._ac_place(occ, act, 255, trio, 3, 0).is_empty(), "dolu hücreye parça konmaz")
	var res2: Array = PT._ac_place(occ, act, 255, trio, 0, 1)
	_assert(int(res2[1]) == 8 and int(res2[2]) == 0, "temizlemeyen hamlede taşlar kalır")
	# Sütun temizleme: sütun 0'da 7 taş + tek taş
	var occ_c := PackedInt64Array([1, 1, 1, 1, 1, 1, 1, 0])
	var res3: Array = PT._ac_place(occ_c, act, 255, PackedInt64Array([1]), 0, 7)
	_assert(int(res3[1]) == 0 and int(res3[2]) == 1, "sütun da temizlenir")

	# Teklif edilen parçalar gerçek GridBoard'da "tahta temizlendi" bonusunu kazandırmalı (8 taş kuralı dahil).
	var two_rows: Array = []
	for c in range(6):
		two_rows.append(Vector2i(c, 0))
		two_rows.append(Vector2i(c, 2))
	var one_row: Array = []
	for c in range(4):
		one_row.append(Vector2i(c, 0))
	for case in [one_row, two_rows]:
		var board = load("res://scripts/GridBoard.gd").new()
		var tray = load("res://scripts/PieceTray.gd").new()
		root.add_child(board)
		root.add_child(tray)
		board.size = Vector2(640, 640)
		board.setup_from_level(LG.generate_normal_endless_level())
		tray.setup_tray(board, 7, 2, false)
		for v in case:
			board.cells[v.y][v.x]["occupied"] = true
		var found: Array = tray.find_all_clear_pieces(load("res://scripts/PieceLibrary.gd").get_all_shapes())
		_assert(not found.is_empty(), "%d taş: temizleyen parça bulunur" % case.size())
		_assert(_real_all_clear(board, found, case), "bulunan parçalar gerçek tahtada bonus kazandırır (%d taş, %d parça)" % [case.size(), found.size()])
		board.queue_free()
		tray.queue_free()

	if _failures.is_empty():
		print("=== ALL ROUND 6 ADVENTURE TESTS PASSED ===")
		quit(0)
	else:
		print("=== FAILURES: %d ===" % _failures.size())
		quit(1)
