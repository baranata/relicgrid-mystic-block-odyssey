extends SceneTree
## Hediyeli reklam, Reklam Yolu, başlangıç paketi, A/B grupları testi.
var _f := 0
var _stage := 0
var _then_called := false
var _modal: Control = null

func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)

func _find_modal(n: Node) -> Control:
	for ch in n.get_children():
		if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("NoticeModal.gd"):
			return ch
		var r := _find_modal(ch)
		if r != null:
			return r
	return null

func _force_ad_ready(ad) -> void:
	ad._total_play_seconds = 9999.0
	ad._session_play_seconds = 9999.0
	ad._play_seconds_since_ad = 9999.0
	ad._play_seconds_since_decline = 9999.0
	ad._pressure = 99999.0
	ad._showing = false

func _process(_d: float) -> bool:
	_f += 1
	var ad = root.get_node("AdManager")
	var gs = root.get_node("GameState")
	var an = root.get_node("AnalyticsManager")
	match _stage:
		0:
			if _f < 3:
				return false
			gs.no_ads = false
			# --- Reklam Yolu ---
			ad._ads_total = 0
			ad._milestones_claimed = 0
			ad._pending_notices.clear()
			var c0: int = gs.coins
			for i in range(5):
				ad._count_ad()
			ok(ad._milestones_claimed == 1 and gs.coins == c0 + 200, "5. reklamda +200 altın açıldı")
			ok(ad.pop_notices().size() == 1, "kalıcı ödül bildirimi kuyrukta")
			for i in range(10):
				ad._count_ad()
			ok(ad.get_coin_bonus_pct() == 5, "15. reklamda kalıcı +%5 altın")
			var c1: int = gs.coins
			gs.add_coins(100)
			ok(gs.coins == c1 + 105, "altın bonusu uygulanıyor (100 -> 105)")
			var r0: int = gs.get_booster_count("refresh")
			for i in range(15):
				ad._count_ad()
			ok(gs.get_booster_count("refresh") == r0 + 1, "30. reklamda günlük Yenile açıldı, ilk tanesi verildi")
			ad._perk_day = "2000-01-01"
			var perks: Array = ad.claim_daily_perks()
			ok(perks.size() == 1 and gs.get_booster_count("refresh") == r0 + 2, "ertesi gün bedava Yenile verildi")
			ok(ad.claim_daily_perks().is_empty(), "aynı gün ikinci kez verilmiyor")
			# --- Başlangıç paketi ---
			gs.install_day_key = gs.get_today_key()
			gs.starter_pack_bought = false
			ok(gs.is_starter_pack_available() and gs.starter_pack_days_left() == 3, "başlangıç paketi ilk gün açık (3 gün)")
			var c2: int = gs.coins
			ok(gs.grant_starter_pack() and gs.coins == c2 + 1500, "paket verildi (+1500 ham altın)")
			ok(not gs.grant_starter_pack(), "paket ikinci kez verilmiyor (geri yüklemede çift ödül yok)")
			gs.starter_pack_bought = false
			gs.install_day_key = "2000-01-01"
			ok(not gs.is_starter_pack_available(), "süre dolunca paket kapanıyor")
			# --- A/B ---
			var g1: String = an.ab_group("ad_freq")
			an._assign_ab_groups()
			ok(an.ab_group("ad_freq") == g1 and ["A", "B", "C"].has(g1), "A/B grubu sabit (%s)" % an.ab_label())
			var counts := {"A": 0, "B": 0, "C": 0}
			for i in range(300):
				counts[["A", "B", "C"][absi(hash("u%d:ad_freq" % i)) % 3]] += 1
			ok(counts["A"] > 60 and counts["B"] > 60 and counts["C"] > 60, "gruplar dengeli dağılıyor %s" % str(counts))
			# --- Hediyeli reklam: geç ---
			_force_ad_ready(ad)
			_then_called = false
			var shown: bool = ad.try_mid_game_break(func() -> void: _then_called = true)
			ok(shown, "reklam baskısı dolunca hediyeli reklam teklifi çıkıyor")
			_stage = 1
		1:
			_modal = _find_modal(root)
			if _modal == null:
				return false
			ok(_modal.secondary_text != "" and _modal.countdown > 0, "ön ekranda 'Hayır' ve geri sayım var")
			var before: int = ad._ads_total
			_modal._on_secondary()
			set_meta("before", before)
			_stage = 2
		2:
			if not _then_called:
				return false
			ok(ad._ads_total == int(get_meta("before")) and not ad.is_showing(), "geçince reklam yok, sayılmadı, oyun devam")
			ok(ad._pressure < 99999.0 and ad._play_seconds_since_ad == 0.0, "geçince baskı azaldı, hemen tekrar sorulmuyor")
			# --- Hediyeli reklam: izle ---
			_force_ad_ready(ad)
			_then_called = false
			set_meta("before", ad._ads_total)
			ad.try_mid_game_break(func() -> void: _then_called = true)
			_stage = 3
		3:
			_modal = _find_modal(root)
			if _modal == null:
				return false
			_modal._on_primary()
			_stage = 4
		4:
			# reklam (1.5 sn) sonrası çark açılır; çarkı kapat
			for ch in root.get_children():
				if ch is CanvasLayer:
					for w in ch.get_children():
						if w.has_signal("closed") and w.get_script() != null and str(w.get_script().resource_path).ends_with("GiftWheel.gd"):
							ok(ad._ads_total == int(get_meta("before")) + 1, "izleyince reklam sayıldı ve çark açıldı")
							w.closed.emit()
							_stage = 5
		5:
			if not _then_called:
				var m := _find_modal(root)
				if m != null:
					m._on_primary()  # olası kalıcı ödül bildirimi
				return false
			ok(not ad.is_showing(), "çark kapandı, oyun devam ediyor")
			quit()
	if _f > 3000:
		print("FAIL zaman aşımı stage=%d" % _stage)
		quit()
	return false
