class_name ClayArt
extends RefCounted
## Hamur (clay) temasının kodla çizilen ortak süsleri: oyuncu figürleri, madalya,
## tepe, ağaç, sütun, tombul düğme stili. Resim dosyası kullanmaz.

const AVATAR_COLORS: Array = [
	Color("#B08DE6"), Color("#6FB1EC"), Color("#86D39A"), Color("#F08A97"),
	Color("#F6CB47"), Color("#F4A26B"), Color("#7FD1C9"), Color("#C9A27E")
]
const SKIN_COLORS: Array = [Color("#F6D2B8"), Color("#E9B994"), Color("#C98F6A"), Color("#8E5B3F")]


static func round_rect(canvas: CanvasItem, r: Rect2, col: Color, radius: float) -> void:
	PieceLibrary._round_rect(canvas, r, col, radius)


## Tombul hamur yüzey: altında aynı rengin koyusu kalın taban + üstte yumuşak ışık.
static func puffy(canvas: CanvasItem, r: Rect2, col: Color, radius: float, depth: float = 6.0) -> void:
	round_rect(canvas, Rect2(r.position + Vector2(0, depth), r.size), col.darkened(0.18), radius)
	round_rect(canvas, r, col, radius)
	var hi := Rect2(r.position + Vector2(radius * 0.5, r.size.y * 0.08), Vector2(r.size.x - radius, r.size.y * 0.22))
	if hi.size.x > 4.0 and hi.size.y > 2.0:
		round_rect(canvas, hi, Color(1, 1, 1, 0.22), hi.size.y * 0.5)


## Sevimli hamur oyuncu figürü (seed'e göre renk, ten ve şapka).
static func avatar(canvas: CanvasItem, center: Vector2, radius: float, seed_val: int, crown: bool = false) -> void:
	var body_col: Color = AVATAR_COLORS[posmod(seed_val, AVATAR_COLORS.size())]
	var skin: Color = SKIN_COLORS[posmod(seed_val / 7, SKIN_COLORS.size())]
	# gövde (yarım yuvarlak)
	var body := Rect2(center + Vector2(-radius * 0.95, radius * 0.35), Vector2(radius * 1.9, radius * 1.0))
	round_rect(canvas, Rect2(body.position + Vector2(0, 3), body.size), body_col.darkened(0.2), radius * 0.5)
	round_rect(canvas, body, body_col, radius * 0.5)
	# kafa
	canvas.draw_circle(center + Vector2(0, 2), radius * 0.72, skin.darkened(0.15))
	canvas.draw_circle(center, radius * 0.72, skin)
	# saç / şapka
	var hat_col: Color = AVATAR_COLORS[posmod(seed_val * 3 + 1, AVATAR_COLORS.size())]
	canvas.draw_arc(center, radius * 0.62, PI * 1.05, PI * 1.95, 18, hat_col, radius * 0.32, true)
	# gözler + gülümseme
	var eye_y: float = center.y + radius * 0.05
	canvas.draw_circle(Vector2(center.x - radius * 0.24, eye_y), maxf(1.5, radius * 0.08), Color("#3B2A22"))
	canvas.draw_circle(Vector2(center.x + radius * 0.24, eye_y), maxf(1.5, radius * 0.08), Color("#3B2A22"))
	canvas.draw_arc(Vector2(center.x, eye_y + radius * 0.12), radius * 0.2, 0.2, PI - 0.2, 10, Color("#3B2A22"), maxf(1.2, radius * 0.06), true)
	canvas.draw_circle(Vector2(center.x - radius * 0.42, eye_y + radius * 0.2), radius * 0.1, Color(1.0, 0.55, 0.55, 0.45))
	canvas.draw_circle(Vector2(center.x + radius * 0.42, eye_y + radius * 0.2), radius * 0.1, Color(1.0, 0.55, 0.55, 0.45))
	if crown:
		var cy: float = center.y - radius * 0.95
		var w: float = radius * 0.7
		var pts := PackedVector2Array([
			Vector2(center.x - w, cy + radius * 0.3), Vector2(center.x - w, cy - radius * 0.05),
			Vector2(center.x - w * 0.5, cy + radius * 0.12), Vector2(center.x, cy - radius * 0.2),
			Vector2(center.x + w * 0.5, cy + radius * 0.12), Vector2(center.x + w, cy - radius * 0.05),
			Vector2(center.x + w, cy + radius * 0.3)])
		canvas.draw_colored_polygon(pts, Color("#F6CB47"))
		canvas.draw_polyline(pts, Color("#D99A1E"), 1.5, true)


