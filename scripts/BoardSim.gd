extends RefCounted
## Saf (görsel efekt içermeyen) tahta temizleme ve yerleştirme simülatörü.
## Kullanım: const BoardSim := preload("res://scripts/BoardSim.gd")
## Hem GridBoard (gerçek oyun) hem PieceTray (tepsi planlayıcı) aynı kuralları kullanır:
## - Satır + sütun kesişimleri tek bir kümede birleştirilir (kesişimdeki engel 1 kez hasar alır).
## - Yıldırım (+) bloğu bulunduğu tüm satır ve sütunu tek geçişte temizler.
## - Buzlu blok (FROZEN_RELIC) ice_layers > 1 iken 1 katman kaybeder, <= 1 iken kırılır.
## - Çatlak taş (CRACKED_STONE) doğrudan veya komşu temizlemeyle hamlede en fazla 1 hasar alır.
## - Fever aktifken satır temizlendiğinde en fazla 2 normal blok deterministik sırayla ek temizlenir.
## Hamle sonrası aşama (post_move) da ortaktır:
## - Kombo serisi ve Fever dolumu/açılması (GridBoard.place_piece ile aynı sıra).
## - Bomba (Lanetli Mühür) sayacı: süresi dolan bomba komşu boş hücreye 1-HP taş yayar.
## - Özel Sonsuz'da her 4 hamlede bir dinamik engel.
## Bomba ve dinamik engel tahtanın RNG'sini kullanır. Simülasyon RNG'nin KOPYASIYLA
## (rng_seed/rng_state) çalışır, gerçek oyunun RNG'sini ilerletmez.


static func snapshot_from_board(board) -> Dictionary:
	var R: int = board.rows
	var C: int = board.cols
	var n: int = R * C
	var act := PackedByteArray()
	var occ := PackedByteArray()
	var obs := PackedByteArray()
	var hp := PackedByteArray()
	var ice := PackedByteArray()
	var lightning := PackedByteArray()
	act.resize(n)
	occ.resize(n)
	obs.resize(n)
	hp.resize(n)
	ice.resize(n)
	lightning.resize(n)
	var curse := PackedInt32Array()
	var skip := PackedByteArray()
	curse.resize(n)
	skip.resize(n)
	for r in range(R):
		var row_off: int = r * C
		for c in range(C):
			var idx: int = row_off + c
			var cell: Dictionary = board.cells[r][c]
			act[idx] = 1 if bool(cell["active"]) else 0
			var is_occ: bool = bool(cell["occupied"])
			occ[idx] = 1 if is_occ else 0
			if is_occ:
				obs[idx] = int(cell.get("obstacle", 0))
				hp[idx] = maxi(1, int(cell.get("hp", 1)))
				ice[idx] = maxi(0, int(cell.get("ice_layers", 0)))
				lightning[idx] = 1 if bool(cell.get("lightning", false)) else 0
				curse[idx] = int(cell.get("curse_timer", 0))
				skip[idx] = 1 if bool(cell.get("skip_next_tick", false)) else 0
	var rng_obj: RandomNumberGenerator = board.get("_rng")
	return {
		"R": R,
		"C": C,
		"act": act,
		"occ": occ,
		"obs": obs,
		"hp": hp,
		"ice": ice,
		"lightning": lightning,
		"fever_moves_left": board.fever_moves_left,
		"curse": curse,
		"skip": skip,
		# Hamle sonrası aşama için tahta durumu
		"post_move": true,
		"turn_counter": int(board.get("_turn_counter")),
		"spawn_dynamic": bool(board.get("spawn_dynamic_endless")),
		"rng_seed": rng_obj.seed if rng_obj != null else 0,
		"rng_state": rng_obj.state if rng_obj != null else 0,
		"fever_charge": float(board.get("fever_charge")),
		"fever_per_line": float(AnalyticsManager.ab_value("fever_charge", 0.15)) if AnalyticsManager != null else 0.15,
		"streak": int(board.get("streak_count")),
		"combo_paused": bool(board.get("combo_paused")),
		"round_moves": int(board.get("round_moves")),
	}


