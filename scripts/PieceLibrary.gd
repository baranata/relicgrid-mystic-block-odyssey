class_name PieceLibrary
extends RefCounted
## Tüm blok şekilleri, (0,0) koordinat normalizasyonu, dönme simetrisi tespiti,
## Joker (+) parçası, temaya duyarlı değerli taş paletleri ve vektörel rün çizimleri.

const PALETTE_ORDER: Array = [
	"jade",
	"amber",
	"amethyst",
	"ruby",
	"sapphire",
	"relic_stone"
]

const PALETTES: Dictionary = {
	"jade": {
		"name": "Yeşim",
		"fill": Color("#3D9678"),
		"highlight": Color("#6EC2A4"),
		"shadow": Color("#26634F"),
		"inner": Color("#358469"),
		"rune": Color("#D2F0E4")
	},
	"amber": {
		"name": "Kehribar",
		"fill": Color("#C48A3E"),
		"highlight": Color("#E2B370"),
		"shadow": Color("#855922"),
		"inner": Color("#B07A34"),
		"rune": Color("#F5E6CC")
	},
	"amethyst": {
		"name": "Ametist",
		"fill": Color("#8267B2"),
		"highlight": Color("#AD96D6"),
		"shadow": Color("#54407A"),
		"inner": Color("#735A9E"),
		"rune": Color("#E6DEF5")
	},
	"ruby": {
		"name": "Yakut",
		"fill": Color("#BE5A5A"),
		"highlight": Color("#DF8888"),
		"shadow": Color("#803838"),
		"inner": Color("#A84D4D"),
		"rune": Color("#F5DADA")
	},
	"sapphire": {
		"name": "Safir",
		"fill": Color("#4B7FB5"),
		"highlight": Color("#7BAAD9"),
		"shadow": Color("#2F557D"),
		"inner": Color("#4170A1"),
		"rune": Color("#DCEAF7")
	},
	"relic_stone": {
		"name": "Antik Taş",
		"fill": Color("#8A7F6E"),
		"highlight": Color("#B8AE9E"),
		"shadow": Color("#595145"),
		"inner": Color("#786E5F"),
		"rune": Color("#EDE5D5")
	}
}

static var _shapes_cache: Array[Dictionary] = []


## Koordinatları (0, 0) tabanına çeker ve kanonik sıraya dizer.
static func normalize_cells(src: Array[Vector2i]) -> Array[Vector2i]:
	if src.is_empty():
		return []
	var min_x: int = src[0].x
	var min_y: int = src[0].y
	for p in src:
		min_x = mini(min_x, p.x)
		min_y = mini(min_y, p.y)

	var out: Array[Vector2i] = []
	for p in src:
		var shifted := Vector2i(p.x - min_x, p.y - min_y)
		if not out.has(shifted):
			out.append(shifted)

	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y == b.y:
			return a.x < b.x
		return a.y < b.y
	)
	return out


## Şekli saat yönünde 90 derece döndürür ve (0, 0) tabanlı normalize eder.
static func rotate_cells_90(src: Array[Vector2i]) -> Array[Vector2i]:
	var rotated: Array[Vector2i] = []
	for p in src:
		rotated.append(Vector2i(-p.y, p.x))
	return normalize_cells(rotated)


## 1x1, 2x2, 3x3 veya Artı gibi 90° dönünce değişmeyen şekilleri tespit eder.
static func is_rotationally_symmetric(cells: Array[Vector2i]) -> bool:
	var norm: Array[Vector2i] = normalize_cells(cells)
	var rot: Array[Vector2i] = rotate_cells_90(norm)
	if norm.size() != rot.size():
		return false
	for i in range(norm.size()):
		if norm[i] != rot[i]:
			return false
	return true


static func compute_bounds(cells: Array[Vector2i]) -> Vector2i:
	var norm: Array[Vector2i] = normalize_cells(cells)
	if norm.is_empty():
		return Vector2i(1, 1)
	var max_x: int = 0
	var max_y: int = 0
	for p in norm:
		max_x = maxi(max_x, p.x)
		max_y = maxi(max_y, p.y)
	return Vector2i(max_x + 1, max_y + 1)


