extends Control
## Sezon (Battle Pass) ekranı: Zümrüt tapınak taş duvarı, parlayan rünler,
## aşağıdan yukarı tırmanan sarmaşık-halat, taş/ahşap ödül tabletleri ve
## kilitli Premium zincir-kilit görselleriyle interaktif sezon yolu.

const BOOSTER_NAMES: Dictionary = {"hammer": "Çekiç", "rotate": "Döndür", "refresh": "Yenile", "bomb": "Bomba"}
const BOOSTER_ICON: Dictionary = {"hammer": "hammer", "rotate": "rotate", "refresh": "refresh", "bomb": "bomb"}

const ROW_H: float = 152.0
const TOP_PAD: float = 96.0
const BOTTOM_PAD: float = 104.0
const SWAY_X: float = 16.0
const CARD_W: float = 248.0
const CARD_H: float = 98.0

var _bg_canvas: Control
var _tier_lbl: Label
var _xp_lbl: Label
var _xp_bar_canvas: Control
var _premium_btn: Button
var _scroll: ScrollContainer
var _track_canvas: Control
var _toast_lbl: Label
var _toast_tween: Tween = null

var _time_acc: float = 0.0
var _claimable_nodes: Array = []   # [{btn: Button, base_y: float, phase: float}]
var _card_overlays: Array = []     # [Control] — canlı parıltı/halka çizimi için
var _free_btns: Dictionary = {}    # {tier: Button}
var _prem_btns: Dictionary = {}    # {tier: Button}
var _summit_lbl: Label = null
var _initial_scroll_done: bool = false


func _ready() -> void:
	_bg_canvas = Control.new()
	_bg_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_canvas.draw.connect(_draw_stone_wall_backdrop)
	add_child(_bg_canvas)
	move_child(_bg_canvas, 0)

	_build_ui()
	BattlePass.pass_updated.connect(_on_pass_updated)
	_refresh()
	_scroll_to_current_tier.call_deferred(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		AudioManager.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _process(delta: float) -> void:
	_time_acc += delta
	if _bg_canvas != null and is_instance_valid(_bg_canvas):
		_bg_canvas.queue_redraw()
	if _track_canvas != null and is_instance_valid(_track_canvas):
		_track_canvas.queue_redraw()
	if _xp_bar_canvas != null and is_instance_valid(_xp_bar_canvas):
		_xp_bar_canvas.queue_redraw()

	for ov in _card_overlays:
		if is_instance_valid(ov):
			ov.queue_redraw()

	# Alınabilir ödüller hafifçe süzülür ve nefes alır
	for entry in _claimable_nodes:
		var btn: Button = entry["btn"]
		if not is_instance_valid(btn):
			continue
		var phase: float = float(entry["phase"])
		var base_y: float = float(entry["base_y"])
		btn.position.y = base_y + sin(_time_acc * 3.2 + phase) * 3.0
		var s: float = 1.0 + 0.022 * (0.5 + 0.5 * sin(_time_acc * 4.0 + phase))
		btn.pivot_offset = btn.size * 0.5
		btn.scale = Vector2(s, s)


func _build_ui() -> void:
	var main_vbox: VBoxContainer = $SafeMargin/MainVBox
	main_vbox.add_theme_constant_override("separation", 10)

	# 1) Üst Bar (Taş Geri Butonu | Altın SEZON Başlığı | Süre Hapı)
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)

	var back_btn := _make_moss_stone_button("", 22, "back")
	back_btn.custom_minimum_size = Vector2(64, 54)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	top_bar.add_child(back_btn)

	var title_lbl := ThemeManager.make_title("SEZON %d" % (BattlePass.season_id % 1000 + 1), 38, "gold_light", true)
	title_lbl.add_theme_color_override("font_outline_color", Color("#08140F"))
	title_lbl.add_theme_constant_override("outline_size", 5)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_lbl)

	var timer_pill := PanelContainer.new()
	timer_pill.add_theme_stylebox_override("panel", _make_stone_slab_style(Color("#1A2D25"), Color("#3D584B"), 16, 14, 8))
	var tp_hb := HBoxContainer.new()
	tp_hb.add_theme_constant_override("separation", 6)
	tp_hb.add_child(ThemeManager.make_icon("clock", 20, "gold_light"))
	tp_hb.add_child(ThemeManager.make_label("%d gün" % BattlePass.get_days_left(), 18, "gold_light", true))
	timer_pill.add_child(tp_hb)
	top_bar.add_child(timer_pill)
	main_vbox.add_child(top_bar)

	# 2) Yosunlu Taş İlerleme Kartı
	var prog_card := PanelContainer.new()
	prog_card.add_theme_stylebox_override("panel", _make_stone_slab_style(Color("#1A2B23"), Color("#7B6037"), 18, 18, 14))
	var prog_vb := VBoxContainer.new()
	prog_vb.add_theme_constant_override("separation", 10)

	var prog_hb := HBoxContainer.new()
	prog_hb.add_theme_constant_override("separation", 10)
	_tier_lbl = ThemeManager.make_title("", 28, "gold_light", false)
	_tier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_hb.add_child(_tier_lbl)
	_xp_lbl = ThemeManager.make_label("", 20, "text_main")
	prog_hb.add_child(_xp_lbl)
	prog_vb.add_child(prog_hb)

	# Parlayan uçlu altın XP çubuğu
	_xp_bar_canvas = Control.new()
	_xp_bar_canvas.custom_minimum_size = Vector2(0, 18)
	_xp_bar_canvas.draw.connect(_draw_glowing_xp_bar)
	prog_vb.add_child(_xp_bar_canvas)

	var action_hb := HBoxContainer.new()
	action_hb.add_theme_constant_override("separation", 10)

	_premium_btn = _make_rune_gold_button("PREMIUM AÇ", 21)
	_premium_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_premium_btn.custom_minimum_size = Vector2(0, 56)
	_premium_btn.pressed.connect(func() -> void:
		if BattlePass.purchase_premium():
			AudioManager.play_purchase()
			_show_toast("PREMIUM AÇILDI!", Color("#FDE68A"))
	)
	action_hb.add_child(_premium_btn)

	var focus_btn := _make_moss_stone_button("KADEMEM", 18)
	focus_btn.custom_minimum_size = Vector2(138, 56)
	focus_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_scroll_to_current_tier(false)
	)
	action_hb.add_child(focus_btn)
	prog_vb.add_child(action_hb)

	prog_card.add_child(prog_vb)
	main_vbox.add_child(prog_card)

	# 3) Sütun Başlıkları (ÜCRETSİZ | ▲ YOL | PREMIUM)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var h1 := ThemeManager.make_label("ÜCRETSİZ", 16, "text_dim", true)
	h1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h1)
	var h0 := ThemeManager.make_label("▲ YOL", 16, "gold_light", true)
	h0.custom_minimum_size = Vector2(104, 0)
	head.add_child(h0)
	var h2 := ThemeManager.make_label("PREMIUM", 16, "gold_light", true)
	h2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h2)
	main_vbox.add_child(head)

	# 4) Aşağıdan Yukarı Tırmanan Sarmaşık-Halat Yolu
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	_track_canvas = Control.new()
	_track_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_track_canvas.custom_minimum_size = Vector2(660, TOP_PAD + float(BattlePass.TIER_COUNT) * ROW_H + BOTTOM_PAD)
	_track_canvas.draw.connect(_draw_rope_track)
	_track_canvas.resized.connect(_layout_track_nodes)
	_scroll.add_child(_track_canvas)
	main_vbox.add_child(_scroll)

	# Yüzen bildirim etiketi
	_toast_lbl = ThemeManager.make_title("", 26, "gold_light", true)
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_left = -260
	_toast_lbl.offset_right = 260
	_toast_lbl.offset_top = 128
	_toast_lbl.offset_bottom = 172
	_toast_lbl.add_theme_color_override("font_outline_color", Color("#06100C"))
	_toast_lbl.add_theme_constant_override("outline_size", 6)
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl.z_index = 30
	_toast_lbl.modulate.a = 0.0
	add_child(_toast_lbl)