static func clone_state(b: Dictionary) -> Dictionary:
	return {
		"R": b["R"],
		"C": b["C"],
		"act": b["act"], # değişmez maske
		"occ": (b["occ"] as PackedByteArray).duplicate(),
		"obs": (b["obs"] as PackedByteArray).duplicate(),
		"hp": (b["hp"] as PackedByteArray).duplicate(),
		"ice": (b["ice"] as PackedByteArray).duplicate(),
		"lightning": (b["lightning"] as PackedByteArray).duplicate(),
		"fever_moves_left": int(b.get("fever_moves_left", 0)),
		"curse": (b["curse"] as PackedInt32Array).duplicate() if b.has("curse") else PackedInt32Array(),
		"skip": (b["skip"] as PackedByteArray).duplicate() if b.has("skip") else PackedByteArray(),
		"post_move": bool(b.get("post_move", false)),
		"turn_counter": int(b.get("turn_counter", 0)),
		"spawn_dynamic": bool(b.get("spawn_dynamic", false)),
		"rng_seed": int(b.get("rng_seed", 0)),
		"rng_state": int(b.get("rng_state", 0)),
		"fever_charge": float(b.get("fever_charge", 0.0)),
		"fever_per_line": float(b.get("fever_per_line", 0.15)),
		"streak": int(b.get("streak", 0)),
		"combo_paused": bool(b.get("combo_paused", false)),
		"round_moves": int(b.get("round_moves", 0)),
	}


static func can_fit(b: Dictionary, sh_cells: Array, ax: int, ay: int) -> bool:
	var R: int = b["R"]
	var C: int = b["C"]
	var act: PackedByteArray = b["act"]
	var occ: PackedByteArray = b["occ"]
	for off in sh_cells:
		var v: Vector2i = off
		var cx: int = ax + v.x
		var cy: int = ay + v.y
		if cx < 0 or cx >= C or cy < 0 or cy >= R:
			return false
		var idx: int = cy * C + cx
		if act[idx] == 0 or occ[idx] == 1:
			return false
	return true


## Parçayı state içine yerleştirir ve resolve_clears() ile temizleme kurallarını uygular.
static func apply_move(
	state: Dictionary,
	sh_cells: Array,
	ax: int,
	ay: int,
	specs: Dictionary = {}
) -> Dictionary:
	var C: int = state["C"]
	var occ: PackedByteArray = state["occ"]
	var obs: PackedByteArray = state["obs"]
	var hp: PackedByteArray = state["hp"]
	var ice: PackedByteArray = state["ice"]
	var lightning: PackedByteArray = state["lightning"]
	var has_curse: bool = state.has("curse") and (state["curse"] as PackedInt32Array).size() == occ.size()
	var curse: PackedInt32Array = state["curse"] if has_curse else PackedInt32Array()
	var skip: PackedByteArray = state["skip"] if has_curse else PackedByteArray()
	state["turn_counter"] = int(state.get("turn_counter", 0)) + 1

	var idx_in_piece: int = 0
	for off in sh_cells:
		var v: Vector2i = off
		var p_idx: int = (ay + v.y) * C + (ax + v.x)
		var obs_t: int = LevelGenerator.ObstacleType.NONE
		var ice_val: int = 0
		var is_lightning: bool = false
		var bomb_val: int = 0
		if idx_in_piece == 0 and not specs.is_empty():
			var spec_type: String = str(specs.get("type", ""))
			if spec_type == "ice":
				obs_t = LevelGenerator.ObstacleType.FROZEN_RELIC
				ice_val = maxi(1, int(specs.get("value", 2)))
			elif spec_type == "bomb":
				obs_t = LevelGenerator.ObstacleType.CURSED_SEAL
				bomb_val = maxi(4, int(specs.get("value", 8)))
			elif spec_type == "lightning":
				is_lightning = true
		occ[p_idx] = 1
		obs[p_idx] = obs_t
		hp[p_idx] = 1
		ice[p_idx] = ice_val
		lightning[p_idx] = 1 if is_lightning else 0
		if has_curse:
			curse[p_idx] = bomb_val
			skip[p_idx] = 1 if bomb_val > 0 else 0  # bomba ilk tur koruması
		idx_in_piece += 1

	state["occ"] = occ
	state["obs"] = obs
	state["hp"] = hp
	state["ice"] = ice
	state["lightning"] = lightning
	if has_curse:
		state["curse"] = curse
		state["skip"] = skip
	var res: Dictionary = resolve_clears(state)
	if bool(state.get("post_move", false)) and has_curse:
		res["post"] = post_move(state, res)
	return res