static func get_all_shapes() -> Array[Dictionary]:
	if not _shapes_cache.is_empty():
		return _shapes_cache

	var raw_defs: Array[Dictionary] = [
		{"id": "mono_1", "tier": 0, "weight": 11, "pts": [Vector2i(0, 0)]},
		{"id": "duo_h", "tier": 0, "weight": 12, "pts": [Vector2i(0, 0), Vector2i(1, 0)]},
		{"id": "duo_v", "tier": 0, "weight": 12, "pts": [Vector2i(0, 0), Vector2i(0, 1)]},
		{"id": "trio_h", "tier": 0, "weight": 12, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]},
		{"id": "trio_v", "tier": 0, "weight": 12, "pts": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)]},
		{"id": "sq_2x2", "tier": 0, "weight": 13, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]},
		{"id": "corner_tl", "tier": 0, "weight": 9, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]},
		{"id": "corner_tr", "tier": 0, "weight": 9, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]},
		{"id": "corner_bl", "tier": 0, "weight": 9, "pts": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]},
		{"id": "corner_br", "tier": 0, "weight": 9, "pts": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]},

		{"id": "quad_h", "tier": 1, "weight": 8, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]},
		{"id": "quad_v", "tier": 1, "weight": 8, "pts": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)]},
		{"id": "l4_up", "tier": 1, "weight": 7, "pts": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)]},
		{"id": "j4_up", "tier": 1, "weight": 7, "pts": [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)]},
		{"id": "l4_right", "tier": 1, "weight": 7, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)]},
		{"id": "j4_left", "tier": 1, "weight": 7, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1)]},
		{"id": "t4_down", "tier": 1, "weight": 7, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)]},
		{"id": "t4_up", "tier": 1, "weight": 7, "pts": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]},
		{"id": "t4_right", "tier": 1, "weight": 6, "pts": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)]},
		{"id": "t4_left", "tier": 1, "weight": 6, "pts": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)]},
		{"id": "z4_h", "tier": 1, "weight": 6, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)]},
		{"id": "s4_h", "tier": 1, "weight": 6, "pts": [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)]},
		{"id": "z4_v", "tier": 1, "weight": 5, "pts": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)]},
		{"id": "s4_v", "tier": 1, "weight": 5, "pts": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)]},

		{"id": "penta_h", "tier": 2, "weight": 4, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]},
		{"id": "penta_v", "tier": 2, "weight": 4, "pts": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4)]},
		{"id": "big_l_bl", "tier": 2, "weight": 5, "pts": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]},
		{"id": "big_l_br", "tier": 2, "weight": 5, "pts": [Vector2i(2, 0), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]},
		{"id": "big_l_tl", "tier": 2, "weight": 5, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(0, 2)]},
		{"id": "big_l_tr", "tier": 2, "weight": 5, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2)]},
		{"id": "plus_5", "tier": 2, "weight": 4, "pts": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]},
		{"id": "diag_2_a", "tier": 1, "weight": 6, "pts": [Vector2i(0, 0), Vector2i(1, 1)]},
		{"id": "diag_2_b", "tier": 1, "weight": 6, "pts": [Vector2i(1, 0), Vector2i(0, 1)]},
		{"id": "diag_3_a", "tier": 2, "weight": 5, "pts": [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2)]},
		{"id": "diag_3_b", "tier": 2, "weight": 5, "pts": [Vector2i(2, 0), Vector2i(1, 1), Vector2i(0, 2)]},
		{"id": "rect_2x3", "tier": 2, "weight": 5, "pts": [
			Vector2i(0, 0), Vector2i(1, 0),
			Vector2i(0, 1), Vector2i(1, 1),
			Vector2i(0, 2), Vector2i(1, 2)
		]},
		{"id": "rect_3x2", "tier": 2, "weight": 5, "pts": [
			Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
			Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)
		]},
		{"id": "u_up", "tier": 2, "weight": 4, "pts": [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]},
		{"id": "u_down", "tier": 2, "weight": 4, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1)]},
		{"id": "big_t", "tier": 2, "weight": 4, "pts": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(1, 2)]},
		{"id": "steps_5", "tier": 2, "weight": 4, "pts": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)]},
		{"id": "sq_3x3", "tier": 2, "weight": 4, "pts": [
			Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
			Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
			Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)
		]}
	]

	for def in raw_defs:
		var raw_pts: Array[Vector2i] = []
		for p in def["pts"]:
			raw_pts.append(p as Vector2i)
		var norm: Array[Vector2i] = normalize_cells(raw_pts)
		var b: Vector2i = compute_bounds(norm)
		_shapes_cache.append({
			"id": str(def["id"]),
			"tier": int(def["tier"]),
			"weight": int(def["weight"]),
			"cells": norm,
			"width": b.x,
			"height": b.y
		})

	return _shapes_cache


