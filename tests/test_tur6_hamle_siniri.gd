extends SceneTree
## 6. tur: Macera hamle sınırı oyunda (HUD, bölüm sonu ekranı, reklamla +5 hamle).
## Çalıştırma: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_tur6_hamle_siniri.gd

var step := 0
var gs
var fails := 0


func _check(cond: bool, msg: String) -> void:
	print(("PASS: " if cond else "FAIL: ") + msg)
	if not cond:
		fails += 1


func _labels_text(node: Node) -> String:
	var out: String = ""
	for ch in node.get_children():
		if ch is Label or ch is Button:
			out += ch.text + "|"
		out += _labels_text(ch)
	return out


func _process(_d: float) -> bool:
	step += 1
	var GS = root.get_node("GameState")
	if step == 3:
		GS.active_mode = 0
		GS.selected_stage = 50
		change_scene_to_file("res://scenes/GameScene.tscn")
	elif step == 15:
		gs = current_scene
		var lim: int = gs.move_limit()
		_check(lim > 0, "50. bölümde hamle sınırı var (%d)" % lim)
		gs._refresh_hud()
		_check(gs._moves_lbl.visible and (gs._moves_lbl.text.contains("Kalan hamle") or gs._moves_lbl.text.contains("Moves left")), "HUD kalan hamleyi ayrı satırda gösteriyor: " + gs._moves_lbl.text)
		var vw: float = gs.get_viewport().get_visible_rect().size.x
		_check(gs._goal_info_lbl.get_combined_minimum_size().x <= vw, "hedef satırı ekrandan geniş değil (%.0f <= %.0f)" % [gs._goal_info_lbl.get_combined_minimum_size().x, vw])
		gs.moves_used = lim
		gs._check_victory_or_moves()
		_check(gs.session_ended, "sınır dolunca bölüm biter")
		var txt: String = _labels_text(gs._modal_box)
		_check(txt.contains("HAMLELER BİTTİ") or txt.contains("OUT OF MOVES"), "başlık: hamleler bitti")
		_check(txt.contains("+5"), "reklam düğmesi +5 hamle diyor")
		gs.revive_game()
		_check(not gs.session_ended and gs.move_limit() == lim + 5 and not gs.moves_ran_out(), "reklamdan sonra +5 hamle")
		gs.session_ended = true
		GS.selected_stage = 20
		change_scene_to_file("res://scenes/GameScene.tscn")
	elif step == 30:
		gs = current_scene
		_check(gs.move_limit() == 0, "20. bölümde sınır yok")
		print("=== FAILURES: %d ===" % fails if fails > 0 else "=== ALL ROUND 6 MOVE LIMIT TESTS PASSED ===")
		quit(1 if fails > 0 else 0)
	return false
