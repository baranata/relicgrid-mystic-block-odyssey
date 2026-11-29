extends Control
## Macera haritası (hamur tasarım): 100 bölüm, aşağıdan yukarı kıvrılan bir yol üstünde
## tombul yuvarlak düğmeler. Tepeler, ağaçlar ve antik sütunlar kodla çizilir;
## her 20 bölümde bir bölge (biyom) değişir. Sadece ekranda görünen kısım çizilir.

const ROW_H: float = 132.0
const TOP_PAD: float = 120.0
const BOTTOM_PAD: float = 110.0
const NODE_D: float = 84.0
const CUR_D: float = 100.0
const STAGES_PER_BIOME: int = 20

## Bölge zemin renkleri: [aydınlık, karanlık]
const BIOME_GROUND: Array = [
	[Color("#BFE3A0"), Color("#36503F")],
	[Color("#F2D7A0"), Color("#5A4A33")],
	[Color("#CFE6F2"), Color("#34485A")],
	[Color("#F4C79A"), Color("#5A3F33")],
	[Color("#D9C8F0"), Color("#433A5A")]
]

var _bg_rect: ColorRect
var _scroll: ScrollContainer
var _map: Control
var _arrow: Control
var _arrow_base: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _dark: bool = false
var _nodes: Dictionary = {}


func _ready() -> void:
	_dark = not ThemeManager.is_light_theme()
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)
	move_child(_bg_rect, 0)
	_build_ui()
	_scroll_to_stage.call_deferred(GameState.unlocked_stage)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		AudioManager.play_sfx("ui_click")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _process(delta: float) -> void:
	_time += delta
	if _arrow != null:
		_arrow.position = _arrow_base + Vector2(0, sin(_time * 4.0) * 6.0)


func _build_ui() -> void:
	var td: Dictionary = ThemeManager.get_theme_data()
	_bg_rect.color = td["bg_deep"]

	var main_vbox: VBoxContainer = $SafeMargin/MainVBox
	main_vbox.add_theme_constant_override("separation", 10)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	var back_btn := ThemeManager.make_button("", 22, "purple", 18, "back")
	back_btn.custom_minimum_size = Vector2(68, 56)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	top_bar.add_child(back_btn)
	var title_lbl := ThemeManager.make_title("MACERA", 34, "gold_light", true)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_lbl)
	var star_pill := ThemeManager.make_button("%d / 300" % GameState.get_total_stars(), 18, "amber_solid", 18, "star")
	star_pill.custom_minimum_size = Vector2(150, 56)
	star_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(star_pill)
	main_vbox.add_child(top_bar)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_map = Control.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.custom_minimum_size = Vector2(0, TOP_PAD + float(GameState.MAX_CAMPAIGN_STAGE) * ROW_H + BOTTOM_PAD)
	_map.draw.connect(_draw_map)
	_map.resized.connect(_layout_nodes)
	_scroll.add_child(_map)
	main_vbox.add_child(_scroll)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _map.queue_redraw())

	for st in range(1, GameState.MAX_CAMPAIGN_STAGE + 1):
		var node := _create_stage_node(st)
		_map.add_child(node)
		_nodes[st] = node

	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.size = Vector2(40, 40)
	_arrow.draw.connect(func() -> void:
		var pts := PackedVector2Array([Vector2(8, 4), Vector2(32, 4), Vector2(32, 16), Vector2(38, 16), Vector2(20, 36), Vector2(2, 16), Vector2(8, 16)])
		_arrow.draw_colored_polygon(PackedVector2Array(Array(pts).map(func(p: Vector2) -> Vector2: return p + Vector2(0, 3))), Color("#D99A1E"))
		_arrow.draw_colored_polygon(pts, Color("#F6CB47"))
	)
	_map.add_child(_arrow)


func _node_center(st: int) -> Vector2:
	var w: float = maxf(300.0, _map.size.x)
	var y: float = _map.custom_minimum_size.y - BOTTOM_PAD - float(st - 1) * ROW_H
	var x: float = w * 0.5 + sin(float(st - 1) * 0.85) * w * 0.27
	return Vector2(x, y)


func _layout_nodes() -> void:
	for st in _nodes.keys():
		var n: Control = _nodes[st]
		n.position = _node_center(st) - n.size * 0.5
	var cur: int = clampi(GameState.unlocked_stage, 1, GameState.MAX_CAMPAIGN_STAGE)
	_arrow_base = _node_center(cur) + Vector2(-20, -CUR_D * 0.5 - 50)
	_map.queue_redraw()


