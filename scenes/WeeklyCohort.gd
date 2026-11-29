extends Control
## Haftalık, Aylık ve Top Lig Ekranı: Kısa başlıklar, net ikonlar ve büyük sayılar.
## TODO: Lig sıralamaları şu an yerel simülasyon rakipleri kullanır — ileride sunucuya taşınacak.

enum LeagueScope {
	WEEKLY = 0,
	MONTHLY = 1,
	TOP_ALL = 2
}

var _scope: int = LeagueScope.WEEKLY
var _viewing_tier: int = 0
var _bg_rect: ColorRect
var _scope_buttons: Array[Button] = []
var _tier_tabs_row: HBoxContainer
var _tier_buttons: Array[Button] = []
var _timer_lbl: Label
var _rank_lbl: Label
var _pts_lbl: Label
var _rows_vbox: VBoxContainer


func _ready() -> void:
	_viewing_tier = GameState.cohort_tier_index
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)
	move_child(_bg_rect, 0)

	_build_ui()
	_refresh_standings()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		AudioManager.play_sfx("ui_click")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _build_ui() -> void:
	var td: Dictionary = ThemeManager.get_theme_data()
	_bg_rect.color = td["bg_deep"]

	var main_vbox: VBoxContainer = $SafeMargin/MainVBox
	main_vbox.add_theme_constant_override("separation", 14)

	# Üst Bar
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)

	var back_btn := ThemeManager.make_button("", 22, "stone", 14, "back")
	back_btn.custom_minimum_size = Vector2(72, 52)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	top_bar.add_child(back_btn)

	var title_lbl := ThemeManager.make_title("LİG", 34, "gold_light", true)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_lbl)

	var timer_pill := ThemeManager.make_card_panel(false, 12, 8)
	var tp_hb := HBoxContainer.new()
	tp_hb.add_theme_constant_override("separation", 6)
	tp_hb.add_child(ThemeManager.make_icon("clock", 20, "gold_light"))
	_timer_lbl = ThemeManager.make_label(GameState.get_week_remaining_label(), 18, "gold_light", true)
	tp_hb.add_child(_timer_lbl)
	timer_pill.add_child(tp_hb)
	top_bar.add_child(timer_pill)
	main_vbox.add_child(top_bar)

	# Dönem Sekmeleri: HAFTALIK / AYLIK / TOP LİG
	var scope_row := HBoxContainer.new()
	scope_row.add_theme_constant_override("separation", 8)
	_scope_buttons.clear()
	var scope_defs: Array = [
		[LeagueScope.WEEKLY, "HAFTALIK"],
		[LeagueScope.MONTHLY, "AYLIK"],
		[LeagueScope.TOP_ALL, "TOP LİG"]
	]
	for sd in scope_defs:
		var sid: int = int(sd[0])
		var sb_btn := ThemeManager.make_button(str(sd[1]), 17, "amber_solid" if sid == _scope else "stone", 12)
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb_btn.custom_minimum_size = Vector2(0, 50)
		sb_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_scope = sid
			_refresh_standings()
		)
		_scope_buttons.append(sb_btn)
		scope_row.add_child(sb_btn)
	main_vbox.add_child(scope_row)

	# 5 Lig Sekmesi (Sadece Haftalık görünümde)
	_tier_tabs_row = HBoxContainer.new()
	_tier_tabs_row.add_theme_constant_override("separation", 8)
	_tier_buttons.clear()
	for i in range(GameState.LEAGUE_TIERS.size()):
		var t_cfg: Dictionary = GameState.LEAGUE_TIERS[i]
		var tab_txt: String = str(t_cfg["name"]).to_upper()
		var tb := ThemeManager.make_button(tab_txt, 14, "gold" if i == GameState.cohort_tier_index else "stone", 10)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 46)
		var cap_i: int = i
		tb.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_viewing_tier = cap_i
			_refresh_standings()
		)
		_tier_buttons.append(tb)
		_tier_tabs_row.add_child(tb)
	main_vbox.add_child(_tier_tabs_row)

	# Özet Kartı (Sıra ve LP)
	var sum_card := ThemeManager.make_card_panel(true, 18, 12)
	var sum_hb := HBoxContainer.new()
	_rank_lbl = ThemeManager.make_label("#1", 28, "gold_light")
	_rank_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_hb.add_child(_rank_lbl)
	_pts_lbl = ThemeManager.make_label("0 LP", 28, "text_main")
	sum_hb.add_child(_pts_lbl)
	sum_card.add_child(sum_hb)
	main_vbox.add_child(sum_card)

	# Sıralama Listesi
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	_rows_vbox = VBoxContainer.new()
	_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_rows_vbox)
	main_vbox.add_child(scroll)

	# Alt Butonlar (Klan + Oyna)
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 12)

	var clan_btn := ThemeManager.make_button("KLAN", 20, "purple", 14, "trophy")
	clan_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clan_btn.custom_minimum_size = Vector2(0, 62)
	clan_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		get_tree().change_scene_to_file("res://scenes/ClanScene.tscn")
	)
	bot_row.add_child(clan_btn)

	var play_btn := ThemeManager.make_button("OYNA", 22, "gold", 14, "play")
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_btn.custom_minimum_size = Vector2(0, 62)
	play_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		GameState.active_mode = GameState.PlayMode.CAMPAIGN
		GameState.selected_stage = GameState.unlocked_stage
		get_tree().change_scene_to_file("res://scenes/GameScene.tscn")
	)
	bot_row.add_child(play_btn)
	main_vbox.add_child(bot_row)


