extends SceneTree
## Geri tuşu: her ekrandan ana menüye hatasız dönülüyor, oyun kapanmıyor, oyun içinde duraklatma açılıyor.
var _f := 0
var _scenes := ["BattlePassScene", "CampaignMap", "ClanScene", "ShopScene", "WeeklyCohort"]
var _i := 0

func _back() -> void:
	get_root().propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)

func _process(_d: float) -> bool:
	_f += 1
	var gs = root.get_node("GameState")
	if _f == 2:
		gs.first_launch_done = true
		gs.endless_tutorial_done = true
		gs.clan_id = "temple_council"
		gs.clan_name = "Test"
	var step: int = _f - 5
	if step >= 0 and _i < _scenes.size():
		var phase: int = step % 20
		if phase == 0:
			change_scene_to_file("res://scenes/%s.tscn" % _scenes[_i])
		elif phase == 8:
			_back()
		elif phase == 16:
			var name: String = str(current_scene.scene_file_path) if current_scene != null else "yok"
			print(("PASS " if name.ends_with("MainMenu.tscn") else "FAIL ") + "%s ekranında geri -> %s" % [_scenes[_i], name.get_file()])
			_i += 1
		return false
	if _i == _scenes.size() and _f < 10000:
		_i += 1
		gs.active_mode = gs.PlayMode.MODE_NORMAL_ENDLESS
		change_scene_to_file("res://scenes/GameScene.tscn")
		_f = 10000
	if _f == 10020:
		_back()
	if _f == 10030:
		var gsc = current_scene
		print(("PASS " if gsc.scene_file_path.ends_with("GameScene.tscn") else "FAIL ") + "oyun içinde geri tuşu oyunu kapatmıyor/sahneden atmıyor")
		print("BITTI")
		quit()
	return false
