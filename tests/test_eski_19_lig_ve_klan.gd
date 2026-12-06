extends SceneTree
## Lig: hafta ortası terfi yok, hafta sonu ödülü ve özeti; klan sandıkları hafta sonunda kaybolmuyor.
var _f := 0
var _fails := 0

func ok(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		_fails += 1

func _process(_d: float) -> bool:
	_f += 1
	if _f != 3:
		return false
	var gs = root.get_node("GameState")
	gs._sync_calendar_states()
	var cur: String = gs.get_current_week_id()
	var prev_week: String = "W-%d" % (gs._week_number(cur) - 1)

	# 1) Hafta ortası: çok puan toplasa da lig değişmiyor
	gs.cohort_tier_index = 0
	gs.add_weekly_points(30000)
	ok(gs.cohort_tier_index == 0, "hafta ortasında puan eşiğiyle terfi yok (tier=%d)" % gs.cohort_tier_index)

	# 2) Hafta sonu: güçlü hafta -> terfi + ödül + özet
	gs.cohort_tier_index = 1
	gs.weekly_key = prev_week
	gs.weekly_points = 40000
	gs.week_summary = {}
	var c0: int = gs.coins
	gs._sync_calendar_states()
	var ws: Dictionary = gs.week_summary
	ok(gs.cohort_tier_index == 2, "hafta sonunda ilk 5 -> bir lig terfi (tier=%d)" % gs.cohort_tier_index)
	ok(int(ws.get("rank", 0)) == 1 and int(ws.get("from", -1)) == 1 and int(ws.get("to", -1)) == 2, "özet doğru: %s" % str(ws))
	ok(gs.coins - c0 == gs.league_week_reward(1, 1) and gs.league_week_reward(1, 1) > 0, "lig ödülü verildi (+%d)" % (gs.coins - c0))
	var popped: Dictionary = gs.pop_week_summary()
	ok(not popped.is_empty() and gs.week_summary.is_empty(), "özet bir kez gösteriliyor")

	# 3) Hiç oynamadan biten hafta: ödül yok
	gs.weekly_key = prev_week
	gs.weekly_points = 0
	var c1: int = gs.coins
	gs._sync_calendar_states()
	ok(gs.coins == c1 and int(gs.week_summary.get("coins", -1)) == 0, "oynanmayan haftaya ödül yok")

	# 4) Klan: kazanılmış ama açılmamış sandıklar hafta sonunda verilir
	gs.clan_id = "temple_council"
	gs.clan_name = "Test"
	gs.weekly_key = prev_week
	gs.clan_weekly_key = prev_week
	gs.weekly_points = 2000
	gs.clan_weekly_contribution = 2000
	gs.clan_claimed_chests = []
	var total_end: int = gs.get_clan_total_weekly_points(1.0)
	var expect: int = 0
	for i in range(gs.CLAN_CHEST_GOALS.size()):
		var g: Dictionary = gs.CLAN_CHEST_GOALS[i]
		if total_end >= int(g["pts"]) and 2000 >= int(g["own"]):
			expect += int(g["coins"])
	var c2: int = gs.coins
	gs._sync_calendar_states()
	ok(expect > 0, "test kurulumu: açılmamış sandık var (beklenen +%d, klan toplamı %d)" % [expect, total_end])
	ok(int(gs.week_summary.get("clan_coins", 0)) == expect and gs.coins - c2 - int(gs.week_summary.get("coins", 0)) == expect, "açılmamış klan sandıkları hafta sonunda verildi (+%d, toplam altın +%d)" % [int(gs.week_summary.get("clan_coins", 0)), gs.coins - c2])
	ok(gs.clan_claimed_chests.is_empty() and gs.clan_weekly_contribution == 0, "yeni klan haftası sıfırdan başladı")

	print("BITTI hatalar=%d" % _fails)
	quit()
	return false