func _create_stage_node(st: int) -> Control:
	var td: Dictionary = ThemeManager.get_theme_data()
	var v: Dictionary = td.get("variants", {})
	var unlocked: bool = st <= GameState.unlocked_stage
	var current: bool = st == GameState.unlocked_stage
	var stars: int = GameState.get_stage_stars(st)
	var d: float = CUR_D if current else NODE_D

	var holder := Control.new()
	holder.size = Vector2(d, d + 26)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var col: Color
	if current:
		col = v["amber_solid"][0] if v.has("amber_solid") else Color("#F6CB47")
	elif unlocked:
		col = v["emerald"][0] if v.has("emerald") else Color("#86D39A")
	else:
		col = td["card_bg"] if not _dark else td["card_dark"]
	var btn := Button.new()
	btn.size = Vector2(d, d)
	btn.focus_mode = Control.FOCUS_NONE
	var sb := ClayArt.circle_style(col, d)
	btn.add_theme_stylebox_override("normal", sb)
	var hov: StyleBoxFlat = sb.duplicate()
	hov.bg_color = col.lightened(0.06)
	btn.add_theme_stylebox_override("hover", hov)
	var prs: StyleBoxFlat = sb.duplicate()
	prs.border_width_bottom = 2
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", sb)
	var txt_col: Color = (v["emerald"][2] if (unlocked and not current and v.has("emerald")) else (v["amber_solid"][2] if (current and v.has("amber_solid")) else td["text_dim"]))
	if unlocked:
		btn.text = str(st)
		if ThemeManager.font_display != null:
			btn.add_theme_font_override("font", ThemeManager.font_display)
		btn.add_theme_font_size_override("font_size", 36 if current else 30)
		btn.add_theme_color_override("font_color", txt_col)
		btn.add_theme_color_override("font_hover_color", txt_col)
		btn.add_theme_color_override("font_pressed_color", txt_col)
	else:
		btn.disabled = true
		btn.icon = ThemeManager.get_icon("lock")
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = false
		btn.add_theme_color_override("icon_disabled_color", td["text_dim"])
	btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_launch_stage(st)
	)
	holder.add_child(btn)

	if unlocked and not current:
		var star_row := Control.new()
		star_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star_row.position = Vector2(0, d - 6)
		star_row.size = Vector2(d, 26)
		star_row.draw.connect(func() -> void:
			for k in range(3):
				ClayArt.star(star_row, Vector2(d * 0.5 + (k - 1) * 22.0, 13 + (0 if k == 1 else -3)), 10.0, k < stars)
		)
		holder.add_child(star_row)
	if st <= 6 and unlocked:
		var tut := ThemeManager.make_label("ÖĞRETİCİ", 11, txt_col, true)
		tut.position = Vector2(0, d * 0.68)
		tut.size = Vector2(d, 14)
		tut.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tut)
	return holder


func _biome_idx(st: int) -> int:
	return clampi((st - 1) / STAGES_PER_BIOME, 0, BIOME_GROUND.size() - 1)


