extends SceneTree
## Grup 12b (bloklar: engelsiz modlar, yeni Macera hedefleri, mücevherler, parça havuzu) doğrulama testleri.
## Çalıştırma: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_group12b.gd

var _failures: Array[String] = []
var LG
var PL
var BS


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _initialize() -> void:
	LG = load("res://scripts/LevelGenerator.gd")
	PL = load("res://scripts/PieceLibrary.gd")
	BS = load("res://scripts/BlockSpawner.gd")
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _has_obstacle(cells: Array) -> bool:
	for c in cells:
		if int((c as Dictionary).get("obstacle", 0)) != LG.ObstacleType.NONE:
			return true
	return false


func _run() -> void:
	var gs = root.get_node("GameState")

	# =========================================================================
	# 1) Parça havuzu: merdiven ve çapraz parçalar yok, garip parçalar seyrek, bej renk yok
	# =========================================================================
	var ids: Array = []
	for sh in PL.get_all_shapes():
		ids.append(str(sh["id"]))
	var removed_ok: bool = true
	for bad in ["steps_5", "diag_2_a", "diag_2_b", "diag_3_a", "diag_3_b"]:
		if ids.has(bad):
			removed_ok = false
	_assert(removed_ok, "Parçalar: merdiven ve çapraz parçalar havuzda yok")
	var rare_ok: bool = true
	for sid in ["plus_5", "u_up", "u_down", "big_t"]:
		if int(PL.get_shape_by_id(sid).get("weight", 99)) > 2:
			rare_ok = false
	_assert(rare_ok, "Parçalar: artı, U ve büyük T seyrek (ağırlık 2)")
	_assert(not PL.PALETTE_ORDER.has("relic_stone") and PL.PALETTE_ORDER.has("coral"), "Renkler: bej taş rengi çıktı, turuncu (Mercan) geldi")
	_assert(PL.PALETTES.has("relic_stone"), "Renkler: eski kayıtlar için taş paleti duruyor")

	# =========================================================================
	# 2) Macera: 200 bölümün hiçbirinde engel yok, her bölümün en az bir hedefi var
	# =========================================================================
	var kinds: Dictionary = {}
	var all_clean: bool = true
	var all_have_goal: bool = true
	var mixed_after_40: int = 0
	var bad_stage: int = -1
	for st in range(1, LG.MAX_STAGE + 1):
		var cfg: Dictionary = LG.generate_campaign_level(st)
		if _has_obstacle(cfg.get("initial_cells", [])) or int(cfg.get("target_obstacles", 0)) != 0 or bool(cfg.get("spawn_dynamic", false)):
			all_clean = false
			bad_stage = st
		var tsum: int = int(cfg.get("target_score", 0)) + int(cfg.get("target_lines", 0)) + int(cfg.get("target_gems", 0))
		if tsum <= 0:
			all_have_goal = false
			bad_stage = st
		var k: String = str(cfg.get("goal_kind", ""))
		kinds[k] = int(kinds.get(k, 0)) + 1
		if st >= 40 and k.contains("_"):
			mixed_after_40 += 1
		if int(cfg.get("target_gems", 0)) > 0 and float(cfg.get("gem_rate", 0.0)) <= 0.0:
			all_have_goal = false
			bad_stage = st
		var sm: Array = cfg.get("star_moves", [])
		if sm.size() != 2 or int(sm[0]) < 8 or int(sm[1]) <= int(sm[0]):
			all_have_goal = false
			bad_stage = st
	_assert(all_clean, "Macera: 200 bölümde engel yok (sorunlu: %d)" % bad_stage)
	_assert(all_have_goal, "Macera: her bölümün hedefi ve yıldız hamlesi var (sorunlu: %d)" % bad_stage)
	_assert(kinds.has("score") and kinds.has("lines") and kinds.has("gems"), "Macera: puan, satır ve mücevher hedefli bölümler var %s" % str(kinds))
	_assert(mixed_after_40 >= 50, "Macera: 40'tan sonra karışık hedefli bölümler var (%d)" % mixed_after_40)
	# Öğretici 3-5 yeni hedefleri öğretir
	var t3: Dictionary = LG.generate_campaign_level(3)
	var t4: Dictionary = LG.generate_campaign_level(4)
	var t5: Dictionary = LG.generate_campaign_level(5)
	_assert(int(t3["target_gems"]) > 0 and int(t4["target_lines"]) > 0 and int(t5["target_gems"]) > 0 and int(t5["target_score"]) > 0, "Öğretici: 3 mücevher, 4 satır, 5 çift hedef öğretir")
	# Hedefler ilerledikçe büyür
	var g20: Dictionary = LG.goals_for_stage(20)
	var g200: Dictionary = LG.goals_for_stage(198)
	_assert(LG.estimate_par_moves(g200) > LG.estimate_par_moves(g20), "Macera: son bölümler ilk bölümlerden uzun")

	# =========================================================================
	# 3) Günlük ve Özel Sonsuz: engel yok, dinamik engel yok
	# =========================================================================
	var daily_ok: bool = true
	var daily_two_goals: bool = true
	for d in range(1, 61):
		var dl: Dictionary = LG.generate_daily_level({"year": 2026, "month": 1 + (d / 28) % 12, "day": 1 + d % 28})
		if _has_obstacle(dl.get("initial_cells", [])) or int(dl.get("target_obstacles", 0)) != 0:
			daily_ok = false
		var n_goals: int = (1 if int(dl["target_score"]) > 0 else 0) + (1 if int(dl["target_lines"]) > 0 else 0) + (1 if int(dl["target_gems"]) > 0 else 0)
		if n_goals != 2:
			daily_two_goals = false
	_assert(daily_ok, "Günlük: 60 günün hiçbirinde engel yok")
	_assert(daily_two_goals, "Günlük: her gün iki hedefli")
	var sp_ok: bool = true
	var archs: Dictionary = {}
	for _i in range(40):
		var sp: Dictionary = LG.generate_special_endless_level()
		if _has_obstacle(sp.get("initial_cells", [])) or bool(sp.get("spawn_dynamic", true)):
			sp_ok = false
		archs[int(sp["arch"])] = true
		for c in sp.get("initial_cells", []):
			var mask_row: Array = sp["active_mask"][int(c["row"])]
			if not bool(mask_row[int(c["col"])]):
				sp_ok = false
	_assert(sp_ok, "Özel Sonsuz: engel ve dinamik engel yok, rün taşları aktif hücrede")
	_assert(archs.size() >= 3, "Özel Sonsuz: farklı tahta şekilleri geliyor (%d)" % archs.size())
	var sp_fixed: Dictionary = LG.generate_special_endless_level(LG.ArchType.GRAND_9X9)
	_assert(int(sp_fixed["arch"]) == LG.ArchType.GRAND_9X9 and int(sp_fixed["rows"]) == 9, "Özel Sonsuz: devam ederken aynı tahta şekli kullanılabiliyor")

	# =========================================================================
	# 4) Tepsi: Özel modda buzlu/bombalı parça gelmez; mücevher hedefinde mücevherli parça gelir
	# =========================================================================
	var board = load("res://scripts/GridBoard.gd").new()
	var tray = load("res://scripts/PieceTray.gd").new()
	root.add_child(board)
	root.add_child(tray)
	board.size = Vector2(640, 640)
	board.setup_from_level(LG.generate_special_endless_level(LG.ArchType.CLASSIC_8X8))
	tray.setup_tray(board, 4242, 2, true)
	var bad_spec: bool = false
	for _i in range(150):
		tray.refill_tray()
		for s in tray.slots:
			var t: String = str((s as Dictionary).get("specs", {}).get("type", ""))
			if t == "ice" or t == "bomb":
				bad_spec = true
	_assert(not bad_spec, "Tepsi: Özel Sonsuz'da 150 tepside buzlu/bombalı parça yok")

	var gem_cfg: Dictionary = LG.generate_campaign_level(8)
	gem_cfg["gem_rate"] = 1.0
	board.setup_from_level(gem_cfg)
	tray.setup_tray(board, 777, 1, false)
	var gem_ok: bool = true
	for s in tray.slots:
		var gi: int = int((s as Dictionary).get("gem", -1))
		if gi < 0 or gi >= ((s as Dictionary)["cells"] as Array).size():
			gem_ok = false
	_assert(gem_ok, "Mücevher: mücevher hedefli bölümde parçalar mücevher taşıyor")
	board.setup_from_level(LG.generate_campaign_level(9))
	tray.setup_tray(board, 777, 1, false)
	var no_gem: bool = true
	for s in tray.slots:
		if int((s as Dictionary).get("gem", -1)) >= 0:
			no_gem = false
	_assert(no_gem, "Mücevher: mücevher hedefi olmayan bölümde mücevher yok")

	# =========================================================================
	# 5) Mücevher toplama: mücevherli taşın satırı temizlenince sayılır, kayıtta korunur
	# =========================================================================
	board.setup_from_level(LG.generate_normal_endless_level())
	for c in range(6):
		board.cells[7][c]["occupied"] = true
		board.cells[7][c]["palette_id"] = "jade"
	var duo: Dictionary = PL.create_piece_instance(PL.get_shape_by_id("duo_h"), RandomNumberGenerator.new())
	duo["gem"] = 1
	# Önce mücevherli parçayı temizlemeden koy, kayıt/yükleme
	var dup: Dictionary = duo.duplicate(true)
	var s0: Dictionary = board.place_piece(dup, Vector2i(0, 0))
	_assert(int(s0.get("gems_collected", -1)) == 0 and bool(board.cells[0][1].get("gem", false)), "Mücevher: konan taşın hücresinde mücevher var, temizlenmeden sayılmaz")
	var exported: Array = board.export_occupied_cells()
	board.import_occupied_cells(exported)
	_assert(bool(board.cells[0][1].get("gem", false)) and not bool(board.cells[0][0].get("gem", false)), "Mücevher: kayıt/yüklemede mücevher korunuyor")
	var s1: Dictionary = board.place_piece(duo, Vector2i(6, 7))
	_assert(int(s1.get("lines_cleared", 0)) == 1 and int(s1.get("gems_collected", 0)) == 1, "Mücevher: satır temizlenince 1 mücevher toplandı")
	# Çekiçle kırılan mücevher de sayılır
	var hammer_sum: Array = [{}]
	board.booster_executed.connect(func(_id: String, sm: Dictionary) -> void: hammer_sum[0] = sm)
	board.use_hammer_at(0, 1)
	_assert(int((hammer_sum[0] as Dictionary).get("gems_collected", 0)) == 1, "Mücevher: çekiçle alınan mücevher de sayılır")
	# Tepsi kaydı mücevheri korur
	tray.setup_tray(board, 99, 1, false)
	tray.slots[0]["gem"] = 0
	var saved_tray: Array = tray.export_tray_slots()
	tray.import_tray_slots(saved_tray)
	_assert(int(tray.slots[0].get("gem", -1)) == 0, "Mücevher: tepsi kaydında mücevher korunuyor")
	board.queue_free()
	tray.queue_free()
	await _frames(2)

	# =========================================================================
	# 6) Oyun ekranı: hedefler birlikte sayılır, yarım oyun kaydı hedef ilerlemesini korur
	# =========================================================================
	gs.active_mode = gs.PlayMode.CAMPAIGN
	gs.selected_stage = 30
	gs.unlocked_stage = maxi(gs.unlocked_stage, 30)
	var g: Control = (load("res://scenes/GameScene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await _frames(3)
	_assert(g.target_lines > 0 and g.target_gems > 0 and g.target_score == 0, "Oyun: bölüm 30 satır + mücevher hedefli")
	g.lines_done = g.target_lines
	_assert(not g.goals_met(), "Oyun: tek hedef tamamken bölüm bitmez")
	g.gems_collected = g.target_gems
	_assert(g.goals_met(), "Oyun: iki hedef tamamken bölüm biter")
	_assert(" · ".join(g._goal_parts()).contains("%d/%d" % [g.target_lines, g.target_lines]), "Oyun: hedef yazısında satır ilerlemesi görünüyor")
	g.lines_done = 3
	g.gems_collected = 2
	g.save_current_progress()
	root.get_node("BoardSaveManager")._save_now()
	g.session_ended = true
	g.queue_free()
	await _frames(2)
	var g2: Control = (load("res://scenes/GameScene.tscn") as PackedScene).instantiate()
	root.add_child(g2)
	await _frames(3)
	_assert(g2.lines_done == 3 and g2.gems_collected == 2, "Kayıt: devam edince satır ve mücevher ilerlemesi geri geldi")
	g2.session_ended = true
	root.get_node("BoardSaveManager").clear_saved_run(int(gs.PlayMode.CAMPAIGN), 30)
	g2.queue_free()
	await _frames(2)

	# Özel Sonsuz: devam edince aynı tahta şekli
	gs.active_mode = gs.PlayMode.MODE_SPECIAL_ENDLESS
	gs.selected_stage = 0
	gs.endless_tutorial_done = true
	var g3: Control = (load("res://scenes/GameScene.tscn") as PackedScene).instantiate()
	root.add_child(g3)
	await _frames(3)
	var arch3: int = int(g3.level_config["arch"])
	var rows3: int = g3.grid_board.rows
	g3.save_current_progress()
	root.get_node("BoardSaveManager")._save_now()
	g3.session_ended = true
	g3.queue_free()
	await _frames(2)
	var same: bool = true
	for _k in range(3):
		var g4: Control = (load("res://scenes/GameScene.tscn") as PackedScene).instantiate()
		root.add_child(g4)
		await _frames(3)
		if int(g4.level_config["arch"]) != arch3 or g4.grid_board.rows != rows3:
			same = false
		g4.session_ended = true
		g4.queue_free()
		await _frames(2)
	_assert(same, "Kayıt: Özel Sonsuz'a devam edince tahta şekli aynı kaldı")
	root.get_node("BoardSaveManager").clear_saved_run(int(gs.PlayMode.MODE_SPECIAL_ENDLESS), 0)

	# =========================================================================
	# 7) Tahta temizleme bonusu: boş Sekizgen tahtada tek 1x4 parça bedava bonus vermez
	# =========================================================================
	var oct_cfg: Dictionary = LG.generate_campaign_level(15)
	_assert(int(oct_cfg["arch"]) == LG.ArchType.OCTAGON_SANCTUM, "Tahta temizleme: bölüm 15 Sekizgen")
	var bd2 = load("res://scripts/GridBoard.gd").new()
	root.add_child(bd2)
	bd2.size = Vector2(640, 640)
	bd2.setup_from_level(oct_cfg)
	var q: Dictionary = PL.create_piece_instance(PL.get_shape_by_id("quad_h"), RandomNumberGenerator.new())
	var sq: Dictionary = bd2.place_piece(q, Vector2i(2, 0))
	_assert(int(sq.get("lines_cleared", 0)) == 1 and int(sq.get("occupied_count", -1)) == 0 and not bool(sq.get("all_clear", true)), "Tahta temizleme: 4 taşlık kenar satırı bonus vermiyor")
	var fin: Dictionary = bd2.get_combo_finisher_shapes(PL.get_all_shapes())
	_assert((fin["all_clear"] as Array).is_empty(), "Tahta temizleme: boş tahtada 'tahtayı temizler' diye parça önerilmiyor")
	_assert(bd2.is_real_all_clear(2, 16, 0) and not bd2.is_real_all_clear(1, 4, 0), "Tahta temizleme: 10+ taş temizlenince bonus geçerli")
	bd2.queue_free()

	await _frames(2)
	print("\n=== GRUP 12b: %d hata ===" % _failures.size())
	quit(1 if _failures.size() > 0 else 0)