# --- STİL YARDIMCILARI ---

func _make_stone_slab_style(bg_col: Color, border_col: Color, radius: int, pad_h: int, pad_v: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 7
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _make_moss_stone_button(txt: String, font_sz: int, icon_name: String = "") -> Button:
	var b := ThemeManager.make_button(txt, font_sz, "stone", 16, icon_name)
	var normal_sb := _make_stone_slab_style(Color("#24392F"), Color("#4B6858"), 16, 12, 8)
	var hover_sb: StyleBoxFlat = normal_sb.duplicate()
	hover_sb.bg_color = Color("#2D473B")
	hover_sb.border_color = Color("#F59E0B")
	var pressed_sb: StyleBoxFlat = normal_sb.duplicate()
	pressed_sb.bg_color = Color("#1B2D25")
	pressed_sb.border_width_bottom = 3
	b.add_theme_stylebox_override("normal", normal_sb)
	b.add_theme_stylebox_override("hover", hover_sb)
	b.add_theme_stylebox_override("pressed", pressed_sb)
	return b


func _make_rune_gold_button(txt: String, font_sz: int) -> Button:
	var b := ThemeManager.make_button(txt, font_sz, "amber_solid", 14, "star")
	var normal_sb := _make_stone_slab_style(Color("#5C3A16"), Color("#D69E45"), 14, 16, 8)
	normal_sb.shadow_color = Color(0.96, 0.62, 0.04, 0.25)
	normal_sb.shadow_size = 8
	var hover_sb: StyleBoxFlat = normal_sb.duplicate()
	hover_sb.bg_color = Color("#73491B")
	hover_sb.border_color = Color("#FDE68A")
	var pressed_sb: StyleBoxFlat = normal_sb.duplicate()
	pressed_sb.bg_color = Color("#4A2E10")
	pressed_sb.border_width_bottom = 3
	b.add_theme_stylebox_override("normal", normal_sb)
	b.add_theme_stylebox_override("hover", hover_sb)
	b.add_theme_stylebox_override("pressed", pressed_sb)
	b.add_theme_color_override("font_color", Color("#FEF08A"))
	return b


# --- ARKA PLAN: ZÜMRÜT TAŞ DUVAR + PARLAYAN RÜNLER ---

func _draw_stone_wall_backdrop() -> void:
	var sz: Vector2 = _bg_canvas.size
	_bg_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color("#0A1A14"), true)

	# Taş blok duvar örgüsü
	var brick_h: float = 96.0
	var brick_w: float = 160.0
	var rows: int = int(ceil(sz.y / brick_h)) + 1
	var cols: int = int(ceil(sz.x / brick_w)) + 2
	for r in range(rows):
		var x_off: float = -brick_w * 0.5 if (r % 2 == 1) else 0.0
		var y: float = float(r) * brick_h
		for c in range(cols):
			var x: float = x_off + float(c) * brick_w
			var seed_v: int = (r * 31 + c * 17) % 5
			var tone: float = 0.02 * float(seed_v)
			var block_col := Color(0.06 + tone * 0.5, 0.14 + tone, 0.11 + tone * 0.7, 1.0)
			var rect := Rect2(Vector2(x + 3.0, y + 3.0), Vector2(brick_w - 6.0, brick_h - 6.0))
			_bg_canvas.draw_rect(rect, block_col, true)
			# Üst hafif taş pahı
			_bg_canvas.draw_line(
				Vector2(rect.position.x + 2.0, rect.position.y + 1.0),
				Vector2(rect.end.x - 2.0, rect.position.y + 1.0),
				Color(0.22, 0.42, 0.34, 0.22), 1.5
			)
			# Alt gölge derzi
			_bg_canvas.draw_line(
				Vector2(rect.position.x, rect.end.y),
				Vector2(rect.end.x, rect.end.y),
				Color(0.02, 0.06, 0.04, 0.70), 2.0
			)

	# Kenar vinyeti (orta yolu öne çıkarır)
	_bg_canvas.draw_rect(Rect2(Vector2(0, 0), Vector2(28, sz.y)), Color(0.02, 0.05, 0.04, 0.45), true)
	_bg_canvas.draw_rect(Rect2(Vector2(sz.x - 28, 0), Vector2(28, sz.y)), Color(0.02, 0.05, 0.04, 0.45), true)

	# Hafifçe parlayıp sönen camgöbeği vektör rünler (her cihazda eksiksiz çizilir)
	for i in range(18):
		var rx: float = fmod(float(i * 197 + 63), maxf(100.0, sz.x - 80.0)) + 40.0
		var ry: float = fmod(float(i * 149 + 220), maxf(200.0, sz.y - 260.0)) + 210.0
		var glow: float = 0.24 + 0.36 * (0.5 + 0.5 * sin(_time_acc * 1.9 + float(i) * 1.15))
		PieceLibrary.draw_rune_glyph(_bg_canvas, Vector2(rx, ry), 11.0, i, Color(0.24, 0.96, 0.84, glow))