static func get_shape_by_id(shape_id: String) -> Dictionary:
	for sh in get_all_shapes():
		if str(sh["id"]) == shape_id:
			return sh
	return get_all_shapes()[0]


static func create_piece_instance(
	shape: Dictionary,
	rng: RandomNumberGenerator,
	special_rune: bool = false,
	specs: Dictionary = {}
) -> Dictionary:
	var pal_idx: int = rng.randi_range(0, PALETTE_ORDER.size() - 1)
	var pal_id: String = str(PALETTE_ORDER[pal_idx])
	var rune_id: int = rng.randi_range(0, 5)
	var cells_arr: Array[Vector2i] = []
	for p in shape["cells"]:
		cells_arr.append(p as Vector2i)
	var norm: Array[Vector2i] = normalize_cells(cells_arr)
	var b: Vector2i = compute_bounds(norm)
	return {
		"id": str(shape["id"]),
		"tier": int(shape.get("tier", 0)),
		"cells": norm,
		"width": b.x,
		"height": b.y,
		"palette_id": pal_id,
		"rune_id": rune_id,
		"special_rune": special_rune,
		"specs": specs.duplicate(true)
	}


## Pastel tema blok renkleri (aydınlık ve karanlık modda aynı)
const PASTEL_FILLS: Dictionary = {
	"jade": Color("#86D39A"),
	"amber": Color("#F6CB47"),
	"amethyst": Color("#B08DE6"),
	"ruby": Color("#F08A97"),
	"sapphire": Color("#6FB1EC"),
	"relic_stone": Color("#CDB79E")
}


static func get_palette(palette_id: String) -> Dictionary:
	var base: Dictionary = PALETTES[palette_id] if PALETTES.has(palette_id) else PALETTES["jade"]
	var tid: String = ThemeManager.get_active_theme_id()
	if tid == "pastel_light" or tid == "pastel_dark":
		var f: Color = PASTEL_FILLS.get(palette_id, PASTEL_FILLS["jade"])
		return {
			"name": base["name"],
			"fill": f,
			"highlight": f.lightened(0.42),
			"shadow": f.darkened(0.24),
			"inner": f.darkened(0.05),
			"rune": f.darkened(0.28)
		}
	if tid == "obsidian_gold":
		return {
			"name": base["name"],
			"fill": (base["fill"] as Color).darkened(0.14).lerp(Color("#D97706"), 0.14),
			"highlight": (base["highlight"] as Color).lerp(Color("#FDE68A"), 0.35),
			"shadow": Color("#120D14"),
			"inner": (base["inner"] as Color).darkened(0.18),
			"rune": Color("#FEF08A")
		}
	elif tid == "glacier_rune":
		return {
			"name": base["name"],
			"fill": (base["fill"] as Color).lerp(Color("#0EA5E9"), 0.22),
			"highlight": (base["highlight"] as Color).lerp(Color("#E0F2FE"), 0.38),
			"shadow": (base["shadow"] as Color).lerp(Color("#082F49"), 0.35),
			"inner": (base["inner"] as Color).lerp(Color("#0369A1"), 0.22),
			"rune": Color("#F0F9FF")
		}
	return base


