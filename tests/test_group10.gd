extends SceneTree
## Grup 10 (adil oynanış ve simülasyon doğruluğu) doğrulama testleri.
## Çalıştırma: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tests/test_group10.gd

var _failures: Array[String] = []
var BoardSim
var LevelGeneratorCls
var all_shapes: Array = []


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


func _cell(occupied: bool, obs: int = 0, hp: int = 1, ice: int = 0, curse: int = 0, skip: bool = false, lightning: bool = false) -> Dictionary:
	return {
		"active": true, "occupied": occupied, "obstacle": obs if occupied else 0,
		"hp": hp if occupied else 0, "max_hp": hp, "ice_layers": ice, "curse_timer": curse, "curse_max": 7,
		"skip_next_tick": skip, "palette_id": "jade" if obs == 0 else "relic_stone", "rune_id": 0,
		"special_rune": false, "lightning": lightning, "pop_t": 1.0, "flash_t": 0.0
	}


## Rastgele (engelli) tahta durumu kurar.
func _random_board(board, rng: RandomNumberGenerator, mask: Array, dynamic: bool, occ_p: float, with_obstacles: bool) -> void:
	var OT = LevelGeneratorCls.ObstacleType
	board.setup_from_level({"rows": 8, "cols": 8, "active_mask": mask, "initial_cells": [], "scoring_mode": "special", "spawn_dynamic": dynamic})
	for r in range(8):
		for c in range(8):
			if not bool(board.cells[r][c]["active"]):
				continue
			if rng.randf() >= occ_p:
				continue
			var roll: float = rng.randf()
			if not with_obstacles or roll < 0.66:
				board.cells[r][c] = _cell(true, 0, 1, 0, 0, false, rng.randf() < 0.04)
			elif roll < 0.76:
				board.cells[r][c] = _cell(true, OT.CRACKED_STONE, rng.randi_range(1, 2))
			elif roll < 0.84:
				board.cells[r][c] = _cell(true, OT.FROZEN_RELIC, 1, rng.randi_range(1, 2))
			else:
				board.cells[r][c] = _cell(true, OT.CURSED_SEAL, 1, 0, rng.randi_range(1, 4), rng.randf() < 0.2)
	# Temizleme fırsatı: iki satırı neredeyse doldur
	for _k in range(2):
		var rr: int = rng.randi_range(0, 7)
		var hole: int = rng.randi_range(0, 7)
		for c in range(8):
			if c != hole and bool(board.cells[rr][c]["active"]) and not bool(board.cells[rr][c]["occupied"]):
				board.cells[rr][c] = _cell(true)
	board._turn_counter = rng.randi_range(0, 20)
	board.fever_moves_left = rng.randi_range(1, 3) if rng.randf() < 0.3 else 0
	board.fever_charge = float(board.fever_moves_left) / 5.0 if board.fever_moves_left > 0 else rng.randf_range(0.5, 0.99)
	board.streak_count = rng.randi_range(0, 4)
	board.combo_paused = board.streak_count > 0 and rng.randf() < 0.25
	board.round_moves = 0
	board._rng.seed = rng.randi()
	board._static_dirty = true


func _piece(sh: Dictionary, specs: Dictionary) -> Dictionary:
	return {
		"id": str(sh["id"]), "tier": 0, "cells": sh["cells"], "width": int(sh["width"]), "height": int(sh["height"]),
		"palette_id": "jade", "rune_id": 0, "special_rune": false, "specs": specs
	}


func _random_specs(rng: RandomNumberGenerator) -> Dictionary:
	var roll: float = rng.randf()
	if roll < 0.12:
		return {"type": "bomb", "value": rng.randi_range(4, 8)}
	if roll < 0.2:
		return {"type": "ice", "value": 2}
	if roll < 0.25:
		return {"type": "lightning"}
	return {}


