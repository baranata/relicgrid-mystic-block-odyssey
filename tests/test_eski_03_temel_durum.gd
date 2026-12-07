extends SceneTree
var step := 0
var gs
var fails := 0
var t_press := 0
func _process(_d: float) -> bool:
	step += 1
	var GS = root.get_node("GameState")
	if step == 3:
		GS.active_mode = 0
		GS.selected_stage = 40
		change_scene_to_file("res://scenes/GameScene.tscn")
	elif step == 15:
		gs = current_scene
		var gb = gs.grid_board
		# 30 deneme: tahtayı tamamen doldur, revive temizliği + garantili yenileme
		for trial in range(30):
			for r in range(gb.rows):
				for c in range(gb.cols):
					if gb.cells[r][c]["active"]:
						gb.cells[r][c]["occupied"] = true
						gb.cells[r][c]["obstacle"] = 0
			gb.clear_center_area(1)
			gs.piece_tray.refill_tray(true)
			if not gb.has_any_valid_move(gs.piece_tray.get_active_pieces()):
				fails += 1
		print(("PASS" if fails == 0 else "FAIL") + " dolu tahtada revive: 30 denemede %d hamlesiz" % fails)
		gs.session_ended = true
		gs._revive_used = false
		gs._trigger_game_over()
		var btn = null
		for ch in gs._modal_box.get_children():
			if ch is Button and btn == null and ch.icon == gs.ThemeManager.get_icon("video") if false else (ch is Button and btn == null and (ch.text.contains("REKLAM") or ch.text.contains("WATCH") or ch.text.contains("İZLE") or ch.text.contains("AD &") or ch.text.to_upper().contains("CONTINUE") or ch.text.to_upper().contains("DEVAM"))):
				btn = ch
		print(("PASS" if btn != null else "FAIL") + " revive butonu reklam yazıyor")
		GS.no_ads = true
		t_press = Time.get_ticks_msec()
		btn.emit_signal("pressed")
	# Duvar saatine göre sabit bekleme yerine: oyun yeniden başlayınca geçer, 30 sn içinde olmazsa kalır.
	elif step > 15 and step < 100000 and (not gs.session_ended or Time.get_ticks_msec() - t_press > 30000):
		step = 100000
		print(("PASS" if not gs.session_ended else "FAIL") + " reklam bitince revive oldu")
		GS.no_ads = false
		quit()
	return false