func _draw_glowing_xp_bar() -> void:
	var sz: Vector2 = _xp_bar_canvas.size
	var r_bg := Rect2(Vector2.ZERO, sz)
	_xp_bar_canvas.draw_rect(r_bg, Color("#0A1410"), true)
	_xp_bar_canvas.draw_rect(r_bg, Color("#3B4D43"), false, 2.0)

	var ratio: float = 1.0 if BattlePass.get_tier() >= BattlePass.TIER_COUNT else clampf(float(BattlePass.get_xp_into_tier()) / float(BattlePass.XP_PER_TIER), 0.0, 1.0)
	var fill_w: float = maxf(8.0, (sz.x - 4.0) * ratio)
	if ratio > 0.005:
		var r_fill := Rect2(Vector2(2.0, 2.0), Vector2(fill_w, sz.y - 4.0))
		_xp_bar_canvas.draw_rect(r_fill, Color("#D97706"), true)
		_xp_bar_canvas.draw_rect(Rect2(Vector2(2.0, 2.0), Vector2(fill_w, (sz.y - 4.0) * 0.48)), Color("#FBBF24"), true)
		# Parlayan sıcak uç
		var tip := Vector2(2.0 + fill_w, sz.y * 0.5)
		var pulse: float = 0.5 + 0.5 * sin(_time_acc * 4.5)
		_xp_bar_canvas.draw_circle(tip, 12.0 + pulse * 3.0, Color(0.99, 0.78, 0.22, 0.35))
		_xp_bar_canvas.draw_circle(tip, 6.0, Color(1.0, 0.97, 0.82, 0.92))


# --- GÜNCELLEME & KART YERLEŞİMİ ---

func _on_pass_updated() -> void:
	var prev_scroll: int = _scroll.scroll_vertical
	_refresh()
	if _initial_scroll_done:
		_scroll.set_deferred("scroll_vertical", prev_scroll)


func _refresh() -> void:
	var tier: int = BattlePass.get_tier()
	_tier_lbl.text = "KADEME %d / %d" % [tier, BattlePass.TIER_COUNT]
	if tier >= BattlePass.TIER_COUNT:
		_xp_lbl.text = "MAKS"
	else:
		_xp_lbl.text = "%d / %d XP" % [BattlePass.get_xp_into_tier(), BattlePass.XP_PER_TIER]

	if BattlePass.premium:
		_premium_btn.text = "PREMIUM AKTİF"
		_premium_btn.icon = ThemeManager.get_icon("check")
		_premium_btn.disabled = true
	else:
		_premium_btn.text = "PREMIUM AÇ"
		_premium_btn.icon = ThemeManager.get_icon("star")
		_premium_btn.disabled = false

	_rebuild_track_nodes()
	_track_canvas.queue_redraw()