## Gerçek tahta ile simülasyon durumunu karşılaştırır; ilk farkı döndürür ("" = aynı).
func _diff(board, st: Dictionary) -> String:
	var real: Dictionary = BoardSim.snapshot_from_board(board)
	var occ_r: PackedByteArray = real["occ"]
	var occ_s: PackedByteArray = st["occ"]
	for i in range(occ_r.size()):
		if occ_r[i] != occ_s[i]:
			return "occ@%d" % i
		if occ_r[i] == 0:
			continue
		if real["obs"][i] != st["obs"][i]:
			return "obs@%d %d/%d" % [i, real["obs"][i], st["obs"][i]]
		if real["hp"][i] != maxi(1, st["hp"][i]):
			return "hp@%d" % i
		if real["ice"][i] != st["ice"][i]:
			return "ice@%d" % i
		if real["lightning"][i] != st["lightning"][i]:
			return "lightning@%d" % i
		if int(real["obs"][i]) == LevelGeneratorCls.ObstacleType.CURSED_SEAL:
			if real["curse"][i] != st["curse"][i] or real["skip"][i] != st["skip"][i]:
				return "seal@%d %d/%d" % [i, real["curse"][i], st["curse"][i]]
	if int(real["fever_moves_left"]) != int(st["fever_moves_left"]):
		return "fever_moves_left %d/%d" % [real["fever_moves_left"], st["fever_moves_left"]]
	if absf(float(real["fever_charge"]) - float(st["fever_charge"])) > 0.0001:
		return "fever_charge"
	if int(real["streak"]) != int(st["streak"]) or bool(real["combo_paused"]) != bool(st["combo_paused"]):
		return "streak"
	if int(real["round_moves"]) != int(st["round_moves"]) or int(real["turn_counter"]) != int(st["turn_counter"]):
		return "round/turn"
	if int(real["rng_state"]) != int(st["rng_state"]):
		return "rng_state"
	return ""


func _brute(st: Dictionary, shapes: Array, remaining: Array) -> bool:
	if remaining.is_empty():
		return true
	for k in range(remaining.size()):
		var sh: Dictionary = shapes[remaining[k]]
		var rest: Array = remaining.duplicate()
		rest.remove_at(k)
		for ay in range(8 - int(sh["height"]) + 1):
			for ax in range(8 - int(sh["width"]) + 1):
				if not BoardSim.can_fit(st, sh["cells"], ax, ay):
					continue
				if rest.is_empty():
					return true
				var st2: Dictionary = BoardSim.clone_state(st)
				BoardSim.apply_move(st2, sh["cells"], ax, ay, {})
				if _brute(st2, shapes, rest):
					return true
	return false


