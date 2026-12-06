extends SceneTree
## Değişken reklam baskısı + "reddettikten hemen sonra reklam yok" testi.
var t := 0
var gs
var am
var wait_until := 0
var flag := false

func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)

func _ready_for_ad() -> void:
	am._total_play_seconds = 1000.0
	am._session_play_seconds = 500.0
	am._play_seconds_since_ad = 500.0
	am._play_seconds_since_decline = 500.0
	am._pressure = 99999.0

func _wheel():
	for c in root.get_children():
		if c is CanvasLayer and c.get_child_count() > 0 and c.get_child(0).has_signal("closed"):
			return c.get_child(0)
	return null

func _process(_d: float) -> bool:
	t += 1
	match t:
		3:
			am = root.get_node("AdManager")
			root.get_node("GameState").active_mode = 1
			change_scene_to_file("res://scenes/GameScene.tscn")
		30:
			gs = current_scene
			# --- baskı kaynakları
			var p0: float = am._pressure
			for i in range(10): gs._process(1.0)
			ok(am._pressure - p0 >= 9.9, "oynadıkça baskı artıyor")
			gs.toggle_pause()
			p0 = am._pressure
			for i in range(10): gs._process(1.0)
			ok(absf(am._pressure - p0) < 0.01, "duraklatınca baskı artmıyor")
			gs.toggle_pause()
			p0 = am._pressure
			am.note_tray_finished(); am.note_lines_cleared(2)
			ok(absf(am._pressure - p0 - (am.PRESSURE_PER_TRAY + 2 * am.PRESSURE_PER_LINE)) < 0.01, "tepsi ve satırlar baskı ekliyor")
			# --- eşik oyuncuya göre
			am._jitter = 1.0; am._rewarded_today = 0; am._backoff_level = 0
			am._days_played = 1
			var th1: float = am.get_current_threshold()
			am._days_played = 9
			var th9: float = am.get_current_threshold()
			ok(th1 > th9, "yeni oyuncuya eşik yüksek (%d), eski oyuncuya düşük (%d)" % [th1, th9])
			am._rewarded_today = 5
			ok(am.get_current_threshold() > th9, "çok ödüllü reklam izleyene daha seyrek")
			am._rewarded_today = 0
			root.get_node("BattlePass").premium = true
			ok(am.get_current_threshold() > th9, "premium sezon kartı sahibine daha seyrek")
			root.get_node("BattlePass").premium = false
			# --- eşik rastgele
			var seen := {}
			for i in range(20):
				am._roll_jitter()
				seen[snappedf(am._jitter, 0.01)] = true
				if am._jitter < am.THRESHOLD_JITTER_MIN or am._jitter > am.THRESHOLD_JITTER_MAX:
					ok(false, "rastgele çarpan aralık dışında")
			ok(seen.size() > 10, "eşik her seferinde farklı (%d farklı değer)" % seen.size())
			# --- güvenlik sınırları
			_ready_for_ad(); am._total_play_seconds = 100.0
			ok(not am._should_show_interstitial(), "yeni oyuncuya ilk 5 dk reklam yok")
			_ready_for_ad(); am._session_play_seconds = 10.0
			ok(not am._should_show_interstitial(), "oturumun ilk dakikasında reklam yok")
			_ready_for_ad(); am._play_seconds_since_ad = 20.0
			ok(not am._should_show_interstitial(), "iki reklam arası alt sınır korunuyor")
			_ready_for_ad(); am._pressure = 0.0
			ok(not am._should_show_interstitial(), "baskı eşiğin altındaysa reklam yok")
			# --- korunan anlar
			_ready_for_ad()
			gs._maybe_mid_game_ad(true)
			ok(not am.is_showing(), "Rekor Bölgesi / büyük kombo anında reklam yok")
			ok(not gs.piece_tray._interaction_locked, "korunan anda oyun kilitlenmedi")
			# --- REDDETTİKTEN SONRA REKLAM YOK
			_ready_for_ad()
			flag = false
			am.on_game_end_continue(func() -> void: flag = true, true)
			ok(flag and not am.is_showing(), "ödüllü teklifi reddedince zorunlu reklam YOK")
			am._session_play_seconds = 500.0
			gs._maybe_mid_game_ad(false)
			ok(not am.is_showing(), "reddettikten hemen sonraki ilk arada da reklam yok")
			am._play_seconds_since_decline = am.AFTER_DECLINE_SECONDS + 1.0
			gs._maybe_mid_game_ad(false)
			ok(am.is_showing(), "reddettikten bir süre sonra doğal arada reklam çıktı")
			ok(gs.piece_tray._interaction_locked, "reklam sırasında tepsi kilitli")
			wait_until = Time.get_ticks_msec() + 2500
		31:
			# Hediyeli reklam ön ekranı: İZLE'ye bas
			for lay in root.get_children():
				if lay is CanvasLayer:
					for w in lay.get_children():
						if w.get_script() != null and str(w.get_script().resource_path).ends_with("NoticeModal.gd"):
							w._on_primary()
							wait_until = Time.get_ticks_msec() + 2500
			if Time.get_ticks_msec() < wait_until:
				t = 30
		40:
			ok(am._pressure < 1.0, "reklamdan sonra baskı sıfırlandı")
			var w = _wheel()
			ok(w != null, "reklamdan sonra hediye çarkı açıldı")
			if w: w.closed.emit()
		45:
			ok(not am.is_showing() and not gs.piece_tray._interaction_locked, "çark kapanınca oyun devam ediyor")
			# --- kaçma belirtisi: reklamdan hemen sonra kapatma
			var lvl: int = am._backoff_level
			am.note_session_interrupted()
			ok(am._backoff_level == lvl + 1, "reklamdan hemen sonra çıkınca geri çekildi (seviye %d)" % am._backoff_level)
			am._jitter = 1.0; am._days_played = 9
			var th_back: float = am.get_current_threshold()
			ok(th_back > 250.0, "geri çekilince eşik yükseldi (%d)" % th_back)
			# --- gerçek oyun sonu: devam teklifi reddedilip TEKRAR'a basılıyor
			_ready_for_ad()
			gs._trigger_game_over()
			ok(gs._declined_offer(), "oyun sonunda devam teklifi gösterildi, alınmadı")
			flag = false
			am.on_game_end_continue(func() -> void: flag = true, gs._declined_offer())
			ok(flag and not am.is_showing(), "TEKRAR'a basınca reklam yok (teklif reddedildi)")
			# --- NO ADS
			_ready_for_ad()
			root.get_node("GameState").no_ads = true
			ok(not am._should_show_interstitial(), "NO ADS alana reklam yok")
			root.get_node("GameState").no_ads = false
			quit()
	return false
