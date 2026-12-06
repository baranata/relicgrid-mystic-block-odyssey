extends SceneTree
## Battle Pass 50 kademe + yeni kart görünümü testi.
var t := 0
var bp
var out := preload("res://scripts/TestMode.gd").p("user://shots_")

func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)

func _snap(n: String) -> void:
	var img = root.get_viewport().get_texture().get_image()
	if img: img.save_png(out + n + ".png")

func _process(_d: float) -> bool:
	t += 1
	match t:
		3:
			bp = root.get_node("BattlePass")
			ok(bp.TIER_COUNT == 50, "50 kademe")
			var bad := 0
			var ms := 0
			for i in range(1, 51):
				for prem in [false, true]:
					var r: Dictionary = bp.get_reward(i, prem)
					if not ["coins", "booster", "theme"].has(str(r.get("type", ""))): bad += 1
				if bp.is_milestone(i): ms += 1
			ok(bad == 0, "her kademede geçerli ödül var")
			ok(ms == 10, "10 kilometre taşı")
			ok(str(bp.get_reward(50, true)["type"]) == "theme", "son premium ödül tema")
			bp.xp = 3 * bp.XP_PER_TIER + 48
			bp.premium = false
			bp.claimed_free = [1, 2]
			bp.claimed_premium = []
			ok(bp.get_tier() == 3 and bp.get_claimable_count() == 1, "kademe 3, alınabilir 1 (premium kapalı)")
			change_scene_to_file("res://scenes/BattlePassScene.tscn")
		60:
			_snap("bp_new")
			var sc = current_scene
			ok(not sc._claim_all_btn.visible, "tek ödülde 'hepsini al' gizli")
			bp.xp = 12 * bp.XP_PER_TIER
			bp.pass_updated.emit()
		80:
			var sc = current_scene
			ok(sc._claim_all_btn.visible, "birikince 'hepsini al' görünüyor")
			var c0: int = root.get_node("GameState").coins
			var n: int = bp.claim_all()
			ok(n == 10, "hepsini al: 10 ücretsiz ödül (alındı: %d)" % n)
			ok(root.get_node("GameState").coins > c0, "altın verildi")
			ok(bp.get_claimable_count() == 0 and bp.claim_all() == 0, "ikinci kez alınamıyor")
			bp.purchase_premium()
		100:
			ok(bp.get_claimable_count() == 12, "premium açılınca 12 premium ödül alınabilir")
			_snap("bp_premium")
			quit()
	return false
