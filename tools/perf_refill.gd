extends SceneTree
## Tepsi yenileme süresi ölçümü (ölçüm aracı, user://_tools/ klasörüne yazar).
## Kullanım: Godot --headless --path . --script res://tools/perf_refill.gd
## Ayrıca aynı tahtada eski ve yeni plan sonuçlarının aynı olduğunu kontrol etmek için imza yazar.

var f := 0

func _process(_d: float) -> bool:
	f += 1
	if f != 3:
		return false
	var LG = load("res://scripts/LevelGenerator.gd")
	var sig: PackedStringArray = []
	for label in ["special", "campaign60"]:
		var cfg: Dictionary = LG.generate_special_endless_level(0) if label == "special" else LG.generate_campaign_level(60)
		var board = load("res://scripts/GridBoard.gd").new()
		board.size = Vector2(640, 640)
		root.add_child(board)
		var tray = load("res://scripts/PieceTray.gd").new()
		root.add_child(tray)
		board.setup_from_level(cfg)
		tray.setup_tray(board, 777, int(cfg.get("max_shape_tier", 2)), label == "special")
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for occ_p in [0.0, 0.2, 0.35, 0.5, 0.65]:
			var times: Array = []
			var scans0: int = int(tray.get("sim_scan_count")) if tray.get("sim_scan_count") != null else 0
			for i in range(40):
				for r in range(board.rows):
					for c in range(board.cols):
						if bool(board.cells[r][c]["active"]):
							board.cells[r][c]["occupied"] = rng.randf() < occ_p
				var t := Time.get_ticks_usec()
				tray.refill_tray()
				times.append(Time.get_ticks_usec() - t)
				var ids: Array = []
				for s in tray.slots:
					ids.append(str((s as Dictionary).get("id", "")))
				sig.append(",".join(ids))
			times.sort()
			var tot: float = 0.0
			for v in times:
				tot += float(v)
			var scans: int = (int(tray.get("sim_scan_count")) - scans0) if tray.get("sim_scan_count") != null else -1
			print("scans/refill %.1f  " % (float(scans) / 40.0), "%s occ %.2f refill avg %.2f p50 %.2f p95 %.2f max %.2f ms" % [label, occ_p, tot / times.size() / 1000.0, times[times.size() / 2] / 1000.0, times[int(0.95 * (times.size() - 1))] / 1000.0, times[-1] / 1000.0])
		board.queue_free()
		tray.queue_free()
	print("SIG ", "|".join(sig).md5_text())
	quit()
	return false