func _get_tier_knot(t: int) -> Vector2:
	var w: float = maxf(660.0, _track_canvas.size.x)
	var total_h: float = _track_canvas.custom_minimum_size.y
	var y: float = total_h - BOTTOM_PAD - float(t - 1) * ROW_H
	var x: float = w * 0.5 + sin(float(t - 1) * 0.78) * SWAY_X
	return Vector2(x, y)


func _rebuild_track_nodes() -> void:
	_claimable_nodes.clear()
	_card_overlays.clear()
	_free_btns.clear()
	_prem_btns.clear()
	_summit_lbl = null

	# remove_child + queue_free: isim çakışması ve kaybolma bug'ını tamamen önler
	for ch in _track_canvas.get_children():
		_track_canvas.remove_child(ch)
		ch.queue_free()

	var total_h: float = TOP_PAD + float(BattlePass.TIER_COUNT) * ROW_H + BOTTOM_PAD
	_track_canvas.custom_minimum_size = Vector2(660, total_h)

	_summit_lbl = ThemeManager.make_title("★  SEZON ZİRVESİ  ★", 24, "gold_light", true)
	_summit_lbl.size = Vector2(400, 36)
	_track_canvas.add_child(_summit_lbl)

	for t in range(1, BattlePass.TIER_COUNT + 1):
		var free_btn := _create_reward_card(t, false)
		_track_canvas.add_child(free_btn)
		_free_btns[t] = free_btn

		var prem_btn := _create_reward_card(t, true)
		_track_canvas.add_child(prem_btn)
		_prem_btns[t] = prem_btn

	_layout_track_nodes()


func _layout_track_nodes() -> void:
	if _track_canvas == null or _free_btns.is_empty():
		return
	var w: float = maxf(660.0, _track_canvas.size.x)
	var card_w: float = minf(CARD_W, (w - 134.0) * 0.5)

	if _summit_lbl != null and is_instance_valid(_summit_lbl):
		_summit_lbl.position = Vector2((w - _summit_lbl.size.x) * 0.5, 22.0)

	_claimable_nodes.clear()
	for t in range(1, BattlePass.TIER_COUNT + 1):
		var knot: Vector2 = _get_tier_knot(t)
		var free_btn: Button = _free_btns.get(t, null)
		var prem_btn: Button = _prem_btns.get(t, null)

		if free_btn != null and is_instance_valid(free_btn):
			free_btn.size = Vector2(card_w, CARD_H)
			free_btn.position = Vector2(6.0, knot.y - CARD_H * 0.5)
			if BattlePass.can_claim(t, false):
				_claimable_nodes.append({"btn": free_btn, "base_y": free_btn.position.y, "phase": float(t) * 0.6})

		if prem_btn != null and is_instance_valid(prem_btn):
			prem_btn.size = Vector2(card_w, CARD_H)
			prem_btn.position = Vector2(w - card_w - 6.0, knot.y - CARD_H * 0.5)
			if BattlePass.can_claim(t, true):
				_claimable_nodes.append({"btn": prem_btn, "base_y": prem_btn.position.y, "phase": float(t) * 0.6 + 1.4})


