extends SceneTree
var step := 0
var gs
func _initialize() -> void:
	print("T start")
func _ok(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
func _process(_d: float) -> bool:
	step += 1
	var GS = root.get_node("GameState")
	var BP = root.get_node("BattlePass")
	var BSM = root.get_node("BoardSaveManager")
	match step:
		3:
			# Mod başına kayıt: biri diğerini silmesin
			BSM.save_run({"mode": 2, "score": 500})
			BSM.save_run({"mode": 1, "score": 80, "day_key": GS.get_today_key()})
			BSM.clear_saved_run(1)
			_ok(BSM.has_saved_run(2), "sonsuz kaydı günlük silinince duruyor")
			_ok(int(BSM.get_latest_run().get("score", 0)) == 500, "en son kayıt bulunuyor")
			BSM.clear_saved_run(2)
			# Battle pass
			var xp0: int = BP.xp
			var g: int = BP.award_game_xp(4000, true, 3, false)
			_ok(g > 0 and BP.xp == xp0 + g, "XP eklendi +%d" % g)
			BP.xp = BP.XP_PER_TIER * 6
			_ok(BP.get_tier() == 6, "kademe 6")
			_ok(BP.can_claim(5, false), "ücretsiz 5 alınabilir")
			_ok(not BP.can_claim(3, true), "premium kilitli")
			var hammer0: int = GS.get_booster_count("hammer")
			_ok(BP.claim(5, false) and GS.get_booster_count("hammer") == hammer0 + 1, "çekiç ödülü verildi")
			_ok(not BP.claim(5, false), "aynı ödül iki kez alınamıyor")
			BP.purchase_premium()
			_ok(BP.claim(3, true), "premium sonrası alınıyor")
		5:
			change_scene_to_file("res://scenes/BattlePassScene.tscn")
		20:
			change_scene_to_file("res://scenes/MainMenu.tscn")
		35:
			GS.active_mode = 2
			change_scene_to_file("res://scenes/GameScene.tscn")
		50:
			gs = current_scene
			gs.current_score = 3000
			gs._trigger_game_over()
			_ok(gs.session_ended, "game over")
		55:
			gs.revive_game()
			_ok(not gs.session_ended, "revive sonrası oyun sürüyor")
			_ok(gs.piece_tray.grid_board.has_any_valid_move(gs.piece_tray.get_active_pieces()), "revive sonrası en az bir hamle var")
		60:
			var c0: int = GS.coins
			gs._trigger_game_over()
			_ok(GS.coins == c0, "revive sonrası yeni puan yoksa altın verilmiyor (%d)" % (GS.coins - c0))
		65:
			print("T done")
			quit()
	return false
