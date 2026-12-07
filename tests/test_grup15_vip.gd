extends SceneTree
## Grup 15 (VIP, bedava güçlendirici tavanı, VIP çarkı, sezon kartı tema iadesi) testleri.
## Çalıştırma: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_grup15_vip.gd

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _initialize() -> void:
	call_deferred("_run")


static func _ev(segs: Array, costs: Dictionary) -> Dictionary:
	var total_w: float = 0.0
	var coins: float = 0.0
	var boost_w: float = 0.0
	for s in segs:
		total_w += float(s["weight"])
	for s in segs:
		var p: float = float(s["weight"]) / total_w
		if s["type"] == "coins":
			coins += p * float(s["amount"])
		else:
			# Güçlendirici, mağaza fiyatı kadar altın sayılır.
			coins += p * float(s["amount"]) * float(costs[s["id"]])
			boost_w += float(s["weight"])
	return {"ev": coins, "booster_share": boost_w / total_w}


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	var am = root.get_node("AdManager")
	var bp = root.get_node("BattlePass")

	# 1. Bedava güçlendirici tavanı: 5'te durur, taşan her biri 30 altın olur.
	gs.boosters["hammer"] = 3
	var c0: int = gs.coins
	var over: int = gs.add_free_booster("hammer", 4)
	_assert(gs.boosters["hammer"] == 5, "bedava güçlendirici 5'te durur (%d)" % gs.boosters["hammer"])
	_assert(over == 2 * gs.FREE_BOOSTER_OVERFLOW_COINS and gs.coins == c0 + over, "taşan 2 güçlendirici altına döner (%d)" % over)
	gs.boosters["hammer"] = 5
	gs.coins += 10000
	gs.buy_booster("hammer")
	_assert(gs.boosters["hammer"] > 5, "satın alma tavana takılmaz (%d)" % gs.boosters["hammer"])

	# 2. Hediye çarkı: güçlendirici payı %30; VIP çarkı çok daha cömert.
	# GiftWheel, AdManager autoload adına başvurduğu için derleme anında preload edilemez.
	var GiftWheelScript: GDScript = load("res://scripts/GiftWheel.gd")
	var ad_ev: Dictionary = _ev(GiftWheelScript.SEGMENTS, gs.BOOSTER_COSTS)
	var vip_ev: Dictionary = _ev(GiftWheelScript.VIP_SEGMENTS, gs.BOOSTER_COSTS)
	_assert(absf(ad_ev["booster_share"] - 0.30) < 0.001, "hediye çarkında güçlendirici payı %%30 (%.2f)" % ad_ev["booster_share"])
	_assert(vip_ev["ev"] >= 4.0 * ad_ev["ev"], "VIP çarkı beklenen değeri hediye çarkının en az 4 katı (%.0f / %.0f)" % [vip_ev["ev"], ad_ev["ev"]])
	_assert(GiftWheelScript.segment(0, true) == GiftWheelScript.VIP_SEGMENTS[0], "segment(i, vip) VIP listesini verir")
	_assert(GiftWheelScript.segment(0) == GiftWheelScript.SEGMENTS[0], "segment(i) hediye çarkı listesini verir")

	# 3. VIP satın alma: reklamsız + Reklam Yolu tamamı + günlük VIP çarkı.
	gs.vip = false
	gs.no_ads = false
	gs.vip_wheel_day = ""
	_assert(not gs.is_vip_wheel_available(), "VIP değilken VIP çarkı yok")
	var first: bool = gs.purchase_vip()
	_assert(first, "ilk VIP satın alma true döner")
	_assert(gs.vip and gs.no_ads, "VIP reklamsızlığı da açar")
	_assert(am.get_next_milestone().is_empty(), "VIP ile Reklam Yolu'nun bütün ödülleri açılır")
	_assert(am.get_unlocked_milestones().size() == am.AD_MILESTONES.size(), "açılan kilometre taşı sayısı = hepsi")
	_assert(not gs.purchase_vip(), "ikinci VIP satın alma yeni bir şey vermez")
	_assert(gs.is_vip_wheel_available(), "VIP çarkı bugün hazır")
	gs.mark_vip_wheel_used()
	_assert(not gs.is_vip_wheel_available(), "VIP çarkı günde bir kez")
	gs.vip_wheel_day = "2000-01-01"
	_assert(gs.is_vip_wheel_available(), "ertesi gün VIP çarkı yeniden hazır")

	# 4. Kayıt: VIP yüklenince no_ads da açık gelir.
	gs.save_game_now()
	gs.vip = false
	gs.no_ads = false
	gs.load_save()
	_assert(gs.vip and gs.no_ads, "VIP kayıttan geri yüklenir ve reklamsızlığı açar")

	# 5. Sezon kartı: zaten sahip olunan tema altın olarak iade edilir.
	var owned: String = str(gs.unlocked_themes[0])
	var g: Dictionary = bp._reward_to_grant_dict({"type": "theme", "id": owned})
	_assert(g.has("coins") and int(g["coins"]) > 0 and not g.has("theme"), "sahip olunan tema altına döner (%s)" % str(g))
	var other: String = ""
	for tid in root.get_node("ThemeManager").THEMES.keys():
		if not gs.is_theme_unlocked(tid):
			other = tid
			break
	if other != "":
		var g2: Dictionary = bp._reward_to_grant_dict({"type": "theme", "id": other})
		_assert(g2.get("theme", "") == other, "sahip olunmayan tema normal verilir")
	_assert(bp.XP_PER_TIER == 650, "sezon kartı kademe XP'si 650 (çabuk biter)")

	# 6. 5. tur düzeltmeleri
	gs.vip = true
	gs.vip_wheel_day = "2999-01-01"  # saat geri alınmış gibi: kayıtlı gün bugünden ileride
	_assert(not gs.is_vip_wheel_available(), "saat geri alınınca VIP çarkı yeniden açılmaz")
	_assert(gs.vip_wheel_day == gs.get_today_key(), "çok ileri tarihli kayıt bugüne çekilir: yarın yine çevrilir")
	gs.vip_wheel_day = gs.tomorrow_key()
	_assert(not gs.is_vip_wheel_available() and gs.vip_wheel_day == gs.tomorrow_key(), "bir gün geri alınmış saat: kilit korunur")
	for bid in ["hammer", "rotate", "refresh"]:
		gs.boosters[bid] = 5
	var c1: int = gs.coins
	gs.grant_free_lowest_booster()
	_assert(gs.boosters["hammer"] == 5 and gs.boosters["rotate"] == 5 and gs.boosters["refresh"] == 5, "mağaza reklam güçlendiricisi 5 tavanını aşmaz")
	_assert(gs.coins == c1 + gs.FREE_BOOSTER_OVERFLOW_COINS, "tavandaysa reklam güçlendiricisi altına döner")
	gs.boosters["rotate"] = 5
	gs.apply_reward_once("test_r5_overflow", {"booster": "rotate", "booster_amount": 3}, false)
	_assert(gs.last_overflow_coins == 3 * gs.FREE_BOOSTER_OVERFLOW_COINS, "çark ekranı için taşan altın bildiriliyor (%d)" % gs.last_overflow_coins)
	bp.xp = bp.TIER_COUNT * bp.XP_PER_TIER
	_assert(bp.award_game_xp(50000, true, 3) == 0, "kart bitince oyun sonunda boşa XP gösterilmez")

	# Çark oranları (Google Play: ücretli rastgele ödülde olasılık gösterimi)
	var GW = load("res://scripts/GiftWheel.gd")
	for vip in [false, true]:
		var sum: float = 0.0
		for p in GW.odds_percent(vip):
			sum += float(p)
		_assert(absf(sum - 100.0) < 0.01, "çark oranları toplamı %%100 (vip=%s)" % vip)
		_assert(GW.odds_lines(vip).size() == (GW.VIP_SEGMENTS if vip else GW.SEGMENTS).size(), "her dilimin oran satırı var (vip=%s)" % vip)

	if _failures.is_empty():
		print("=== ALL GROUP 15 VIP TESTS PASSED ===")
		quit(0)
	else:
		print("=== FAILURES: %d ===" % _failures.size())
		quit(1)