static func draw_relic_tile(
	canvas: CanvasItem,
	rect: Rect2,
	palette_id: String,
	rune_id: int,
	alpha: float = 1.0,
	gold_pulse: float = 0.0,
	is_special_rune: bool = false
) -> void:
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return
	var pal: Dictionary = get_palette(palette_id)
	if bool(ThemeManager.get_theme_data().get("clay", false)):
		_draw_clay_tile(canvas, rect, pal, palette_id, rune_id, alpha, gold_pulse, is_special_rune)
		return
	var c_fill: Color = pal["fill"]
	var c_hi: Color = pal["highlight"]
	var c_sh: Color = pal["shadow"]
	var c_in: Color = pal["inner"]
	var c_rune: Color = pal["rune"]

	if is_special_rune:
		c_hi = c_hi.lerp(Color("#FEF08A"), 0.55)
		c_rune = Color("#FEF08A")

	c_fill.a *= alpha
	c_hi.a *= alpha
	c_sh.a *= alpha
	c_in.a *= alpha
	c_rune.a *= alpha

	# Sade, göz yormayan mat tasarım (temiz hatlar, yumuşak derinlik)
	var bevel: float = clampf(rect.size.x * 0.06, 2.0, 3.5)

	# Alt gölge tabanı
	canvas.draw_rect(rect, c_sh * Color(1, 1, 1, 0.85 * alpha), true)

	# Temiz mat ana gövde
	var body_rect := Rect2(rect.position + Vector2(0.5, 0.5), rect.size - Vector2(1.0, bevel + 0.5))
	canvas.draw_rect(body_rect, c_fill, true)

	# İnce yumuşak üst ışık çizgisi
	var top_strip := Rect2(body_rect.position + Vector2(1.0, 1.0), Vector2(body_rect.size.x - 2.0, bevel))
	canvas.draw_rect(top_strip, c_hi * Color(1, 1, 1, 0.36 * alpha), true)

	# İnce temiz dış çerçeve
	var border_col: Color = Color("#D6B87A") if is_special_rune else c_hi.lerp(Color("#E6D7B8"), clampf(gold_pulse, 0.0, 1.0))
	border_col.a = alpha * (0.78 if is_special_rune else (0.34 + 0.24 * gold_pulse))
	canvas.draw_rect(Rect2(rect.position + Vector2(0.5, 0.5), rect.size - Vector2(1.0, 1.0)), border_col, false, 1.5 if is_special_rune else 1.0)

	if is_special_rune and rect.size.x >= 18.0:
		canvas.draw_rect(rect.grow(-3.0), Color(0.92, 0.84, 0.62, 0.36 * alpha), false, 1.0)

	if rect.size.x >= 16.0 and ThemeManager.colorblind_mode:
		draw_colorblind_symbol(canvas, rect.get_center() - Vector2(0.0, bevel * 0.2), rect.size.x * 0.22, palette_id, alpha * 0.88)
	elif rect.size.x >= 22.0:
		draw_rune_glyph(canvas, rect.get_center() - Vector2(0.0, bevel * 0.2), rect.size.x * 0.20, rune_id, c_rune * Color(1, 1, 1, 0.28))


