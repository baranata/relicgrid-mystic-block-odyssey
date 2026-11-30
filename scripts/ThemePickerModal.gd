extends Control
## İlk Açılış Tema Seçici: Aydınlık, Karanlık ve Midnight AMOLED (saf siyah) seçimi.

signal chosen(mode: String)

var _selected: String = "light"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 60
	_selected = ThemeManager.appearance_mode
	_build_ui()


func _rebuild() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.78) if not ThemeManager.is_light_theme() else Color(0.16, 0.11, 0.07, 0.62)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var dialog := ThemeManager.make_card_panel(true, 28, 28)
	dialog.custom_minimum_size = Vector2(648, 0)
	center.add_child(dialog)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	dialog.add_child(vb)

	vb.add_child(ThemeManager.make_title("TEMANI SEÇ", 38, "gold_light", true))
	vb.add_child(ThemeManager.make_label("İstediğin zaman Ayarlar'dan değiştirebilirsin", 18, "text_dim", true))

	var options: Array = [
		{
			"id": "light",
			"title": "AYDINLIK",
			"sub": "Sıcak hamur pastel tonlar",
			"bg": Color("#F8E7D2"),
			"card": Color("#FFF4E6"),
			"accent": Color("#F0A93B")
		},
		{
			"id": "dark",
			"title": "KARANLIK",
			"sub": "Göz yormayan yumuşak gece modu",
			"bg": Color("#2A2230"),
			"card": Color("#3A3042"),
			"accent": Color("#F0B357")
		},
		{
			"id": "midnight",
			"title": "MIDNIGHT AMOLED",
			"sub": "Saf siyah OLED ekran & pil dostu",
			"bg": Color("#000000"),
			"card": Color("#0D0F14"),
			"accent": Color("#5CC99A")
		}
	]

	for opt in options:
		vb.add_child(_make_option_card(opt))

	var start_btn := ThemeManager.make_button("OYNA", 30, "emerald", 20, "play")
	start_btn.custom_minimum_size = Vector2(0, 88)
	start_btn.pressed.connect(func() -> void:
		AudioManager.play_pickup()
		ThemeManager.set_appearance_mode(_selected, true)
		chosen.emit(_selected)
		queue_free()
	)
	vb.add_child(start_btn)


func _make_option_card(opt: Dictionary) -> Button:
	var oid: String = str(opt["id"])
	var is_sel: bool = (_selected == oid)
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 108)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var sb := StyleBoxFlat.new()
	sb.bg_color = opt["card"]
	sb.border_color = opt["accent"] if is_sel else Color(0.5, 0.5, 0.5, 0.35)
	sb.set_border_width_all(4 if is_sel else 2)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	for st in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(st, sb)

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 16)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Renk önizleme dairesi
	var swatch := Control.new()
	swatch.custom_minimum_size = Vector2(64, 64)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_bg: Color = opt["bg"]
	var s_acc: Color = opt["accent"]
	swatch.draw.connect(func() -> void:
		var c: Vector2 = swatch.size * 0.5
		swatch.draw_circle(c, 28.0, s_bg)
		swatch.draw_arc(c, 28.0, 0.0, TAU, 36, s_acc, 4.0, true)
		swatch.draw_circle(c, 11.0, s_acc)
	)
	hb.add_child(swatch)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_col: Color = Color("#5A3B2E") if oid == "light" else Color("#F6ECE4")
	var sub_col: Color = Color("#9C7F6C") if oid == "light" else Color("#A5AEBF")
	var t_lbl := ThemeManager.make_title(str(opt["title"]), 24, title_col, false)
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_lbl := ThemeManager.make_label(str(opt["sub"]), 16, sub_col, false)
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(t_lbl)
	info.add_child(s_lbl)
	hb.add_child(info)

	if is_sel:
		var chk := ThemeManager.make_icon("check", 32, opt["accent"])
		chk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(chk)

	btn.add_child(hb)
	btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_selected = oid
		ThemeManager.set_appearance_mode(_selected, false)
		_rebuild()
	)
	ThemeManager.attach_press_tween(btn)
	return btn
