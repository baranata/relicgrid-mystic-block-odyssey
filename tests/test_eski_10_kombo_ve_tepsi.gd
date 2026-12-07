extends SceneTree
## Tur tabanlı kombo kuralı + tepsi planlayıcı testi.
var _f := 0

func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)

func _process(_d: float) -> bool:
	_f += 1
	if _f != 3:
		return false
	var board = load("res://scripts/GridBoard.gd").new()
	root.add_child(board)
	board.size = Vector2(640, 640)
	board.setup_from_level(load("res://scripts/LevelGenerator.gd").generate_normal_endless_level())
	var mono: Dictionary = {"id": "mono_1", "cells": [Vector2i(0, 0)], "width": 1, "height": 1, "palette_id": "jade", "rune_id": 0}

	# 1) Temizlemeli turda kombo sürer
	board.streak_count = 3
	board.round_had_clear = true
	board.end_round()
	ok(board.streak_count == 3 and not board.combo_paused, "temizlemeli turdan sonra kombo sürüyor")

	# 2) Yüksek komboda temizlemesiz tur -> duraklar
	board.end_round()
	ok(board.streak_count == 3 and board.combo_paused, "temizlemesiz turda yüksek kombo duraklıyor")

	# 3) Duraklamışken yeni turun ilk taşı temizlemezse kombo biter
	var s1: Dictionary = board.place_piece(mono, Vector2i(0, 0))
	ok(board.streak_count == 0 and not board.combo_paused and bool(s1.get("combo_lost", false)), "ilk taş temizlemezse kombo bitiyor")

	# 4) Duraklamışken ilk taş temizlerse kombo kurtulur (bir kez)
	board.setup_from_level(load("res://scripts/LevelGenerator.gd").generate_normal_endless_level())
	for c in range(1, 8):
		board.cells[7][c]["occupied"] = true
	board.streak_count = 4
	board.round_had_clear = false
	board.end_round()
	ok(board.combo_paused, "kombo x4 duraklatıldı")
	var s2: Dictionary = board.place_piece(mono, Vector2i(0, 7))
	ok(bool(s2.get("combo_rescued", false)) and board.streak_count == 5 and not board.combo_paused, "ilk taşla temizleme komboyu kurtardı (x5)")
	board.end_round()
	board.end_round()
	ok(board.streak_count == 0, "kurtarma hakkı bir kez: ikinci kaçışta kombo bitti")

	# 5) Düşük komboda temizlemesiz tur -> direkt biter
	board.streak_count = 2
	board.round_had_clear = false
	board.end_round()
	ok(board.streak_count == 0 and not board.combo_paused, "düşük kombo (x2) temizlemesiz turda bitiyor")

	# 6) Planlayıcı: boş tahtada 3 parça, hepsi yerleşebilir
	var tray = load("res://scripts/PieceTray.gd").new()
	root.add_child(tray)
	board.setup_from_level(load("res://scripts/LevelGenerator.gd").generate_normal_endless_level())
	var solvable_all := true
	var clear_offer := 0
	for k in range(20):
		# Rastgele dolu bir tahta: yarısı dolu
		board.setup_from_level(load("res://scripts/LevelGenerator.gd").generate_normal_endless_level())
		var rng := RandomNumberGenerator.new()
		rng.seed = 500 + k
		for r in range(8):
			for c in range(8):
				if rng.randf() < 0.45:
					board.cells[r][c]["occupied"] = true
		tray.setup_tray(board, 77 + k, 2, false)
		var shapes: Array = []
		for sl in tray.slots:
			shapes.append(sl)
		var ev: Dictionary = tray._sim_eval_tray(tray._board_snapshot(), shapes)
		if not bool(ev["solvable"]):
			solvable_all = false
		if int(ev["lines"]) >= 1:
			clear_offer += 1
	ok(solvable_all, "20 rastgele yarı dolu tahtada her set yerleşebilir")
	ok(clear_offer >= 15, "setlerin çoğu temizleme fırsatı veriyor (%d/20)" % clear_offer)
	quit()
	return false
