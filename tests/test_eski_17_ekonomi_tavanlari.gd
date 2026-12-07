extends SceneTree
## Ekonomi: oyun başına bedava güçlendirici tavanı, rekor bölgesinde reklam koruması, paket SKU eşleşmesi.
var _f := 0
var _fails := 0

func ok(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		_fails += 1

func _total(gs) -> int:
	var t := 0
	for k in ["hammer", "rotate", "refresh", "bomb"]:
		t += gs.get_booster_count(k)
	return t

func _process(_d: float) -> bool:
	_f += 1
	var gs = root.get_node("GameState")
	if _f == 3:
		gs.first_launch_done = true
		gs.endless_tutorial_done = true
		gs.active_mode = gs.PlayMode.MODE_NORMAL_ENDLESS
		gs.best_normal_endless = 10000
		gs.boosters = {"hammer": 0, "rotate": 0, "refresh": 0, "bomb": 0}
		change_scene_to_file("res://scenes/GameScene.tscn")
	if _f == 30:
		var sc = current_scene
		var b0: int = _total(gs)
		sc._add_score(2900)
		ok(_total(gs) == b0, "2.900 puanda henüz bedava güçlendirici yok")
		sc._add_score(200)
		ok(_total(gs) == b0 + 1, "3.000 puanda 1. bedava güçlendirici")
		sc._add_score(500000)
		ok(_total(gs) == b0 + 1, "çok uzun oyunda bile en fazla 1 bedava güçlendirici (aldı: %d)" % (_total(gs) - b0))
		# Rekor bölgesi: rekor kovalanırken korur, %10 aşınca korumaz
		sc.current_score = 9000
		sc._run_initial_best = 10000
		sc._record_zone_active = true
		ok(sc._is_record_chase(), "rekorun %90'ında reklam koruması var")
		sc.current_score = 10500
		ok(sc._is_record_chase(), "rekoru %5 geçince hâlâ koruma var (kutlama anı)")
		sc.current_score = 11500
		ok(not sc._is_record_chase(), "rekor %10 aşılınca koruma bitiyor, reklam tekrar mümkün")
		var bm = root.get_node("BillingManager")
		ok(bm.COINS_SMALL < bm.COINS_MEDIUM and bm.COINS_MEDIUM < bm.COINS_LARGE, "altın paketleri sıralı (%d / %d / %d)" % [bm.COINS_SMALL, bm.COINS_MEDIUM, bm.COINS_LARGE])
		var am = root.get_node("AdManager")
		ok(am.DAILY_SHOP_REWARDED_LIMIT == 4, "mağaza reklamı günde 4")
		print("BITTI hatalar=%d" % _fails)
		quit()
	return false