static func _round_rect(canvas: CanvasItem, r: Rect2, col: Color, radius: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	sb.anti_aliasing = true
	sb.draw(canvas.get_canvas_item(), r)


## Hamur (clay) blok: tombul, yuvarlak köşeli, mat; altta koyu taban, üstte yumuşak ışık,
## ortada bastırılmış (kabartma) rün.
static func _draw_clay_tile(canvas: CanvasItem, rect: Rect2, pal: Dictionary, palette_id: String, rune_id: int, alpha: float, gold_pulse: float, is_special_rune: bool) -> void:
	var sz: float = rect.size.x
	var rad: float = sz * 0.26
	var base_h: float = clampf(sz * 0.09, 2.0, 5.0)
	var c_fill: Color = pal["fill"]
	var c_sh: Color = pal["shadow"]
	var c_hi: Color = pal["highlight"]
	c_fill.a *= alpha
	c_sh.a *= alpha
	# Taban (alt koyu kalınlık)
	_round_rect(canvas, Rect2(rect.position + Vector2(0, base_h), rect.size - Vector2(0, base_h)), c_sh, rad)
	# Gövde
	var body := Rect2(rect.position, rect.size - Vector2(0, base_h))
	_round_rect(canvas, body, c_fill, rad)
	# Üst yumuşak ışık
	var hi := Rect2(body.position + Vector2(sz * 0.12, sz * 0.08), Vector2(body.size.x - sz * 0.24, body.size.y * 0.32))
	_round_rect(canvas, hi, Color(c_hi.r, c_hi.g, c_hi.b, 0.55 * alpha), hi.size.y * 0.5)
	# Alınabilir satır/ özel parlama
	if gold_pulse > 0.3 or is_special_rune:
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = Color(1.0, 0.86, 0.35, alpha * (0.9 if is_special_rune else gold_pulse))
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(rad))
		sb.anti_aliasing = true
		sb.draw(canvas.get_canvas_item(), body.grow(-1.0))
	var center: Vector2 = body.get_center() + Vector2(0, sz * 0.03)
	if sz >= 16.0 and ThemeManager.colorblind_mode:
		draw_colorblind_symbol(canvas, center, sz * 0.22, palette_id, alpha * 0.9)
	elif sz >= 22.0:
		# Kabartma rün: altta açık, üstte koyu (bastırılmış gibi)
		var rc: Color = pal["rune"]
		draw_rune_glyph(canvas, center + Vector2(0, 1.2), sz * 0.21, rune_id, Color(c_hi.r, c_hi.g, c_hi.b, 0.55 * alpha))
		draw_rune_glyph(canvas, center, sz * 0.21, rune_id, Color(rc.r, rc.g, rc.b, 0.75 * alpha))


## Renk körü modu açıkken her renk paleti için belirgin geometrik sembol çizer:
## jade=daire, amber=üçgen, amethyst=baklava, ruby=kare, sapphire=artı/yıldız.
static func draw_colorblind_symbol(canvas: CanvasItem, center: Vector2, radius: float, palette_id: String, alpha: float = 1.0) -> void:
	var r: float = maxf(3.5, radius)
	var fill_col := Color(1.0, 1.0, 1.0, 0.92 * alpha)
	var edge_col := Color(0.05, 0.08, 0.07, 0.88 * alpha)
	var edge_w: float = clampf(r * 0.24, 1.4, 2.6)

	match palette_id:
		"jade":
			canvas.draw_circle(center, r * 0.78, edge_col)
			canvas.draw_circle(center, r * 0.62, fill_col)
		"amber":
			var tri := PackedVector2Array([
				center + Vector2(0.0, -r * 0.88),
				center + Vector2(r * 0.84, r * 0.68),
				center + Vector2(-r * 0.84, r * 0.68)
			])
			canvas.draw_colored_polygon(tri, fill_col)
			var tri_edge := PackedVector2Array([tri[0], tri[1], tri[2], tri[0]])
			canvas.draw_polyline(tri_edge, edge_col, edge_w, true)
		"amethyst":
			var dia := PackedVector2Array([
				center + Vector2(0.0, -r * 0.92),
				center + Vector2(r * 0.82, 0.0),
				center + Vector2(0.0, r * 0.92),
				center + Vector2(-r * 0.82, 0.0)
			])
			canvas.draw_colored_polygon(dia, fill_col)
			var dia_edge := PackedVector2Array([dia[0], dia[1], dia[2], dia[3], dia[0]])
			canvas.draw_polyline(dia_edge, edge_col, edge_w, true)
		"ruby":
			var sq := Rect2(center - Vector2(r * 0.66, r * 0.66), Vector2(r * 1.32, r * 1.32))
			canvas.draw_rect(sq, fill_col, true)
			canvas.draw_rect(sq, edge_col, false, edge_w)
		_:
			var arm: float = r * 0.82
			var w: float = maxf(2.4, r * 0.44)
			canvas.draw_line(center + Vector2(-arm, 0.0), center + Vector2(arm, 0.0), edge_col, w + 2.0, true)
			canvas.draw_line(center + Vector2(0.0, -arm), center + Vector2(0.0, arm), edge_col, w + 2.0, true)
			canvas.draw_line(center + Vector2(-arm, 0.0), center + Vector2(arm, 0.0), fill_col, w, true)
			canvas.draw_line(center + Vector2(0.0, -arm), center + Vector2(0.0, arm), fill_col, w, true)


