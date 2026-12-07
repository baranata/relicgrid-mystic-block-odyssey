extends SceneTree
## Sezon değişiminde BattlePass._sync_season <-> claim_all döngüsü var mı?
var _f := 0

func _process(_d: float) -> bool:
	_f += 1
	if _f != 3:
		return false
	var bp = root.get_node("BattlePass")
	bp.season_id = bp.get_current_season_id() + 1  # farklı sezondan kalmış oyuncu (sezon 2->1 benzetimi)
	bp.xp = 500
	print("sezon değişimi deneniyor... (önceki sezon=%d, şimdiki=%d)" % [bp.season_id, bp.get_current_season_id()])
	bp._sync_season()
	print("PASS sezon değişimi tamamlandı, yeni sezon=%d xp=%d" % [bp.season_id, bp.xp])
	quit()
	return false
