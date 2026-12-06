extends SceneTree
## Grup 1 düzeltmeleri: güvenli kayıt, lig, klan sandığı, tekrar oynama, saat hilesi, görev otomatik alma, geri tuşu.
var _f := 0
var _fails := 0

func ok(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		_fails += 1

func _corrupt(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\"coins\": 98765, \"unlo")  # yarıda kesilmiş JSON
	f.close()

func _process(_d: float) -> bool:
	_f += 1
	if _f != 3:
		return false
	var gs = root.get_node("GameState")
	var bp = root.get_node("BattlePass")
	var dq = root.get_node("DailyQuests")
	var ad = root.get_node("AdManager")
	var SafeSave = load("res://scripts/SafeSave.gd")

	# 1) Geri tuşu oyunu kapatmıyor
	ok(ProjectSettings.get_setting("application/config/quit_on_go_back", true) == false, "Android geri tuşu oyunu kapatmıyor (quit_on_go_back=false)")

	# 2) Güvenli kayıt: iki kez kaydet (.bak oluşsun), asıl dosyayı boz, yükle
	gs.coins = 98765
	gs.unlocked_stage = 120
	gs.save_game_now()
	gs.save_game_now()
	ok(FileAccess.file_exists(gs.SAVE_PATH + ".bak"), "kayıtta yedek (.bak) dosyası oluşuyor")
	_corrupt(gs.SAVE_PATH)
	gs.coins = 0
	gs.unlocked_stage = 1
	gs.load_save()
	ok(gs.coins == 98765 and gs.unlocked_stage == 120, "bozuk kayıt dosyasında ilerleme yedekten geri geliyor (altın=%d bölüm=%d)" % [gs.coins, gs.unlocked_stage])
	ok(FileAccess.file_exists(gs.SAVE_PATH + ".corrupt") == false, "yedek sağlamken .corrupt gerekmiyor")
	# Hem asıl hem yedek bozuksa: bozuk dosya .corrupt olarak saklanır
	_corrupt(gs.SAVE_PATH)
	_corrupt(gs.SAVE_PATH + ".bak")
	var r = SafeSave.read_json(gs.SAVE_PATH)
	ok(r == null and FileAccess.file_exists(gs.SAVE_PATH + ".corrupt"), "ikisi de bozuksa dosya .corrupt olarak saklanıyor")
	gs.save_game_now()
	ok(typeof(SafeSave.read_json(gs.SAVE_PATH)) == TYPE_DICTIONARY, "sonraki kayıt sağlam yazılıyor")
	# Biten yarım oyun yedekten geri gelmemeli
	var bsm = root.get_node("BoardSaveManager")
	bsm.save_run({"mode": 1, "stage": 0, "x": 1})
	bsm.save_run({"mode": 1, "stage": 0, "x": 2})
	bsm.clear_saved_run(1, 0)
	ok(bsm.load_run(1, 0).is_empty() and not bsm.has_saved_run(1, 0), "silinen yarım oyun yedekten geri gelmiyor")

	# 3) Lig: 0 puanla hafta kapanınca düşülür; Pazartesi tek oyunla atlanmaz
	gs.cohort_tier_index = 2
	gs.weekly_key = "2000-W01"
	gs.weekly_points = 0
	gs._sync_calendar_states()
	ok(gs.cohort_tier_index == 1, "hiç oynamayan oyuncu ligden düşüyor (tier 2 -> %d)" % gs.cohort_tier_index)
	gs.cohort_tier_index = 2
	gs.weekly_key = "2000-W01"
	gs.weekly_points = 900  # tek oyunluk puan
	gs._sync_calendar_states()
	ok(gs.cohort_tier_index <= 2, "tek oyunluk puanla bir üst lige çıkılmıyor (tier=%d)" % gs.cohort_tier_index)

	# 4) Klan sandığı: kendi katkı olmadan açılmıyor
	gs.clan_id = "temple_council"
	gs.clan_name = "Test"
	gs.clan_weekly_key = gs.get_current_week_id()
	gs.clan_claimed_chests = []
	gs.clan_weekly_contribution = 0
	var total: int = gs.get_clan_total_weekly_points()
	ok(gs.claim_clan_chest(0).is_empty(), "katkı 0 iken 1. sandık açılmıyor (klan toplamı=%d)" % total)
	gs.clan_weekly_contribution = 400
	if gs.get_clan_total_weekly_points() >= 3000:
		ok(not gs.claim_clan_chest(0).is_empty(), "katkı 400 iken 1. sandık açılıyor")

	# 5) Tekrar oynama: ilk geçiş öder, tekrar (iyileşme yok) altın vermez
	gs.stage_stars.erase("7")
	var c0: int = gs.coins
	var r1: Dictionary = gs.record_campaign_victory(7, 1000, 2)
	var c1: int = gs.coins
	var r2: Dictionary = gs.record_campaign_victory(7, 1000, 2)
	var c2: int = gs.coins
	var r3: Dictionary = gs.record_campaign_victory(7, 1000, 3)
	ok(c1 > c0 and bool(r1.get("first_clear")), "ilk geçiş altın veriyor (+%d)" % (c1 - c0))
	ok(c2 == c1 and int(r2["coin_gain"]) == 0, "aynı yıldızla tekrar altın vermiyor")
	ok(int(r2["league_gain"]) < int(r1["league_gain"]) / 2, "tekrarda lig puanı düşük (%d < %d)" % [r2["league_gain"], r1["league_gain"]])
	ok(int(r3["coin_gain"]) > 0 and bool(r3["improved"]), "yeni yıldızda altın veriyor (+%d)" % int(r3["coin_gain"]))

	# 6) Saat hilesi: gelecekteki bir tarihte alınmış giriş ödülü bugün tekrar alınamıyor
	gs.last_login_reward_key = "2099-01-01"
	ok(not gs.can_claim_daily_login(), "saat geri alınınca giriş ödülü tekrar alınamıyor")
	gs.last_login_reward_key = "2000-01-01"
	ok(gs.can_claim_daily_login(), "yeni günde giriş ödülü alınabiliyor")
	dq._sync_day()
	var before: Array = dq.quests.duplicate(true)
	dq.day_key = "2099-01-01"
	dq._sync_day()
	ok(dq.day_key == "2099-01-01" and str(dq.quests) == str(before), "saat geri alınınca görevler sıfırlanmıyor")

	# 7) Gece yarısı: tamamlanmış ama alınmamış görevler otomatik veriliyor
	dq.day_key = "2000-01-01"
	for q in dq.quests:
		q["progress"] = int(q["target"])
		q["claimed"] = false
	dq.bonus_claimed = false
	var cq0: int = gs.coins
	var xp0: int = bp.xp
	dq._sync_day()
	ok(gs.coins > cq0, "gün değişince alınmamış görev altını verildi (+%d)" % (gs.coins - cq0))
	ok(dq.day_key == gs.get_today_key(), "yeni günün görevleri geldi")

	# 8) Sezon kartı: premium zaten açıksa purchase_premium false döner (ekranın buna bakmaması lazım)
	bp.premium = true
	ok(bp.purchase_premium() == false and bp.premium, "premium açık: callback artık sadece BattlePass.premium'a bakıyor")
	bp.premium = false

	print("BITTI hatalar=%d" % _fails)
	quit()
	return false