func _refresh_standings() -> void:
	for si in range(_scope_buttons.size()):
		var is_sel: bool = (si == _scope)
		_scope_buttons[si].modulate = Color(1, 1, 1, 1.0 if is_sel else 0.72)
		var v_col: Color = Color("#F59E0B") if is_sel else ThemeManager.get_color("card_bg")
		var b_col: Color = Color("#FDE68A") if is_sel else ThemeManager.get_color("border_stone")
		_scope_buttons[si].add_theme_stylebox_override("normal", ThemeManager.make_card_style(v_col, b_col, 12, 10, 8))
		_scope_buttons[si].add_theme_color_override("font_color", Color("#140E04") if is_sel else ThemeManager.get_color("text_main"))

	_tier_tabs_row.visible = (_scope == LeagueScope.WEEKLY)

	var accent: Color = Color("#F59E0B")
	var standings: Array[Dictionary] = []

	if _scope == LeagueScope.WEEKLY:
		var tier_cfg: Dictionary = GameState.LEAGUE_TIERS[_viewing_tier]
		accent = tier_cfg["accent"]
		standings = GameState.get_cohort_standings(_viewing_tier)
		_timer_lbl.text = ThemeManager.localize(GameState.get_week_remaining_label())
		for i in range(_tier_buttons.size()):
			_tier_buttons[i].modulate = Color(1, 1, 1, 1.0 if i == _viewing_tier else 0.65)
		if _viewing_tier == GameState.cohort_tier_index:
			var my_rank: int = _find_player_rank(standings)
			_rank_lbl.text = ThemeManager.localize("%s  ·  #%d" % [str(tier_cfg["name"]).to_upper(), my_rank])
			_pts_lbl.text = "%d LP" % GameState.weekly_points
		else:
			_rank_lbl.text = ThemeManager.localize(str(tier_cfg["name"]).to_upper())
			_pts_lbl.text = "%d+ LP" % int(tier_cfg["min_pts"])
	elif _scope == LeagueScope.MONTHLY:
		accent = Color("#34D399")
		standings = GameState.get_monthly_standings()
		_timer_lbl.text = ThemeManager.localize(GameState.get_month_remaining_label())
		_rank_lbl.text = ThemeManager.localize("AYLIK  ·  #%d" % _find_player_rank(standings))
		_pts_lbl.text = "%d LP" % GameState.monthly_points
	else:
		accent = Color("#C084FC")
		standings = GameState.get_top_league_standings()
		_timer_lbl.text = ThemeManager.localize("GENEL")
		_rank_lbl.text = ThemeManager.localize("TOP LİG  ·  #%d" % _find_player_rank(standings))
		_pts_lbl.text = "%d LP" % GameState.all_time_points

	for ch in _rows_vbox.get_children():
		ch.queue_free()

	var cutoff: int = 5 if _scope != LeagueScope.TOP_ALL else 3
	for entry in standings:
		var rnk: int = int(entry["rank"])
		_rows_vbox.add_child(_create_row(entry, accent))
		if rnk == cutoff:
			var cut_txt: String = "▲ İLK 5 ▲" if cutoff == 5 else "▲ TOP 3 EFSANELER ▲"
			_rows_vbox.add_child(ThemeManager.make_label(cut_txt, 13, Color("#34D399"), true))


func _find_player_rank(standings: Array[Dictionary]) -> int:
	for e in standings:
		if bool(e["is_player"]):
			return int(e["rank"])
	return standings.size()


func _create_row(entry: Dictionary, tier_accent: Color) -> PanelContainer:
	var is_me: bool = bool(entry["is_player"])
	var rnk: int = int(entry["rank"])
	var td: Dictionary = ThemeManager.get_theme_data()

	var bg_col: Color = ThemeManager.variant_bg("amber_solid", Color("#2D210B")) if is_me else td["card_bg"]
	var border_col: Color = td["border_gold"] if is_me else (Color("#236349") if rnk <= 5 else td["border_stone"])

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeManager.make_card_style(bg_col, border_col, 12, 14, 10))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)

	var rank_col: Color = td["gold_light"] if rnk <= 3 else (Color("#34D399") if rnk <= 5 else td["text_dim"])
	var r_lbl := ThemeManager.make_label("#%d" % rnk, 20, rank_col)
	r_lbl.custom_minimum_size = Vector2(52, 0)
	hb.add_child(r_lbl)

	var badge := Control.new()
	badge.custom_minimum_size = Vector2(34, 34)
	var bseed: int = int(entry.get("badge_seed", 1))
	badge.draw.connect(func() -> void:
		var pal_id: String = str(PieceLibrary.PALETTE_ORDER[posmod(bseed, PieceLibrary.PALETTE_ORDER.size())])
		PieceLibrary.draw_relic_tile(badge, Rect2(Vector2(1, 1), Vector2(32, 32)), pal_id, bseed % 6, 1.0, 0.5 if is_me else 0.0)
	)
	hb.add_child(badge)

	var n_lbl := ThemeManager.make_label(str(entry["name"]), 18, "gold_light" if is_me else "text_main")
	n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(n_lbl)

	hb.add_child(ThemeManager.make_label("%d" % int(entry["points"]), 22, td["gold_light"] if is_me else tier_accent))
	panel.add_child(hb)
	return panel