func _create_reward_card(t: int, is_premium_track: bool) -> Button:
	var reward: Dictionary = BattlePass.get_reward(t, is_premium_track)
	var label: String = _describe_reward(reward)
	var claimed: bool = BattlePass.is_claimed(t, is_premium_track)
	var claimable: bool = BattlePass.can_claim(t, is_premium_track)
	var locked_premium: bool = is_premium_track and not BattlePass.premium

	var icon_name: String = "check" if claimed else _reward_icon(reward)
	var display_txt: String = ("AL · " + label) if claimable else label

	var btn := Button.new()
	btn.text = display_txt
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.clip_text = true
	btn.add_theme_font_size_override("font_size", 20 if claimable else 19)

	# Kart gövdesi: Sol = Yosunlu Taş Tablet, Sağ = Koyu Ahşap Levha
	var bg_col: Color
	var border_col: Color
	var txt_col: Color = Color("#F3EFE6")

	if claimable:
		bg_col = Color("#3F3112")
		border_col = Color("#FDE047")
		txt_col = Color("#FEF9C3")
	elif claimed:
		bg_col = Color("#162B22")
		border_col = Color("#34D399")
		txt_col = Color("#D1FAE5")
	elif is_premium_track:
		bg_col = Color("#291A12")
		border_col = Color("#4E3524")
		txt_col = Color("#D8C5B0") if not locked_premium else Color("#B5A28E")
	else:
		bg_col = Color("#23362C")
		border_col = Color("#466153")
		txt_col = Color("#E7E5DC")

	var sb := _make_stone_slab_style(bg_col, border_col, 14, 14, 10)
	if claimable:
		sb.shadow_color = Color(0.98, 0.75, 0.14, 0.55)
		sb.shadow_size = 14
		sb.shadow_offset = Vector2(0, 0)
	var hover_sb: StyleBoxFlat = sb.duplicate()
	hover_sb.bg_color = bg_col.lightened(0.08)
	var pressed_sb: StyleBoxFlat = sb.duplicate()
	pressed_sb.bg_color = bg_col.darkened(0.08)
	pressed_sb.border_width_bottom = 3

	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", Color("#FEF08A"))
	btn.add_theme_color_override("font_pressed_color", Color("#FEF08A"))

	btn.icon = ThemeManager.get_icon(icon_name)
	btn.add_theme_constant_override("icon_max_width", 36 if ThemeManager.is_full_color_icon(icon_name) else 30)
	btn.add_theme_constant_override("h_separation", 10)
	var icon_col: Color = Color.WHITE if ThemeManager.is_full_color_icon(icon_name) else (Color("#4ADE80") if claimed else Color("#D6D3C9"))
	for st in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		btn.add_theme_color_override(st, icon_col)

	ThemeManager.attach_press_tween(btn)

	# Kart üzeri özel sanatsal detay katmanı (yosun, ahşap damarı, zincir-kilit, yeşil rün halkası, altın kıvılcımlar)
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(func() -> void:
		_draw_card_art_overlay(overlay, t, is_premium_track, claimed, claimable, locked_premium)
	)
	btn.add_child(overlay)
	if claimable or claimed:
		_card_overlays.append(overlay)

	btn.pressed.connect(func() -> void:
		if BattlePass.can_claim(t, is_premium_track):
			var spawn_pos: Vector2 = btn.global_position + btn.size * 0.5
			if BattlePass.claim(t, is_premium_track):
				AudioManager.play_purchase()
				_spawn_claim_pop("+" + label, spawn_pos)
		elif BattlePass.is_claimed(t, is_premium_track):
			AudioManager.play_ui_click()
		elif is_premium_track and not BattlePass.premium:
			AudioManager.play_invalid()
			_shake_control(btn)
			_show_toast("Önce Premium Pass aç!", Color("#FCD34D"))
		else:
			AudioManager.play_invalid()
			_shake_control(btn)
			_show_toast("Kademe %d için oyun oyna!" % t, Color("#9BB0A5"))
	)
	return btn


func _draw_card_art_overlay(ov: Control, t: int, is_premium: bool, claimed: bool, claimable: bool, locked_premium: bool) -> void:
	var sz: Vector2 = ov.size
	var font: Font = ThemeManager.font_display if ThemeManager.font_display != null else ThemeDB.fallback_font

	if is_premium:
		# Ahşap yatay damar çizgileri
		for line_i in range(1, 4):
			var ly: float = sz.y * (float(line_i) * 0.25)
			ov.draw_line(Vector2(8.0, ly), Vector2(sz.x - 8.0, ly), Color(0.08, 0.04, 0.02, 0.35), 1.5)
	else:
		# Sol üstte hafif yosun kümesi (taş tablet hissi)
		ov.draw_rect(Rect2(Vector2(16.0, 2.0), Vector2(46.0, 5.0)), Color(0.28, 0.52, 0.24, 0.65), true)
		ov.draw_rect(Rect2(Vector2(24.0, 6.0), Vector2(24.0, 3.0)), Color(0.22, 0.44, 0.19, 0.50), true)
		# Sağ kenarda silik oyma vektör rünler
		var r_col: Color = Color(0.99, 0.85, 0.35, 0.65) if claimable else (Color(0.20, 0.90, 0.65, 0.50) if claimed else Color(0.75, 0.82, 0.72, 0.24))
		PieceLibrary.draw_rune_glyph(ov, Vector2(sz.x - 16.0, 28.0), 6.5, t, r_col)
		PieceLibrary.draw_rune_glyph(ov, Vector2(sz.x - 16.0, sz.y - 26.0), 6.5, t + 3, r_col)

	# ALINDI: Parlayan zümrüt rün çemberi
	if claimed:
		var c: Vector2 = sz * 0.5
		var p: float = 0.5 + 0.5 * sin(_time_acc * 2.8 + float(t))
		ov.draw_arc(c, 33.0, 0.0, TAU, 36, Color(0.18, 0.92, 0.62, 0.25 + 0.18 * p), 5.0, true)
		ov.draw_arc(c, 33.0, 0.0, TAU, 36, Color(0.42, 0.98, 0.76, 0.55), 2.0, true)

	# ALINABİLİR: Altın dış parıltı + uçuşan kıvılcımlar
	if claimable:
		var p: float = 0.5 + 0.5 * sin(_time_acc * 4.5 + float(t))
		ov.draw_rect(Rect2(Vector2(2, 2), sz - Vector2(4, 4)), Color(0.99, 0.88, 0.35, 0.35 + 0.30 * p), false, 3.0)
		for s in range(6):
			var ang: float = _time_acc * 1.4 + float(s) * (TAU / 6.0)
			var sx: float = sz.x * 0.5 + cos(ang) * (sz.x * 0.44)
			var sy: float = sz.y * 0.5 + sin(ang * 1.3) * (sz.y * 0.40)
			var alpha: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time_acc * 5.0 + float(s) * 2.1))
			ov.draw_circle(Vector2(sx, sy), 3.2, Color(1.0, 0.95, 0.60, alpha))

	# KİLİTLİ PREMIUM: Çapraz paslı zincirler + ortada pirinç asma kilit
	if locked_premium:
		var p_tl := Vector2(10.0, 10.0)
		var p_tr := Vector2(sz.x - 10.0, 10.0)
		var p_bl := Vector2(10.0, sz.y - 10.0)
		var p_br := Vector2(sz.x - 10.0, sz.y - 10.0)
		_draw_chain_line(ov, p_tl, p_br)
		_draw_chain_line(ov, p_bl, p_tr)

		# Merkezde pirinç asma kilit
		var mc: Vector2 = sz * 0.5
		ov.draw_arc(mc + Vector2(0, -10), 9.0, PI, TAU, 16, Color("#9A7B4F"), 3.5, true)
		ov.draw_rect(Rect2(mc + Vector2(-13, -10), Vector2(26, 22)), Color("#3B2814"), true)
		ov.draw_rect(Rect2(mc + Vector2(-11, -8), Vector2(22, 18)), Color("#B88940"), true)
		ov.draw_rect(Rect2(mc + Vector2(-13, -10), Vector2(26, 22)), Color("#E5C07B"), false, 1.8)
		ov.draw_circle(mc + Vector2(0, -1), 3.0, Color("#24170B"))
		ov.draw_line(mc + Vector2(0, 0), mc + Vector2(0, 6), Color("#24170B"), 2.2)