static func draw_rune_glyph(canvas: CanvasItem, center: Vector2, radius: float, rune_id: int, col: Color) -> void:
	var r: float = maxf(3.0, radius)
	var w: float = clampf(r * 0.22, 1.4, 2.8)
	var glow_col := Color(col.r, col.g, col.b, col.a * 0.28)
	canvas.draw_circle(center, r * 0.85, glow_col)

	match posmod(rune_id, 6):
		0:
			var pts := PackedVector2Array([
				center + Vector2(0, -r),
				center + Vector2(r * 0.78, 0),
				center + Vector2(0, r),
				center + Vector2(-r * 0.78, 0),
				center + Vector2(0, -r)
			])
			canvas.draw_polyline(pts, col, w, true)
			canvas.draw_circle(center, r * 0.22, col)
		1:
			canvas.draw_line(center + Vector2(0, r), center + Vector2(0, -r), col, w, true)
			canvas.draw_line(center + Vector2(0, -r), center + Vector2(-r * 0.68, -r * 0.25), col, w, true)
			canvas.draw_line(center + Vector2(0, -r), center + Vector2(r * 0.68, -r * 0.25), col, w, true)
		2:
			var pts2 := PackedVector2Array([
				center + Vector2(-r * 0.7, -r * 0.8),
				center + Vector2(r * 0.7, -r * 0.8),
				center + Vector2(-r * 0.7, r * 0.8),
				center + Vector2(r * 0.7, r * 0.8),
				center + Vector2(-r * 0.7, -r * 0.8)
			])
			canvas.draw_polyline(pts2, col, w, true)
		3:
			canvas.draw_arc(center, r * 0.72, 0.0, TAU, 16, col, w, true)
			canvas.draw_line(center + Vector2(-r * 0.35, 0), center + Vector2(r * 0.35, 0), col, w, true)
			canvas.draw_line(center + Vector2(0, -r * 0.35), center + Vector2(0, r * 0.35), col, w, true)
		4:
			canvas.draw_line(center + Vector2(0, r), center + Vector2(0, -r * 0.9), col, w, true)
			canvas.draw_line(center + Vector2(0, -r * 0.1), center + Vector2(-r * 0.72, -r * 0.82), col, w, true)
			canvas.draw_line(center + Vector2(0, -r * 0.1), center + Vector2(r * 0.72, -r * 0.82), col, w, true)
		_:
			canvas.draw_line(center + Vector2(-r * 0.65, -r * 0.85), center + Vector2(-r * 0.65, r * 0.85), col, w, true)
			canvas.draw_line(center + Vector2(r * 0.65, -r * 0.85), center + Vector2(r * 0.65, r * 0.85), col, w, true)
			canvas.draw_line(center + Vector2(-r * 0.65, 0), center + Vector2(r * 0.65, 0), col, w, true)
			canvas.draw_circle(center + Vector2(0, -r * 0.5), r * 0.18, col)
