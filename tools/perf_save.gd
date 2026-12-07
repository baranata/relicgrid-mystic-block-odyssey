extends SceneTree
## Kayıt süresi ölçümü (ölçüm aracı). user://_tools/ klasörüne yazar, gerçek kayda dokunmaz.
## Kullanım: Godot --headless --path . --script res://tools/perf_save.gd

func _initialize() -> void:
	call_deferred("_run")

func _stats(name: String, arr: Array) -> void:
	arr.sort()
	var t: float = 0.0
	for v in arr:
		t += float(v)
	print("%s: avg=%.2f p95=%.2f max=%.2f ms" % [name, t / arr.size(), float(arr[int(0.95 * (arr.size() - 1))]), float(arr[-1])])

func _run() -> void:
	var gs = root.get_node("GameState")
	var bsm = root.get_node("BoardSaveManager")
	print("SAVE_PATH ", gs.SAVE_PATH)
	# Gerçekçi büyüklük: 200 bölüm yıldızı/puanı, 1000 ödül kimliği
	for i in range(1, 201):
		gs.stage_stars[str(i)] = 3
		gs.stage_best_scores[str(i)] = 1000 + i * 37
	for i in range(1000):
		gs.applied_reward_txs.append("tx:%d:%d" % [i, i * 7919])
	var a: Array = []
	for i in range(40):
		var t0: int = Time.get_ticks_usec()
		gs.save_game_now()
		a.append(float(Time.get_ticks_usec() - t0) / 1000.0)
	_stats("GameState.save_game_now", a)
	var cells: Array = []
	for r in range(8):
		for c in range(8):
			if (r + c) % 2 == 0:
				cells.append({"x": c, "y": r, "color": "jade", "block_type": 0, "block_value": 1, "rune_id": 2, "special_rune": false, "lightning": false, "gem": false, "skip_next_tick": false})
	var b: Array = []
	for i in range(40):
		bsm.save_run({"mode": 2, "stage": 0, "snapshot_version": 2, "score": i, "occupied_cells": cells, "tray_slots": []})
		var t1: int = Time.get_ticks_usec()
		bsm._save_now()
		b.append(float(Time.get_ticks_usec() - t1) / 1000.0)
	_stats("BoardSaveManager._save_now", b)
	# Grup 13: oyunda her hamleden sonraki kayıt (ertelenmiş, arka planda yazılan): oyun karesine maliyeti
	var c: Array = []
	for i in range(40):
		bsm.save_run({"mode": 2, "stage": 0, "snapshot_version": 2, "score": 1000 + i, "occupied_cells": cells, "tray_slots": []})
		var t2: int = Time.get_ticks_usec()
		bsm._flush_queued_save()
		c.append(float(Time.get_ticks_usec() - t2) / 1000.0)
		for _f in range(3):
			await process_frame
	bsm._join_write()
	_stats("Hamle sonrası kayıt, oyun karesine maliyeti", c)
	quit()