func _draw_chain_line(ov: Control, a: Vector2, b: Vector2) -> void:
	var dir: Vector2 = b - a
	var dist: float = dir.length()
	var steps: int = maxi(4, int(dist / 16.0))
	ov.draw_line(a, b, Color(0.05, 0.03, 0.02, 0.72), 9.0, true)
	for i in range(steps):
		var u0: float = float(i) / float(steps)
		var u1: float = float(i + 1) / float(steps)
		var p0: Vector2 = a.lerp(b, u0)
		var p1: Vector2 = a.lerp(b, u1)
		var col: Color = Color("#6E4E37") if (i % 2 == 0) else Color("#4A3322")
		ov.draw_line(p0, p1, col, 5.2 if (i % 2 == 0) else 3.4, true)
		ov.draw_circle(p0.lerp(p1, 0.5), 2.0, Color(0.75, 0.56, 0.38, 0.55))


# --- ORTA YOL: SARMAŞIKLI HALAT + YEŞİL YAPRAKLAR + DÖNEN RÜN HALKASI ---

func _draw_rope_track() -> void:
	var w: float = maxf(660.0, _track_canvas.size.x)
	var card_w: float = minf(CARD_W, (w - 134.0) * 0.5)
	var cur_tier: int = BattlePass.get_tier()
	var frac: float = float(BattlePass.get_xp_into_tier()) / float(BattlePass.XP_PER_TIER)
	if cur_tier >= BattlePass.TIER_COUNT:
		frac = 0.0
	var exact_tier: float = clampf(float(cur_tier) + frac, 0.0, float(BattlePass.TIER_COUNT))

	# 1) Düğüm noktaları (aşağıdan yukarı: Kademe 0 taban -> Kademe 30)
	var knots: PackedVector2Array = PackedVector2Array()
	knots.append(_get_tier_knot(1) + Vector2(0.0, 56.0))
	for t in range(1, BattlePass.TIER_COUNT + 1):
		knots.append(_get_tier_knot(t))

	var rope_pts: PackedVector2Array = PackedVector2Array()
	var seg_samples: int = 10
	for i in range(knots.size() - 1):
		var a: Vector2 = knots[i]
		var b: Vector2 = knots[i + 1]
		var mid_y: float = (a.y + b.y) * 0.5
		var c1 := Vector2(a.x, mid_y)
		var c2 := Vector2(b.x, mid_y)
		for s in range(seg_samples):
			rope_pts.append(_cubic_bezier(a, c1, c2, b, float(s) / float(seg_samples)))
	rope_pts.append(knots[knots.size() - 1])

	# 2) İki örülü organik sarmaşık/kök gövdesi + minik yeşil yapraklar
	var strand_a := PackedVector2Array()
	var strand_b := PackedVector2Array()
	for i in range(rope_pts.size()):
		var p: Vector2 = rope_pts[i]
		var wave: float = sin(float(i) * 0.38) * 7.5
		strand_a.append(p + Vector2(wave, 0.0))
		strand_b.append(p - Vector2(wave * 0.85, 0.0))

	_track_canvas.draw_polyline(rope_pts, Color(0.02, 0.05, 0.03, 0.85), 22.0, true)
	_track_canvas.draw_polyline(strand_a, Color("#3B2818"), 11.0, true)
	_track_canvas.draw_polyline(strand_a, Color("#5C4026"), 5.5, true)
	_track_canvas.draw_polyline(strand_b, Color("#2F2014"), 9.5, true)
	_track_canvas.draw_polyline(strand_b, Color("#4D3621"), 4.2, true)

	# Sarmaşık yaprakları (hafif rüzgarla sallanan)
	for i in range(3, rope_pts.size() - 2, 4):
		var p: Vector2 = rope_pts[i]
		var side: float = 1.0 if ((i / 4) % 2 == 0) else -1.0
		var sway: float = sin(_time_acc * 2.2 + float(i) * 0.4) * 2.2
		var leaf_tip: Vector2 = p + Vector2(side * (13.0 + sway), -5.0)
		var leaf_mid: Vector2 = p + Vector2(side * 7.0, 2.0)
		_track_canvas.draw_line(p + Vector2(side * 4.0, 0.0), leaf_tip, Color("#3E7C35"), 4.5, true)
		_track_canvas.draw_circle(leaf_mid, 3.5, Color("#5CA844"))

	# 3) Tırmanılmış canlı zümrüt -> altın enerji akışı
	var total_segs: float = float(knots.size() - 1)
	var active_ratio: float = clampf(exact_tier / total_segs, 0.0, 1.0)
	if active_ratio > 0.001:
		var max_f: float = active_ratio * float(rope_pts.size() - 1)
		var max_i: int = int(floor(max_f))
		var lit_pts := PackedVector2Array()
		for i in range(max_i + 1):
			lit_pts.append(rope_pts[i])
		var tip_pos: Vector2 = rope_pts[max_i]
		if max_i < rope_pts.size() - 1:
			tip_pos = rope_pts[max_i].lerp(rope_pts[max_i + 1], max_f - float(max_i))
			lit_pts.append(tip_pos)

		if lit_pts.size() >= 2:
			_track_canvas.draw_polyline(lit_pts, Color(0.20, 0.90, 0.62, 0.30), 18.0, true)
			_track_canvas.draw_polyline(lit_pts, Color("#34D399"), 7.5, true)
			_track_canvas.draw_polyline(lit_pts, Color("#FEF08A"), 3.2, true)

			# Yukarı akan enerji kıvılcımları
			var bead_count: int = maxi(3, int(exact_tier * 1.6))
			for b in range(bead_count):
				var phase: float = fmod(_time_acc * 0.45 + float(b) / float(bead_count), 1.0)
				var idx_f: float = phase * float(lit_pts.size() - 1)
				var bi: int = clampi(int(idx_f), 0, lit_pts.size() - 2)
				var bpos: Vector2 = lit_pts[bi].lerp(lit_pts[bi + 1], idx_f - float(bi))
				_track_canvas.draw_circle(bpos, 6.0, Color(0.99, 0.92, 0.52, 0.55))
				_track_canvas.draw_circle(bpos, 2.8, Color(1.0, 0.99, 0.88, 0.95))

		var tip_pulse: float = 0.5 + 0.5 * sin(_time_acc * 4.8)
		_track_canvas.draw_circle(tip_pos, 14.0 + tip_pulse * 5.0, Color(0.98, 0.78, 0.22, 0.34))
		_track_canvas.draw_circle(tip_pos, 7.5, Color("#FEF08A"))

	# 4) Her kademenin sol/sağ bağları ve taş madalyonu
	var font: Font = ThemeManager.font_display if ThemeManager.font_display != null else ThemeDB.fallback_font
	var pulse_global: float = 0.5 + 0.5 * sin(_time_acc * 4.0)

	for t in range(1, BattlePass.TIER_COUNT + 1):
		var knot: Vector2 = _get_tier_knot(t)
		var reached: bool = t <= cur_tier
		var is_current: bool = (t == maxi(1, cur_tier))
		var is_milestone: bool = (t % 5 == 0)

		var left_anchor := Vector2(6.0 + card_w, knot.y)
		var right_anchor := Vector2(w - card_w - 6.0, knot.y)
		var free_claim: bool = BattlePass.can_claim(t, false)
		var prem_claim: bool = BattlePass.can_claim(t, true)
		var free_col: Color = Color("#FDE047") if free_claim else (Color("#34D399") if BattlePass.is_claimed(t, false) else Color("#3D5347"))
		var prem_col: Color = Color("#FDE047") if prem_claim else (Color("#34D399") if BattlePass.is_claimed(t, true) else Color("#523B29"))

		_draw_tether(knot, left_anchor, free_col, free_claim)
		_draw_tether(knot, right_anchor, prem_col, prem_claim)

		var rad: float = 31.0 if is_milestone else 27.0

		# Mevcut kademede dönen altın vektör rün halkası!
		if (is_current and cur_tier > 0) or (cur_tier == 0 and t == 1):
			_track_canvas.draw_circle(knot, rad + 15.0, Color(0.98, 0.76, 0.16, 0.16 + 0.10 * pulse_global))
			_track_canvas.draw_arc(knot, rad + 11.0, 0.0, TAU, 40, Color(0.99, 0.86, 0.38, 0.45), 2.0, true)
			for r_i in range(6):
				var ang: float = _time_acc * 0.65 + float(r_i) * (TAU / 6.0)
				var rp: Vector2 = knot + Vector2(cos(ang), sin(ang)) * (rad + 14.0)
				PieceLibrary.draw_rune_glyph(_track_canvas, rp, 5.2, t + r_i, Color(0.99, 0.90, 0.48, 0.90))
		elif reached:
			_track_canvas.draw_arc(knot, rad + 4.0, 0.0, TAU, 32, Color(0.20, 0.88, 0.60, 0.35), 3.0, true)

		# Oyma taş madalyon
		var fill_c: Color
		var rim_c: Color
		if is_current and cur_tier > 0:
			fill_c = Color("#5A4218")
			rim_c = Color("#FDE047")
		elif reached:
			fill_c = Color("#1F3B2E")
			rim_c = Color("#34D399")
		else:
			fill_c = Color("#24332C")
			rim_c = Color("#4B6156")

		_track_canvas.draw_circle(knot + Vector2(0, 3), rad + 2.0, Color(0, 0, 0, 0.55))
		_track_canvas.draw_circle(knot, rad, fill_c)
		_track_canvas.draw_arc(knot, rad, 0.0, TAU, 36, rim_c, 3.6 if reached else 2.4, true)

		if font != null:
			var fsz: int = 23 if is_milestone else 21
			var txt_col: Color = Color("#FEF9C3") if (is_current and cur_tier > 0) else (Color("#E2F8EE") if reached else Color("#9EB2A7"))
			_track_canvas.draw_string(
				font,
				Vector2(knot.x - rad, knot.y + float(fsz) * 0.36),
				str(t),
				HORIZONTAL_ALIGNMENT_CENTER,
				rad * 2.0,
				fsz,
				txt_col
			)