func _draw_map() -> void:
	var w: float = _map.size.x
	var total_h: float = _map.custom_minimum_size.y
	var top: float = float(_scroll.scroll_vertical) - 200.0
	var bot: float = float(_scroll.scroll_vertical) + maxf(_scroll.size.y, 900.0) + 200.0
	var td: Dictionary = ThemeManager.get_theme_data()
	var font: Font = ThemeManager.font_display if ThemeManager.font_display != null else ThemeDB.fallback_font

	var min_st: int = clampi(int((total_h - BOTTOM_PAD - bot) / ROW_H), 1, GameState.MAX_CAMPAIGN_STAGE)
	var max_st: int = clampi(int((total_h - BOTTOM_PAD - top) / ROW_H) + 2, 1, GameState.MAX_CAMPAIGN_STAGE)

	# Zemin: her bölümün satırı kendi bölgesinin renginde
	for st in range(min_st, max_st + 1):
		var g: Color = BIOME_GROUND[_biome_idx(st)][1 if _dark else 0]
		var cy: float = _node_center(st).y
		_map.draw_rect(Rect2(Vector2(0, cy - ROW_H * 0.5), Vector2(w, ROW_H + 1)), g, true)
	if min_st == 1:
		var g0: Color = BIOME_GROUND[0][1 if _dark else 0]
		_map.draw_rect(Rect2(Vector2(0, _node_center(1).y + ROW_H * 0.5 - 1), Vector2(w, BOTTOM_PAD + 4)), g0, true)
	if max_st == GameState.MAX_CAMPAIGN_STAGE:
		var gl: Color = BIOME_GROUND[_biome_idx(max_st)][1 if _dark else 0]
		_map.draw_rect(Rect2(Vector2(0, 0), Vector2(w, TOP_PAD)), gl, true)

	# Tepeler, ağaçlar, sütunlar (yolun uzağındaki kenarlara)
	for st in range(min_st, max_st + 1):
		var c: Vector2 = _node_center(st)
		var g: Color = BIOME_GROUND[_biome_idx(st)][1 if _dark else 0]
		var side: float = -1.0 if c.x > w * 0.5 else 1.0
		var hx: float = w * 0.5 + side * w * 0.36
		ClayArt.hill(_map, Vector2(hx, c.y + 40), w * 0.42, 46.0 + float(st % 3) * 10.0, g.darkened(0.07))
		var deco: int = (st * 7) % 5
		var dx: float = w * 0.5 + side * w * (0.30 + float(st % 4) * 0.04)
		if deco == 0 or deco == 3:
			ClayArt.tree(_map, Vector2(dx, c.y + 30), 46.0, _dark)
		elif deco == 1:
			ClayArt.column(_map, Vector2(dx, c.y + 34), 52.0, _dark)
		elif deco == 2:
			ClayArt.tree(_map, Vector2(dx - 22, c.y + 32), 34.0, _dark)
			ClayArt.tree(_map, Vector2(dx + 18, c.y + 26), 40.0, _dark)

	# Yol: kalın kum rengi şerit (gölge + dolgu)
	var pts := PackedVector2Array()
	var from_st: int = maxi(1, min_st - 1)
	var to_st: int = mini(GameState.MAX_CAMPAIGN_STAGE, max_st + 1)
	for st in range(from_st, to_st):
		var a: Vector2 = _node_center(st)
		var b: Vector2 = _node_center(st + 1)
		for k in range(10):
			var u: float = float(k) / 10.0
			var m: float = lerpf(a.y, b.y, u)
			var x: float = lerpf(a.x, b.x, u * u * (3.0 - 2.0 * u))
			pts.append(Vector2(x, m))
	pts.append(_node_center(to_st))
	var path_col: Color = Color("#F1DDB8") if not _dark else Color("#6B5A48")
	if pts.size() >= 2:
		_map.draw_polyline(pts, path_col.darkened(0.14), 40.0, true)
		_map.draw_polyline(PackedVector2Array(Array(pts).map(func(p: Vector2) -> Vector2: return p - Vector2(0, 4))), path_col, 36.0, true)

	# Bölge başlığı (her 20 bölümün başında)
	for st in range(min_st, max_st + 1):
		if (st - 1) % STAGES_PER_BIOME != 0:
			continue
		var c: Vector2 = _node_center(st)
		var name_txt: String = ThemeManager.localize(LevelGenerator.get_biome_name_for_stage(st).to_upper())
		var bw: float = 260.0
		var r := Rect2(Vector2(w * 0.5 - bw * 0.5, c.y + 62), Vector2(bw, 40))
		ClayArt.puffy(_map, r, td["card_bg"], 20.0, 5.0)
		_map.draw_string(font, Vector2(r.position.x, r.position.y + 28), name_txt, HORIZONTAL_ALIGNMENT_CENTER, bw, 20, td["gold_light"])


func _scroll_to_stage(st: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_layout_nodes()
	var c: Vector2 = _node_center(clampi(st, 1, GameState.MAX_CAMPAIGN_STAGE))
	_scroll.scroll_vertical = int(maxf(0.0, c.y - _scroll.size.y * 0.6))
	_map.queue_redraw()


func _launch_stage(stage_num: int) -> void:
	GameState.active_mode = GameState.PlayMode.CAMPAIGN
	GameState.selected_stage = clampi(stage_num, 1, GameState.MAX_CAMPAIGN_STAGE)
	GameState.campaign_page = int((GameState.selected_stage - 1) / STAGES_PER_BIOME)
	get_tree().change_scene_to_file("res://scenes/GameScene.tscn")