## Lig madalyası: renkli hamur disk + yıldız.
static func medal(canvas: CanvasItem, center: Vector2, radius: float, col: Color) -> void:
	canvas.draw_circle(center + Vector2(0, 4), radius, col.darkened(0.3))
	canvas.draw_circle(center, radius, col)
	canvas.draw_circle(center, radius * 0.74, col.lightened(0.12))
	var pts := PackedVector2Array()
	for i in range(10):
		var a: float = -PI / 2.0 + float(i) * PI / 5.0
		var rr: float = radius * (0.5 if i % 2 == 0 else 0.22)
		pts.append(center + Vector2(cos(a), sin(a)) * rr)
	canvas.draw_colored_polygon(pts, col.darkened(0.25))


static func star(canvas: CanvasItem, center: Vector2, radius: float, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a: float = -PI / 2.0 + float(i) * PI / 5.0
		var rr: float = radius * (1.0 if i % 2 == 0 else 0.45)
		pts.append(center + Vector2(cos(a), sin(a)) * rr)
	var base: Color = Color("#F6C343") if filled else Color(0, 0, 0, 0.15)
	canvas.draw_colored_polygon(pts, base)
	if filled:
		var edge: PackedVector2Array = pts.duplicate()
		edge.append(pts[0])
		canvas.draw_polyline(edge, Color("#D99A1E"), 1.4, true)


static func tree(canvas: CanvasItem, base: Vector2, s: float, dark: bool) -> void:
	var leaf: Color = Color("#5E9E5A") if dark else Color("#7CC36B")
	canvas.draw_rect(Rect2(base + Vector2(-s * 0.12, -s * 0.5), Vector2(s * 0.24, s * 0.5)), Color("#9A6A44") if not dark else Color("#6E4B33"))
	canvas.draw_circle(base + Vector2(0, -s * 0.85), s * 0.48, leaf.darkened(0.15))
	canvas.draw_circle(base + Vector2(-s * 0.28, -s * 0.72), s * 0.34, leaf)
	canvas.draw_circle(base + Vector2(s * 0.26, -s * 0.78), s * 0.36, leaf)
	canvas.draw_circle(base + Vector2(0, -s * 1.05), s * 0.32, leaf.lightened(0.1))


static func column(canvas: CanvasItem, base: Vector2, s: float, dark: bool) -> void:
	var stone: Color = Color("#8D8072") if dark else Color("#E8D6B8")
	round_rect(canvas, Rect2(base + Vector2(-s * 0.32, -s * 0.16), Vector2(s * 0.64, s * 0.16)), stone.darkened(0.12), 4)
	round_rect(canvas, Rect2(base + Vector2(-s * 0.2, -s * 1.1), Vector2(s * 0.4, s * 0.96)), stone, 4)
	for k in range(3):
		canvas.draw_line(base + Vector2(-s * 0.1 + k * s * 0.1, -s * 1.05), base + Vector2(-s * 0.1 + k * s * 0.1, -s * 0.2), stone.darkened(0.1), 1.5)
	round_rect(canvas, Rect2(base + Vector2(-s * 0.3, -s * 1.22), Vector2(s * 0.6, s * 0.14)), stone.darkened(0.06), 4)


static func hill(canvas: CanvasItem, center: Vector2, w: float, h: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(25):
		var a: float = PI + float(i) / 24.0 * PI
		pts.append(center + Vector2(cos(a) * w * 0.5, sin(a) * h))
	canvas.draw_colored_polygon(pts, col)


## Tombul, yuvarlak (daire) düğme stili.
static func circle_style(col: Color, size_px: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(size_px))
	sb.border_color = col.darkened(0.2)
	sb.border_width_bottom = 6
	sb.anti_aliasing = true
	return sb


## Klan amblemi: hamur kalkan + ortada kabartma rün.
static func shield(canvas: CanvasItem, center: Vector2, s: float, col: Color, rune_id: int) -> void:
	var pts := PackedVector2Array()
	var w: float = s * 0.5
	var top: float = center.y - s * 0.55
	pts.append(Vector2(center.x - w, top + s * 0.08))
	pts.append(Vector2(center.x - w * 0.5, top))
	pts.append(Vector2(center.x + w * 0.5, top))
	pts.append(Vector2(center.x + w, top + s * 0.08))
	pts.append(Vector2(center.x + w, center.y + s * 0.05))
	for i in range(9):
		var a: float = float(i) / 8.0 * PI
		pts.append(Vector2(center.x + cos(a) * w, center.y + s * 0.05 + sin(a) * s * 0.5))
	var shadow := PackedVector2Array()
	var inner := PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(0, s * 0.06))
		inner.append(center + (p - center) * 0.78)
	canvas.draw_colored_polygon(shadow, col.darkened(0.25))
	canvas.draw_colored_polygon(pts, col)
	canvas.draw_colored_polygon(inner, col.lightened(0.14))
	PieceLibrary.draw_rune_glyph(canvas, center + Vector2(0, s * 0.03), s * 0.2, rune_id, col.darkened(0.35))


## Tombul liste satırı: sıra rozeti, figür (ya da amblem), isim, puan hapı.
static func make_row(rank: int, seed_val: int, name_txt: String, points_txt: String, highlight: bool, emblem_pal: String = "", emblem_rune: int = 0) -> PanelContainer:
	var td: Dictionary = ThemeManager.get_theme_data()
	var v: Dictionary = td.get("variants", {})
	var bg_col: Color = (v["amber_solid"][0] if v.has("amber_solid") else Color("#2D210B")) if highlight else td["card_bg"]
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(20)
	sb.border_color = bg_col.darkened(0.12)
	sb.border_width_bottom = 4
	sb.content_margin_left = 10
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	sb.anti_aliasing = true
	panel.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var badge := Control.new()
	badge.custom_minimum_size = Vector2(40, 40)
	var badge_col: Color = td["card_dark"]
	badge.draw.connect(func() -> void:
		round_rect(badge, Rect2(Vector2(2, 4), Vector2(36, 34)), badge_col.darkened(0.15), 12)
		round_rect(badge, Rect2(Vector2(2, 2), Vector2(36, 32)), badge_col, 12)
	)
	var r_lbl := ThemeManager.make_label(str(rank), 18, "text_main", true)
	r_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	r_lbl.offset_bottom = -4
	r_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(r_lbl)
	hb.add_child(badge)
	var av := Control.new()
	av.custom_minimum_size = Vector2(40, 42)
	if emblem_pal != "":
		var ecol: Color = PieceLibrary.get_palette(emblem_pal)["fill"]
		av.draw.connect(func() -> void: shield(av, Vector2(20, 20), 34.0, ecol, emblem_rune))
	else:
		av.draw.connect(func() -> void: avatar(av, Vector2(20, 18), 15.0, seed_val))
	hb.add_child(av)
	var n_lbl := ThemeManager.make_label(name_txt, 19, "text_main")
	n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n_lbl.clip_text = true
	hb.add_child(n_lbl)
	var pts_panel := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = td["bg_deep"] if not highlight else bg_col.lightened(0.25)
	psb.set_corner_radius_all(14)
	psb.content_margin_left = 12
	psb.content_margin_right = 12
	psb.content_margin_top = 3
	psb.content_margin_bottom = 3
	pts_panel.add_theme_stylebox_override("panel", psb)
	pts_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pts_panel.add_child(ThemeManager.make_label(points_txt, 18, "text_main", true))
	hb.add_child(pts_panel)
	panel.add_child(hb)
	return panel


## Hamur sandık (ilerleme çubuğu üstünde).
static func chest(canvas: CanvasItem, center: Vector2, s: float, open: bool, ready: bool) -> void:
	var wood: Color = Color("#C98A4B") if not open else Color("#9FD8AE")
	var body := Rect2(center + Vector2(-s * 0.5, -s * 0.15), Vector2(s, s * 0.55))
	round_rect(canvas, Rect2(body.position + Vector2(0, 3), body.size), wood.darkened(0.25), s * 0.12)
	round_rect(canvas, body, wood, s * 0.12)
	var lid := Rect2(center + Vector2(-s * 0.52, -s * 0.45 - (s * 0.12 if open else 0.0)), Vector2(s * 1.04, s * 0.34))
	round_rect(canvas, lid, wood.lightened(0.08), s * 0.16)
	canvas.draw_rect(Rect2(center + Vector2(-s * 0.08, -s * 0.2), Vector2(s * 0.16, s * 0.2)), Color("#F6CB47"))
	if ready:
		canvas.draw_circle(center + Vector2(s * 0.45, -s * 0.5), s * 0.14, Color("#F08A97"))