func _draw_tether(from_pt: Vector2, to_pt: Vector2, col: Color, highlight: bool) -> void:
	var sag: float = 5.0 + sin(_time_acc * 3.2 + from_pt.y * 0.02) * (2.2 if highlight else 0.7)
	var mid := (from_pt + to_pt) * 0.5 + Vector2(0.0, sag)
	var pts := PackedVector2Array()
	for i in range(9):
		var u: float = float(i) / 8.0
		pts.append((1.0 - u) * (1.0 - u) * from_pt + 2.0 * (1.0 - u) * u * mid + u * u * to_pt)
	if highlight:
		_track_canvas.draw_polyline(pts, Color(0.99, 0.80, 0.20, 0.35), 11.0, true)
	_track_canvas.draw_polyline(pts, Color(0, 0, 0, 0.50), 5.5, true)
	_track_canvas.draw_polyline(pts, col, 3.8 if highlight else 2.4, true)


func _cubic_bezier(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3


func _shake_control(ctrl: Control) -> void:
	var origin_x: float = ctrl.position.x
	var tw := create_tween()
	tw.tween_property(ctrl, "position:x", origin_x - 6.0, 0.04)
	tw.tween_property(ctrl, "position:x", origin_x + 6.0, 0.05)
	tw.tween_property(ctrl, "position:x", origin_x - 3.0, 0.04)
	tw.tween_property(ctrl, "position:x", origin_x, 0.04)


func _spawn_claim_pop(msg: String, global_pos: Vector2) -> void:
	var pop := ThemeManager.make_title(msg, 28, "gold_light", true)
	pop.add_theme_color_override("font_outline_color", Color("#06100C"))
	pop.add_theme_constant_override("outline_size", 6)
	pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pop.z_index = 40
	pop.size = Vector2(260, 40)
	pop.global_position = global_pos - Vector2(130, 20)
	add_child(pop)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(pop, "position:y", pop.position.y - 68.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pop, "modulate:a", 0.0, 0.75).set_delay(0.18)
	tw.finished.connect(pop.queue_free)


func _show_toast(msg: String, col: Color) -> void:
	if _toast_lbl == null:
		return
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_lbl.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.3)
	_toast_tween.tween_property(_toast_lbl, "modulate:a", 0.0, 0.30)


