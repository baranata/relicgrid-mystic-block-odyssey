extends Node
const SafeSave := preload("res://scripts/SafeSave.gd")
## Günlük Görevler: her gün 3 görev (gün anahtarına göre seçilir, herkes için aynı
## gün aynı görevler). Görev bitince oyuncu ödülünü "AL" ile alır: sezon XP'si +
## altın. Üçü de alınınca bonus güçlendirici.
##
## Oyun ilerlemeyi report(...) ile bildirir; reklam izleme görevi YOKTUR.

signal quests_updated
signal quest_completed(text: String)

const SAVE_PATH: String = "user://daily_quests.json"
const QUESTS_PER_DAY: int = 3

## type: ilerleme türü. targets: [kolay, orta, zor]. text: %d hedefle doldurulur.
## max_type: true ise ilerleme toplanmaz, tek oyundaki en iyi değer alınır.
const POOL: Array = [
	{"type": "games", "text": "%d oyun bitir", "targets": [2, 3, 5], "xp": [60, 90, 140], "coins": [20, 30, 50]},
	{"type": "score_game", "text": "Tek oyunda %d puan yap", "targets": [800, 1500, 2500], "xp": [70, 110, 160], "coins": [25, 40, 60], "max_type": true},
	{"type": "lines", "text": "%d satır temizle", "targets": [15, 30, 50], "xp": [60, 100, 150], "coins": [20, 35, 55]},
	{"type": "combo", "text": "%d kez aynı anda 2+ satır temizle", "targets": [2, 4, 7], "xp": [70, 110, 160], "coins": [25, 40, 60]},
	{"type": "booster", "text": "%d güçlendirici kullan", "targets": [1, 2, 3], "xp": [50, 80, 110], "coins": [15, 25, 35]},
	{"type": "stage_win", "text": "%d kampanya bölümü geç", "targets": [1, 2, 3], "xp": [70, 110, 150], "coins": [25, 40, 55]},
	{"type": "daily", "text": "Günlük oyunu tamamla", "targets": [1, 1, 1], "xp": [90, 90, 90], "coins": [30, 30, 30]},
]
## Üç görevin hepsi alınınca verilen bonus.
const ALL_DONE_BONUS: Dictionary = {"booster": "bomb", "amount": 1}

var day_key: String = ""
var quests: Array = []   # [{type, text, target, progress, xp, coins, claimed}]
var bonus_claimed: bool = false


func _ready() -> void:
	_load()
	_sync_day()


# --- OKUMA ---

func get_quests() -> Array:
	_sync_day()
	return quests


func is_done(i: int) -> bool:
	return int(quests[i]["progress"]) >= int(quests[i]["target"])


func get_claimable_count() -> int:
	_sync_day()
	var n: int = 0
	for i in range(quests.size()):
		if is_done(i) and not bool(quests[i]["claimed"]):
			n += 1
	if can_claim_bonus():
		n += 1
	return n


func all_claimed() -> bool:
	for q in quests:
		if not bool(q["claimed"]):
			return false
	return quests.size() > 0


func can_claim_bonus() -> bool:
	return all_claimed() and not bonus_claimed


## Yenilenmeye kalan süre ("5 sa 12 dk").
func get_time_left_label() -> String:
	var t: Dictionary = Time.get_datetime_dict_from_system()
	var left: int = 86400 - (int(t["hour"]) * 3600 + int(t["minute"]) * 60 + int(t["second"]))
	return "%d sa %d dk" % [left / 3600, (left % 3600) / 60]


# --- İLERLEME ---