## Hamle sonrası aşama (temizlemeden sonra): seri + Fever dolumu, bomba sayacı, dinamik engel.
## GridBoard.place_piece ile aynı sırada ve aynı RNG çağrı sırasıyla çalışır.
static func post_move(state: Dictionary, res: Dictionary) -> Dictionary:
	var lines_count: int = int(res["lines_count"])
	# Kombo serisi (GridBoard.place_piece ile aynı)
	var streak: int = int(state.get("streak", 0))
	var paused: bool = bool(state.get("combo_paused", false))
	var round_moves: int = int(state.get("round_moves", 0))
	if lines_count > 0:
		paused = false
		streak += 1
	elif paused and round_moves == 0:
		paused = false
		streak = 0
	state["streak"] = streak
	state["combo_paused"] = paused
	state["round_moves"] = round_moves + 1
	# Fever dolumu / açılması
	var fever_activated: bool = false
	if bool(res["was_fever"]):
		state["fever_charge"] = float(state["fever_moves_left"]) / 5.0
	elif lines_count > 0:
		var per_line: float = float(state.get("fever_per_line", 0.15))
		var ch: float = minf(1.0, float(state.get("fever_charge", 0.0)) + per_line * float(lines_count) + (per_line * 0.4 if streak >= 2 else 0.0))
		state["fever_charge"] = ch
		if ch >= 1.0:
			state["fever_moves_left"] = 5
			fever_activated = true
	# Bomba sayacı ve dinamik engel: RNG kopyasıyla
	var tick: Dictionary = tick_seals(state, func() -> RandomNumberGenerator:
		return _state_rng(state)
	)
	var spawn: Dictionary = {}
	if bool(state.get("spawn_dynamic", false)) and int(state.get("turn_counter", 0)) % 4 == 0:
		spawn = spawn_dynamic(state, _state_rng(state))
	_store_rng(state)
	return {"tick": tick, "spawn": spawn, "fever_activated": fever_activated}


## Simülasyon durumundaki RNG kopyası (ilk kullanımda kurulur, hamleler arasında sürer).
static func _state_rng(state: Dictionary) -> RandomNumberGenerator:
	if state.has("_rng_obj"):
		return state["_rng_obj"]
	var r := RandomNumberGenerator.new()
	r.seed = int(state.get("rng_seed", 0))
	r.state = int(state.get("rng_state", 0))
	state["_rng_obj"] = r
	return r


static func _store_rng(state: Dictionary) -> void:
	if state.has("_rng_obj"):
		var r: RandomNumberGenerator = state["_rng_obj"]
		state["rng_state"] = r.state
		state.erase("_rng_obj")


## Bomba (Lanetli Mühür) sayacını bir hamle ilerletir. get_rng yalnızca bir bomba
## patladığında çağrılır (RNG gereksiz yere oluşturulmaz / ilerletilmez).
## Döndürür: {"spread": [Vector2i], "expired": [Vector2i], "danger": [Vector2i], "min_danger": int}
static func tick_seals(state: Dictionary, get_rng: Callable) -> Dictionary:
	var R: int = state["R"]
	var C: int = state["C"]
	var act: PackedByteArray = state["act"]
	var occ: PackedByteArray = state["occ"]
	var obs: PackedByteArray = state["obs"]
	var hp: PackedByteArray = state["hp"]
	var ice: PackedByteArray = state["ice"]
	var lightning: PackedByteArray = state["lightning"]
	var curse: PackedInt32Array = state["curse"]
	var skip: PackedByteArray = state["skip"]
	var seals: Array[Vector2i] = []
	var empty_total: int = 0
	for r in range(R):
		for c in range(C):
			var idx: int = r * C + c
			if act[idx] == 0:
				continue
			if occ[idx] == 0:
				empty_total += 1
			elif obs[idx] == LevelGenerator.ObstacleType.CURSED_SEAL:
				seals.append(Vector2i(c, r))
	var spread: Array[Vector2i] = []
	var expired: Array[Vector2i] = []
	var danger: Array[Vector2i] = []
	var min_danger: int = 99
	for sp in seals:
		var idx: int = sp.y * C + sp.x
		if occ[idx] == 0 or obs[idx] != LevelGenerator.ObstacleType.CURSED_SEAL:
			continue
		if skip[idx] == 1:
			skip[idx] = 0
			continue
		var cur_t: int = curse[idx] - 1
		if cur_t <= 0:
			if empty_total >= 2:
				var nbs: Array[Vector2i] = []
				for d in SEAL_DIRS:
					var nb: Vector2i = sp + d
					if nb.x >= 0 and nb.x < C and nb.y >= 0 and nb.y < R:
						var nidx: int = nb.y * C + nb.x
						if act[nidx] == 1 and occ[nidx] == 0:
							nbs.append(nb)
				if not nbs.is_empty():
					var rng: RandomNumberGenerator = get_rng.call()
					var target: Vector2i = nbs[rng.randi_range(0, nbs.size() - 1)]
					var tidx: int = target.y * C + target.x
					occ[tidx] = 1
					obs[tidx] = LevelGenerator.ObstacleType.CRACKED_STONE
					hp[tidx] = 1
					ice[tidx] = 0
					lightning[tidx] = 0
					curse[tidx] = 0
					skip[tidx] = 0
					empty_total -= 1
					spread.append(target)
			# Bomba bir kez yaydıktan sonra 1-HP çatlak taşa dönüşür
			obs[idx] = LevelGenerator.ObstacleType.CRACKED_STONE
			hp[idx] = 1
			curse[idx] = 0
			expired.append(sp)
		else:
			curse[idx] = cur_t
			if cur_t <= 3:
				danger.append(sp)
				min_danger = mini(min_danger, cur_t)
	state["occ"] = occ
	state["obs"] = obs
	state["hp"] = hp
	state["ice"] = ice
	state["lightning"] = lightning
	state["curse"] = curse
	state["skip"] = skip
	return {"spread": spread, "expired": expired, "danger": danger, "min_danger": min_danger}