func _run() -> void:
	var tm = root.get_node("ThemeManager")
	var an = root.get_node("AnalyticsManager")
	var gs = root.get_node("GameState")
	tm.lang = "tr"
	an.consent_granted = true
	an.has_consent_decision = true
	BoardSim = load("res://scripts/BoardSim.gd")
	LevelGeneratorCls = load("res://scripts/LevelGenerator.gd")
	all_shapes = load("res://scripts/PieceLibrary.gd").get_all_shapes()
	var mask8: Array = LevelGeneratorCls.build_architecture_mask(LevelGeneratorCls.ArchType.CLASSIC_8X8)["mask"]
	var board = load("res://scripts/GridBoard.gd").new()
	board.size = Vector2(640, 640)
	root.add_child(board)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261206

	# =========================================================================
	# 1) Çok hamleli parity: bomba patlaması, dinamik engel, Fever açılması dahil
	# =========================================================================
	var cases: int = 0
	var moves_total: int = 0
	var mismatches: int = 0
	var first_bad: String = ""
	var rng_touched: int = 0
	var n_explode: int = 0
	var n_spawn: int = 0
	var n_fever_on: int = 0
	var n_fever_extra: int = 0
	for case_i in range(420):
		_random_board(board, rng, mask8, case_i % 2 == 0, rng.randf_range(0.3, 0.55), true)
		var st: Dictionary = BoardSim.snapshot_from_board(board)
		cases += 1
		for mv in range(3):
			var sh: Dictionary = all_shapes[rng.randi_range(0, all_shapes.size() - 1)]
			var anchors: Array = []
			for ay in range(8):
				for ax in range(8):
					if board.can_place_piece(sh, Vector2i(ax, ay)):
						anchors.append(Vector2i(ax, ay))
			if anchors.is_empty():
				break
			var a: Vector2i = anchors[rng.randi_range(0, anchors.size() - 1)]
			var specs: Dictionary = _random_specs(rng)
			var rng_before: int = board._rng.state
			var res: Dictionary = BoardSim.apply_move(st, sh["cells"], a.x, a.y, specs)
			if board._rng.state != rng_before:
				rng_touched += 1
			var post: Dictionary = res.get("post", {})
			if not (post.get("tick", {}).get("spread", []) as Array).is_empty() or not (post.get("tick", {}).get("expired", []) as Array).is_empty():
				n_explode += 1
			if not (post.get("spawn", {}) as Dictionary).is_empty():
				n_spawn += 1
			if bool(post.get("fever_activated", false)):
				n_fever_on += 1
			if not (res["fever_extras"] as Array).is_empty():
				n_fever_extra += 1
			board.place_piece(_piece(sh, specs), a)
			moves_total += 1
			var d: String = _diff(board, st)
			if d != "":
				mismatches += 1
				if first_bad == "":
					first_bad = "durum %d hamle %d: %s" % [case_i, mv, d]
				break
	_assert(cases >= 400 and moves_total >= 700, "Parity: %d durum, %d hamle denendi" % [cases, moves_total])
	_assert(mismatches == 0, "Parity: 3 hamlelik dizilerde simülasyon gerçek tahtayla birebir aynı (%d fark%s)" % [mismatches, ": " + first_bad if first_bad != "" else ""])
	_assert(rng_touched == 0, "Parity: simülasyon gerçek oyunun RNG'sini ilerletmedi")
	_assert(n_explode >= 20, "Parity: bomba patlaması kapsandı (%d)" % n_explode)
	_assert(n_spawn >= 20, "Parity: dinamik engel kapsandı (%d)" % n_spawn)
	_assert(n_fever_on >= 10, "Parity: yeni Fever açılması kapsandı (%d)" % n_fever_on)
	_assert(n_fever_extra >= 10, "Parity: Fever ek temizlemeleri kapsandı (%d)" % n_fever_extra)

	# Simülasyonda bulunan sıra gerçek tahtada aynen oynanabiliyor (bombalı/dinamik tahtalarda)
	var tray = load("res://scripts/PieceTray.gd").new()
	root.add_child(tray)
	var replay_total: int = 0
	var replay_fail: int = 0
	for case_i in range(160):
		_random_board(board, rng, mask8, true, rng.randf_range(0.35, 0.6), true)
		var shapes: Array = []
		for _k in range(3):
			var sh2: Dictionary = all_shapes[rng.randi_range(0, all_shapes.size() - 1)].duplicate()
			sh2["specs"] = _random_specs(rng)
			shapes.append(sh2)
		var ev: Dictionary = tray._sim_eval_tray_deep(BoardSim.snapshot_from_board(board), shapes)
		if not bool(ev["solvable"]):
			continue
		replay_total += 1
		for m in ev["moves"]:
			var shm: Dictionary = shapes[int(m["slot"])]
			var r2: Dictionary = board.place_piece(_piece(shm, shm["specs"]), Vector2i(int(m["x"]), int(m["y"])))
			if not bool(r2.get("placed", false)):
				replay_fail += 1
				break
	_assert(replay_total >= 60 and replay_fail == 0, "Çözülebilir denen her set gerçek tahtada aynı sırayla oynandı (%d set, %d hata)" % [replay_total, replay_fail])

	# =========================================================================
	# 2) Tepsi araması: hızlı aramanın kaçırdığı çözümleri derin arama buluyor
	# =========================================================================
	var greedy_miss: int = 0
	var deep_found: int = 0
	var false_pos: int = 0
	var exhausted_wrong: int = 0
	var exhausted_n: int = 0
	var max_ms: float = 0.0
	var deep_cases: int = 0
	var replay_deep_fail: int = 0
	while deep_cases < 500:
		_random_board(board, rng, mask8, false, rng.randf_range(0.5, 0.72), false)
		var shapes2: Array = []
		for _k in range(3):
			shapes2.append(all_shapes[rng.randi_range(0, all_shapes.size() - 1)])
		var snap: Dictionary = BoardSim.snapshot_from_board(board)
		var g: Dictionary = tray._sim_eval_tray(snap, shapes2)
		deep_cases += 1
		var t0: int = Time.get_ticks_usec()
		var dv: Dictionary = tray._sim_eval_tray_deep(snap, shapes2)
		max_ms = maxf(max_ms, float(Time.get_ticks_usec() - t0) / 1000.0)
		var truth: bool = _brute(snap, shapes2, [0, 1, 2])
		if bool(dv["solvable"]) and not truth:
			false_pos += 1
		if not bool(g["solvable"]) and truth:
			greedy_miss += 1
			if bool(dv["solvable"]):
				deep_found += 1
		if str(dv.get("search", "")) == "exhausted":
			exhausted_n += 1
			if truth:
				exhausted_wrong += 1
		if bool(dv["solvable"]) and str(dv.get("search", "")) == "deep":
			for m in dv["moves"]:
				var r3: Dictionary = board.place_piece(_piece(shapes2[int(m["slot"])], {}), Vector2i(int(m["x"]), int(m["y"])))
				if not bool(r3.get("placed", false)):
					replay_deep_fail += 1
					break
	print("INFO: hızlı aramanın kaçırdığı çözülebilir set: %d / %d, derin arama buldu: %d, en uzun derin arama: %.1f ms" % [greedy_miss, deep_cases, deep_found, max_ms])
	_assert(false_pos == 0, "Derin arama: çözümsüz sete asla 'çözülebilir' demedi")
	_assert(greedy_miss >= 5, "Derin arama: testte hızlı aramanın kaçırdığı durumlar var (%d)" % greedy_miss)
	_assert(deep_found * 10 >= greedy_miss * 8, "Derin arama: kaçırılan çözümlerin en az %%80'ini buldu (%d / %d)" % [deep_found, greedy_miss])
	_assert(replay_deep_fail == 0, "Derin aramanın bulduğu sıra gerçek tahtada oynandı")
	_assert(exhausted_wrong == 0, "Derin arama: 'tümü denendi, çözüm yok' dediği %d durumun hepsi gerçekten çözümsüz" % exhausted_n)
	_assert(max_ms < 60.0, "Derin arama: en uzun süre sınırlı (%.1f ms, PC)" % max_ms)

	# Tepsi planlayıcı: hızlı aramayla çözülemeyen sıkışık tahtada çözülebilir set seçiyor
	var plan_cases: int = 0
	var plan_solvable_truth: int = 0
	var plan_chose_solvable: int = 0
	board.scoring_mode = LevelGeneratorCls.MODE_SPECIAL_ENDLESS if "MODE_SPECIAL_ENDLESS" in LevelGeneratorCls else "special"
	tray.grid_board = board
	var pool: Array[Dictionary] = []
	for sh3 in all_shapes:
		pool.append(sh3)
	for _p in range(80):
		_random_board(board, rng, mask8, false, rng.randf_range(0.6, 0.72), false)
		var snap2: Dictionary = BoardSim.snapshot_from_board(board)
		var planned: Array = tray._plan_tray(pool, true)
		plan_cases += 1
		if planned.size() == 3:
			var tr: bool = _brute(snap2, planned, [0, 1, 2])
			if bool(tray.last_plan_solvable):
				plan_solvable_truth += 1 if tr else 0
				plan_chose_solvable += 1
	_assert(plan_chose_solvable == plan_solvable_truth, "Planlayıcı: 'çözülebilir' dediği her set gerçekten çözülebilir (%d / %d)" % [plan_solvable_truth, plan_chose_solvable])
	tray.queue_free()

	# =========================================================================
	# 3) Az hareket: aynı tohum ve aynı hamleler → aynı oyun
	# =========================================================================
	var runs: Array = []
	var cfg: Dictionary = LevelGeneratorCls.generate_special_endless_level()
	for rm in [false, true]:
		tm.reduced_motion = rm
		gs.active_mode = gs.PlayMode.MODE_SPECIAL_ENDLESS
		gs.selected_stage = 0
		root.get_node("BoardSaveManager").clear_saved_run(int(gs.PlayMode.MODE_SPECIAL_ENDLESS), 0)
		var gsc: Control = (load("res://scenes/GameScene.tscn") as PackedScene).instantiate()
		root.add_child(gsc)
		await _frames(3)
		gsc.level_config = cfg.duplicate(true)
		gsc.grid_board.setup_from_level(gsc.level_config)
		gsc.grid_board._rng.seed = 991
		gsc.current_score = 0
		gsc.piece_tray.setup_tray(gsc.grid_board, 4242, int(cfg.get("max_shape_tier", 2)), true)
		var log: Array = []
		for _m in range(90):
			var done: bool = false
			for si in range(3):
				var pc: Dictionary = gsc.piece_tray.slots[si]
				if pc.is_empty():
					continue
				for ay in range(8):
					for ax in range(8):
						if not done and gsc.grid_board.can_place_piece(pc, Vector2i(ax, ay)):
							gsc.piece_tray.place_slot_at(si, Vector2i(ax, ay))
							done = true
				if done:
					break
			if not done:
				break
			await process_frame
			log.append([gsc.current_score, gsc.grid_board.fever_moves_left, gsc.grid_board.streak_count, str(gsc.grid_board.export_occupied_cells()).hash()])
		runs.append({"log": log, "score": gsc.current_score, "tray": str(gsc.piece_tray.slots).hash()})
		gsc.session_ended = true
		gsc.queue_free()
		await _frames(3)
	tm.reduced_motion = false
	var log_a: Array = runs[0]["log"]
	var log_b: Array = runs[1]["log"]
	var first_div: int = -1
	for i in range(mini(log_a.size(), log_b.size())):
		if log_a[i] != log_b[i]:
			first_div = i
			break
	_assert(log_a.size() >= 20, "Az hareket: test yeterince uzun oynandı (%d hamle, skor %d)" % [log_a.size(), int(runs[0]["score"])])
	_assert(log_a.size() == log_b.size() and first_div == -1, "Az hareket açık/kapalı: her hamlede skor, Fever, seri ve tahta aynı (ilk fark: %d)" % first_div)
	_assert(int(runs[0]["score"]) == int(runs[1]["score"]) and runs[0]["tray"] == runs[1]["tray"], "Az hareket açık/kapalı: son skor ve tepsi aynı")

	board.queue_free()
	await _frames(2)
	print("\n=== GRUP 10: %d hata ===" % _failures.size())
	quit(1 if _failures.size() > 0 else 0)