func _describe_reward(reward: Dictionary) -> String:
	match str(reward.get("type", "")):
		"coins":
			return "%d Altın" % int(reward.get("amount", 0))
		"booster":
			var bid: String = str(reward.get("id", ""))
			return "%s x%d" % [str(BOOSTER_NAMES.get(bid, "?")), int(reward.get("amount", 1))]
		"theme":
			var t_data: Dictionary = ThemeManager.get_theme_data(str(reward.get("id", "")))
			return str(t_data.get("name", "Tema"))
	return "?"


func _reward_icon(reward: Dictionary) -> String:
	match str(reward.get("type", "")):
		"coins":
			return "coin"
		"booster":
			return str(BOOSTER_ICON.get(str(reward.get("id", "")), "gift"))
		"theme":
			return "palette"
	return "gift"


func _scroll_to_current_tier(instant: bool = false) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(_scroll) or not is_instance_valid(_track_canvas):
		return
	var target_tier: int = clampi(maxi(1, BattlePass.get_tier()), 1, BattlePass.TIER_COUNT)
	var knot: Vector2 = _get_tier_knot(target_tier)
	var view_h: float = _scroll.size.y
	var target_scroll: int = maxi(0, int(knot.y - view_h * 0.62))
	if instant:
		_scroll.scroll_vertical = target_scroll
	else:
		var tw := create_tween()
		tw.tween_property(_scroll, "scroll_vertical", target_scroll, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_initial_scroll_done = true