## Oyundan ilerleme bildirimi. score_game gibi max_type görevlerde amount o
## oyundaki değerdir; diğerlerinde eklenecek miktardır.
func report(type: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	_sync_day()
	var changed: bool = false
	for q in quests:
		if str(q["type"]) != type or bool(q["claimed"]):
			continue
		var was_done: bool = int(q["progress"]) >= int(q["target"])
		if was_done:
			continue
		if bool(q.get("max_type", false)):
			q["progress"] = maxi(int(q["progress"]), amount)
		else:
			q["progress"] = int(q["progress"]) + amount
		q["progress"] = mini(int(q["progress"]), int(q["target"]))
		changed = true
		if int(q["progress"]) >= int(q["target"]):
			quest_completed.emit(str(q["text"]))
	if changed:
		_save()
		quests_updated.emit()


# --- ÖDÜL ---

func _quest_tx_id(i: int) -> String:
	return "quest:%s:%d" % [day_key, i]


func _bonus_tx_id() -> String:
	return "quest_bonus:%s" % day_key


func claim(i: int) -> bool:
	_sync_day()
	if i < 0 or i >= quests.size() or not is_done(i) or bool(quests[i]["claimed"]):
		return false
	var q: Dictionary = quests[i]
	var applied: bool = GameState.apply_reward_once(_quest_tx_id(i), {"coins": int(q["coins"])}, true)
	q["claimed"] = true
	if applied:
		BattlePass.add_bonus_xp(int(q["xp"]))
	_save_now()
	quests_updated.emit()
	return applied


## Gün biterken tamamlanmış ama alınmamış görev ödüllerini oyuncu adına verir (eskiden siliniyordu).
func _auto_claim_leftovers() -> void:
	if quests.size() != QUESTS_PER_DAY:
		return
	var given: int = 0
	var any_applied: bool = false
	for i in range(quests.size()):
		var q: Dictionary = quests[i]
		if int(q["progress"]) >= int(q["target"]) and not bool(q["claimed"]):
			var applied: bool = GameState.apply_reward_once(_quest_tx_id(i), {"coins": int(q["coins"])}, false)
			q["claimed"] = true
			if applied:
				BattlePass.add_bonus_xp(int(q["xp"]))
				given += 1
				any_applied = true
	if all_claimed() and not bonus_claimed:  # elle alınmış görevlerin bonusu da kaybolmasın
		var bid: String = str(ALL_DONE_BONUS["booster"])
		if GameState.apply_reward_once(_bonus_tx_id(), {"booster": bid, "booster_amount": int(ALL_DONE_BONUS["amount"])}, false):
			any_applied = true
		bonus_claimed = true
	if any_applied:
		GameState.save_game_now()
		AnalyticsManager.log_event("quests_auto_claimed", {"count": given})


func claim_bonus() -> bool:
	if not can_claim_bonus():
		return false
	var bid: String = str(ALL_DONE_BONUS["booster"])
	var applied: bool = GameState.apply_reward_once(_bonus_tx_id(), {"booster": bid, "booster_amount": int(ALL_DONE_BONUS["amount"])}, true)
	bonus_claimed = true
	_save_now()
	quests_updated.emit()
	return applied


# --- GÜN DEĞİŞİMİ ---

func _sync_day() -> void:
	var today: String = GameState.get_today_key()
	# Saat geri alınmışsa (today < day_key) görevler sıfırlanmaz: saat hilesiyle tekrar ödül alınamasın.
	# Tarih anahtarı YYYY-AA-GG olduğu için metin karşılaştırması tarih sırasıyla aynıdır.
	if quests.size() == QUESTS_PER_DAY and today <= day_key:
		return
	_auto_claim_leftovers()
	day_key = today
	bonus_claimed = false
	quests = _generate_for_day(today)
	_save()
	quests_updated.emit()


## Gün anahtarından tohumlu seçim: aynı gün herkese aynı 3 görev, zorluk sırayla
## kolay / orta / zor. Günlük oyun görevi en fazla bir kez gelir.
func _generate_for_day(key: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("relicgrid-quests-" + key)
	var idx: Array = []
	for i in range(POOL.size()):
		idx.append(i)
	# Fisher-Yates
	for i in range(idx.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = idx[i]
		idx[i] = idx[j]
		idx[j] = tmp
	var out: Array = []
	for k in range(QUESTS_PER_DAY):
		var p: Dictionary = POOL[idx[k]]
		var tier: int = k  # 0 kolay, 1 orta, 2 zor
		var target: int = int(p["targets"][tier])
		var text: String = str(p["text"])
		if text.contains("%d"):
			text = text % target
		out.append({
			"type": str(p["type"]),
			"text": text,
			"target": target,
			"progress": 0,
			"xp": int(p["xp"][tier]),
			"coins": int(p["coins"][tier]),
			"claimed": false,
			"max_type": bool(p.get("max_type", false)),
		})
	return out


# --- KAYIT ---

## Kayıt birleştirme: aynı karede gelen kayıt istekleri tek yazmaya iner (eskiden satır temizleyen
## bir hamlede 3-4 ayrı güvenli kayıt yapılıyordu ve takılma yaratıyordu). Bekleyen kayıt
## uygulama arka plana atılınca / kapanınca / ağaçtan çıkarken hemen yazılır.
var _save_queued: bool = false


func _save() -> void:
	if _save_queued:
		return
	_save_queued = true
	_flush_queued_save.call_deferred()


func _flush_queued_save() -> void:
	if _save_queued:
		_save_now()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if _save_queued:
			_save_now()


## Hemen yazar (testler ve kritik anlar için).
func _save_now() -> void:
	_save_queued = false
	SafeSave.write_json(SAVE_PATH, {"day_key": day_key, "quests": quests, "bonus_claimed": bonus_claimed})


func _load() -> void:
	var parsed: Variant = SafeSave.read_json(SAVE_PATH)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	day_key = SafeSave.as_str(d, "day_key", "")
	bonus_claimed = SafeSave.as_bool(d, "bonus_claimed", false)
	quests = []
	var raw: Variant = d.get("quests", [])
	if typeof(raw) == TYPE_ARRAY:
		for q in raw:
			if typeof(q) == TYPE_DICTIONARY and (q as Dictionary).has("type"):  # bozuk kayıt: eksik görev atlanır, gün yeniden üretilir
				var qd: Dictionary = (q as Dictionary).duplicate()
				var q_type: String = SafeSave.as_str(qd, "type", "")
				if q_type == "":
					continue
				qd["type"] = q_type
				qd["text"] = SafeSave.as_str(qd, "text", "")
				qd["claimed"] = SafeSave.as_bool(qd, "claimed", false)
				qd["target"] = maxi(1, SafeSave.as_int(qd, "target", 1))
				qd["progress"] = maxi(0, SafeSave.as_int(qd, "progress", 0))
				qd["xp"] = maxi(0, SafeSave.as_int(qd, "xp", 0))
				qd["coins"] = maxi(0, SafeSave.as_int(qd, "coins", 0))
				qd["max_type"] = SafeSave.as_bool(qd, "max_type", false)
				quests.append(qd)