const SEAL_DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)
]


## Özel Sonsuz dinamik engeli. Boş hücre 12'den azsa hiçbir şey yapmaz (RNG ilerlemez).
## Döndürür: {} ya da {"pos", "kind" ("rune"|"stone"|"ice"|"seal"), "hp", "pal_idx", "rune_id"}
static func spawn_dynamic(state: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var R: int = state["R"]
	var C: int = state["C"]
	var act: PackedByteArray = state["act"]
	var occ: PackedByteArray = state["occ"]
	var obs: PackedByteArray = state["obs"]
	var empties: Array[Vector2i] = []
	var bombs: int = 0
	for r in range(R):
		for c in range(C):
			var idx: int = r * C + c
			if act[idx] == 1 and occ[idx] == 0:
				empties.append(Vector2i(c, r))
			elif occ[idx] == 1 and obs[idx] == LevelGenerator.ObstacleType.CURSED_SEAL:
				bombs += 1
	if empties.size() < 12:
		return {}
	var pick: Vector2i = empties[rng.randi_range(0, empties.size() - 1)]
	var roll: float = rng.randf()
	var pal_idx: int = rng.randi_range(0, PieceLibrary.PALETTE_ORDER.size() - 1)
	var rune_id: int = rng.randi_range(0, 5)
	var kind: String = "rune"
	var hp_v: int = 1
	if roll < 0.34:
		kind = "rune"
	elif roll < 0.62:
		kind = "stone"
		hp_v = 1 if rng.randf() < 0.6 else 2
	elif roll < 0.84 or bombs >= 2:
		kind = "ice"
	else:
		kind = "seal"
	var idx2: int = pick.y * C + pick.x
	var hp: PackedByteArray = state["hp"]
	var ice: PackedByteArray = state["ice"]
	var lightning: PackedByteArray = state["lightning"]
	var curse: PackedInt32Array = state["curse"]
	var skip: PackedByteArray = state["skip"]
	occ[idx2] = 1
	lightning[idx2] = 0
	ice[idx2] = 2 if kind == "ice" else 0
	hp[idx2] = hp_v
	curse[idx2] = 7 if kind == "seal" else 0
	skip[idx2] = 1 if kind == "seal" else 0
	match kind:
		"rune":
			obs[idx2] = LevelGenerator.ObstacleType.NONE
		"stone":
			obs[idx2] = LevelGenerator.ObstacleType.CRACKED_STONE
		"ice":
			obs[idx2] = LevelGenerator.ObstacleType.FROZEN_RELIC
		"seal":
			obs[idx2] = LevelGenerator.ObstacleType.CURSED_SEAL
	state["occ"] = occ
	state["obs"] = obs
	state["hp"] = hp
	state["ice"] = ice
	state["lightning"] = lightning
	state["curse"] = curse
	state["skip"] = skip
	return {"pos": pick, "kind": kind, "hp": hp_v, "pal_idx": pal_idx, "rune_id": rune_id}


## Tahta üzerindeki tamamlanmış satır/sütun temizlemelerini, yıldırım (+) patlamalarını,
## engel hasarlarını, çatlak taş komşu hasarını ve Fever ek temizlemelerini uygular.
## Hem GridBoard.place_piece hem PieceTray simülatörü doğrudan bu fonksiyonu çağırır.
static func resolve_clears(state: Dictionary) -> Dictionary:
	var R: int = state["R"]
	var C: int = state["C"]
	var act: PackedByteArray = state["act"]
	var occ: PackedByteArray = state["occ"]
	var obs: PackedByteArray = state["obs"]
	var hp: PackedByteArray = state["hp"]
	var ice: PackedByteArray = state["ice"]
	var lightning: PackedByteArray = state["lightning"]

	var full_rows: Array[int] = []
	for r in range(R):
		var row_off: int = r * C
		var active_cnt: int = 0
		var all_occ: bool = true
		for c in range(C):
			var idx: int = row_off + c
			if act[idx] == 0:
				continue
			active_cnt += 1
			if occ[idx] == 0:
				all_occ = false
				break
		if active_cnt > 0 and all_occ:
			full_rows.append(r)

	var full_cols: Array[int] = []
	for c in range(C):
		var active_cnt: int = 0
		var all_occ: bool = true
		for r in range(R):
			var idx: int = r * C + c
			if act[idx] == 0:
				continue
			active_cnt += 1
			if occ[idx] == 0:
				all_occ = false
				break
		if active_cnt > 0 and all_occ:
			full_cols.append(c)

	var lines_count: int = full_rows.size() + full_cols.size()
	var lightning_hits: Array[Vector2i] = []
	var cleared_cells: Array[Vector2i] = []
	var damaged_cells: Array[Vector2i] = []
	var neighbor_cleared: Array[Vector2i] = []
	var neighbor_damaged: Array[Vector2i] = []
	var fever_extras: Array[Vector2i] = []
	var obstacles_broken: int = 0
	var obstacles_damaged: int = 0
	var ice_cracked_any: bool = false

	if lines_count > 0:
		# Satır ve sütun hücrelerini tek kümede birleştir (kesişimler 1 kez işlenir)
		var line_cells_map: Dictionary = {}
		for r in full_rows:
			var row_off: int = r * C
			for c in range(C):
				var idx: int = row_off + c
				if act[idx] == 1 and occ[idx] == 1:
					line_cells_map[Vector2i(c, r)] = true
		for c in full_cols:
			for r in range(R):
				var idx: int = r * C + c
				if act[idx] == 1 and occ[idx] == 1:
					line_cells_map[Vector2i(c, r)] = true

		# Sürpriz YILDIRIM bloğu patlarsa bulunduğu hem satırı hem sütunu (+) kapsar
		for coord_v in line_cells_map.keys():
			var lc: Vector2i = coord_v
			if lightning[lc.y * C + lc.x] == 1:
				lightning_hits.append(lc)
		for lc in lightning_hits:
			var lrow_off: int = lc.y * C
			for cc in range(C):
				var idx: int = lrow_off + cc
				if act[idx] == 1 and occ[idx] == 1:
					line_cells_map[Vector2i(cc, lc.y)] = true
			for rr in range(R):
				var idx: int = rr * C + lc.x
				if act[idx] == 1 and occ[idx] == 1:
					line_cells_map[Vector2i(lc.x, rr)] = true

		var cleared_normal_positions: Array[Vector2i] = []
		var handled_cracked: Dictionary = {}

		for coord_var in line_cells_map.keys():
			var coord: Vector2i = coord_var
			var idx: int = coord.y * C + coord.x
			if occ[idx] == 0:
				continue
			var o: int = obs[idx]
			if o == LevelGenerator.ObstacleType.NONE:
				occ[idx] = 0
				obs[idx] = 0
				hp[idx] = 0
				ice[idx] = 0
				lightning[idx] = 0
				cleared_normal_positions.append(coord)
				cleared_cells.append(coord)
			elif o == LevelGenerator.ObstacleType.FROZEN_RELIC:
				var layers: int = ice[idx]
				if layers > 1:
					ice[idx] = layers - 1
					obstacles_damaged += 1
					ice_cracked_any = true
					damaged_cells.append(coord)
				else:
					occ[idx] = 0
					obs[idx] = 0
					hp[idx] = 0
					ice[idx] = 0
					lightning[idx] = 0
					obstacles_broken += 1
					obstacles_damaged += 1
					ice_cracked_any = true
					cleared_normal_positions.append(coord)
					cleared_cells.append(coord)
			elif o == LevelGenerator.ObstacleType.CRACKED_STONE:
				handled_cracked[coord] = true
				var new_hp: int = int(hp[idx]) - 1
				obstacles_damaged += 1
				if new_hp <= 0:
					occ[idx] = 0
					obs[idx] = 0
					hp[idx] = 0
					ice[idx] = 0
					lightning[idx] = 0
					obstacles_broken += 1
					cleared_normal_positions.append(coord)
					cleared_cells.append(coord)
				else:
					hp[idx] = new_hp
					damaged_cells.append(coord)
			elif o == LevelGenerator.ObstacleType.CURSED_SEAL:
				occ[idx] = 0
				obs[idx] = 0
				hp[idx] = 0
				ice[idx] = 0
				lightning[idx] = 0
				obstacles_broken += 1
				cleared_normal_positions.append(coord)
				cleared_cells.append(coord)

		# Komşu çatlak taş hasarı (her çatlak taş hamlede en fazla 1 kez hasar alır)
		var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		for clr_pos in cleared_normal_positions:
			for d in dirs:
				var nb: Vector2i = clr_pos + d
				if nb.x < 0 or nb.x >= C or nb.y < 0 or nb.y >= R or handled_cracked.has(nb):
					continue
				var nidx: int = nb.y * C + nb.x
				if occ[nidx] == 1 and obs[nidx] == LevelGenerator.ObstacleType.CRACKED_STONE:
					handled_cracked[nb] = true
					var nb_hp: int = int(hp[nidx]) - 1
					obstacles_damaged += 1
					if nb_hp <= 0:
						occ[nidx] = 0
						obs[nidx] = 0
						hp[nidx] = 0
						ice[nidx] = 0
						lightning[nidx] = 0
						obstacles_broken += 1
						neighbor_cleared.append(nb)
					else:
						hp[nidx] = nb_hp
						neighbor_damaged.append(nb)

	# Fever aktifken satır temizlendiğinde en fazla 2 normal blok ek temizlenir (deterministik seçim)
	var prev_fever: int = int(state.get("fever_moves_left", 0))
	var was_fever: bool = prev_fever > 0
	if was_fever:
		if lines_count > 0:
			var extras: Array[Vector2i] = []
			for rr in range(R):
				var r_off: int = rr * C
				for cc in range(C):
					var eidx: int = r_off + cc
					if occ[eidx] == 1 and obs[eidx] == LevelGenerator.ObstacleType.NONE:
						extras.append(Vector2i(cc, rr))
			if not extras.is_empty():
				var h: int = 1469598103934665603
				for rr in full_rows:
					h = (h ^ (rr + 17)) * 1099511628211
				for cc in full_cols:
					h = (h ^ (cc + 53)) * 1099511628211
				for ep in extras:
					h = (h ^ (ep.y * C + ep.x + 1)) * 1099511628211
				var frng := RandomNumberGenerator.new()
				frng.seed = h
				var n_pick: int = mini(2, extras.size())
				for k in range(n_pick):
					var pick_i: int = frng.randi_range(k, extras.size() - 1)
					var tmp: Vector2i = extras[k]
					extras[k] = extras[pick_i]
					extras[pick_i] = tmp
					var ep: Vector2i = extras[k]
					var eidx: int = ep.y * C + ep.x
					occ[eidx] = 0
					obs[eidx] = 0
					hp[eidx] = 0
					ice[eidx] = 0
					lightning[eidx] = 0
					fever_extras.append(ep)
		state["fever_moves_left"] = maxi(0, prev_fever - 1)

	state["occ"] = occ
	state["obs"] = obs
	state["hp"] = hp
	state["ice"] = ice
	state["lightning"] = lightning

	return {
		"full_rows": full_rows,
		"full_cols": full_cols,
		"lines_count": lines_count,
		"lightning_hits": lightning_hits,
		"cleared_cells": cleared_cells,
		"damaged_cells": damaged_cells,
		"neighbor_cleared": neighbor_cleared,
		"neighbor_damaged": neighbor_damaged,
		"fever_extras": fever_extras,
		"obstacles_broken": obstacles_broken,
		"obstacles_damaged": obstacles_damaged,
		"ice_cracked_any": ice_cracked_any,
		"was_fever": was_fever,
	}
