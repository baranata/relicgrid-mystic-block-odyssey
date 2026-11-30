extends Node
## Görsel Efekt & Juice yöneticisi: Camera2D sarsıntısı, prosedürel yumuşak kare
## CPUParticles2D patlamaları, satır/sütun ışık dalgaları ve All-Clear konfetisi.

const PHI: float = 1.6180339887
const INV_PHI: float = 0.6180339887
const INV_PHI2: float = 0.3819660113
const GOLDEN_ANGLE: float = 2.3999632297 # 137.508° (Phyllotaxis Altın Açı)

var _fx_layer: CanvasLayer
var _soft_square_tex: ImageTexture
var _rng := RandomNumberGenerator.new()

var _shake_intensity: float = 0.0
var _shake_duration: float = 0.0
var _shake_elapsed: float = 0.0
var _active_camera: Camera2D = null


func _ready() -> void:
	_rng.randomize()
	_fx_layer = CanvasLayer.new()
	_fx_layer.layer = 35
	add_child(_fx_layer)
	_soft_square_tex = _build_soft_square_texture(16)


func _process(delta: float) -> void:
	if _shake_duration <= 0.0:
		return

	_shake_elapsed += delta
	var cam: Camera2D = _resolve_camera()
	if _shake_elapsed >= _shake_duration:
		_shake_duration = 0.0
		_shake_intensity = 0.0
		_shake_elapsed = 0.0
		if cam != null and is_instance_valid(cam):
			cam.offset = Vector2.ZERO
		return

	var remain_t: float = 1.0 - clampf(_shake_elapsed / _shake_duration, 0.0, 1.0)
	var cur_strength: float = _shake_intensity * remain_t * remain_t
	if cam != null and is_instance_valid(cam):
		cam.offset = Vector2(
			_rng.randf_range(-cur_strength, cur_strength),
			_rng.randf_range(-cur_strength, cur_strength)
		)


func _resolve_camera() -> Camera2D:
	if _active_camera != null and is_instance_valid(_active_camera):
		return _active_camera
	var vp: Viewport = get_viewport()
	if vp != null:
		_active_camera = vp.get_camera_2d()
	return _active_camera


func shake(intensity: float, duration: float = 0.18) -> void:
	_active_camera = _resolve_camera()
	_shake_intensity = maxf(_shake_intensity, intensity * 0.55)
	_shake_duration = maxf(_shake_duration - _shake_elapsed, duration)
	_shake_elapsed = 0.0


## Büyük kombolarda kısa mikro-duraksama (hit-stop) ile patlama hissini güçlendirir.
func hit_stop(duration: float = 0.036) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if Engine.time_scale < 0.5:
		return
	Engine.time_scale = 0.08
	get_tree().create_timer(duration, true, false, true).timeout.connect(func() -> void:
		Engine.time_scale = 1.0
	)


func burst_at(world_pos: Vector2, color: Color, amount: int = 8) -> void:
	if _fx_layer == null:
		return
	var p := CPUParticles2D.new()
	p.position = world_pos
	p.texture = _soft_square_tex
	p.emitting = true
	p.one_shot = true
	p.amount = maxi(5, amount)
	p.lifetime = 0.30
	p.explosiveness = 0.96
	p.spread = 180.0
	p.gravity = Vector2(0.0, 340.0)
	var v_max: float = 280.0
	p.initial_velocity_min = v_max * INV_PHI2
	p.initial_velocity_max = v_max
	p.scale_amount_max = 1.0
	p.scale_amount_min = INV_PHI2
	p.color = color
	p.finished.connect(p.queue_free)
	_fx_layer.add_child(p)


func spawn_golden_ring(center: Vector2, max_radius: float, color: Color) -> void:
	if _fx_layer == null:
		return
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = center
	var state := {"r": max_radius * INV_PHI2 * 0.5, "a": 0.42}
	ring.draw.connect(func() -> void:
		var r_cur: float = float(state["r"])
		var a_cur: float = float(state["a"])
		ring.draw_arc(Vector2.ZERO, r_cur, 0.0, TAU, 48, Color(color.r, color.g, color.b, a_cur), 2.0, true)
		ring.draw_arc(Vector2.ZERO, r_cur * INV_PHI, 0.0, TAU, 40, Color(0.92, 0.88, 0.78, a_cur * INV_PHI), 1.2, true)
	)
	_fx_layer.add_child(ring)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(v: float) -> void:
		state["r"] = v
		ring.queue_redraw()
	, max_radius * INV_PHI2 * 0.5, max_radius, INV_PHI2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float) -> void:
		state["a"] = a
		ring.queue_redraw()
	, 0.42, 0.0, INV_PHI2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(ring.queue_free)


func flash_line(center: Vector2, size: Vector2, color: Color) -> void:
	if _fx_layer == null or _soft_square_tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = _soft_square_tex
	sprite.position = center
	var tex_sz: float = maxf(1.0, float(_soft_square_tex.get_width()))
	var start_scale := Vector2(maxf(1.0, size.x) / tex_sz, maxf(1.0, size.y) / tex_sz)
	sprite.scale = start_scale
	sprite.modulate = Color(color.r, color.g, color.b, 0.42)
	_fx_layer.add_child(sprite)

	var is_horizontal: bool = size.x >= size.y
	var end_scale := Vector2(start_scale.x * 1.05, 0.04) if is_horizontal else Vector2(0.04, start_scale.y * 1.05)

	var dur: float = 0.14
	var tw := sprite.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "scale", end_scale, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(sprite.queue_free)
	spawn_golden_ring(center, minf(size.x, size.y) * PHI, color)


func play_all_clear_celebration(board_center: Vector2) -> void:
	shake(10.0, INV_PHI2)
	spawn_golden_ring(board_center, 220.0, Color("#FDE68A"))
	var colors: Array[Color] = [
		Color("#FDE68A"),
		Color("#4AE3A7"),
		Color("#F59E0B"),
		Color("#C084FC"),
		Color("#60A5FA"),
		Color("#F87171"),
		Color("#34D399"),
		Color("#FBBF24")
	]
	# Altın Açı (137.508°) Phyllotaxis spiral patlaması
	for i in range(colors.size()):
		var angle: float = float(i) * GOLDEN_ANGLE
		var dist: float = 34.0 * sqrt(float(i + 1)) * INV_PHI * 1.6
		var offset := Vector2(cos(angle), sin(angle)) * dist
		burst_at(board_center + offset, colors[i], 13)
	burst_at(board_center, Color("#FEF08A"), 21)


func _build_soft_square_texture(px_size: int) -> ImageTexture:
	var img := Image.create(px_size, px_size, false, Image.FORMAT_RGBA8)
	var half: float = float(px_size - 1) * 0.5
	for y in range(px_size):
		for x in range(px_size):
			var dx: float = absf(float(x) - half) / maxf(1.0, half)
			var dy: float = absf(float(y) - half) / maxf(1.0, half)
			# Altın oranlı yumuşak kristal baklava/kare parçacık
			var diamond: float = (dx + dy) * INV_PHI + maxf(dx, dy) * INV_PHI2
			var alpha: float = clampf(1.0 - maxf(0.0, diamond - INV_PHI) / INV_PHI2, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha * alpha))
	return ImageTexture.create_from_image(img)


## Patlayan satırlardan yukarıdaki SKOR/ALTIN sayacına kavis çizerek uçan parıltı küreleri.
func fly_orbs_to(from_pos: Vector2, target_pos: Vector2, color: Color, count: int = 5, on_arrive: Callable = Callable()) -> void:
	if _fx_layer == null or DisplayServer.get_name() == "headless":
		return
	var n: int = clampi(count, 2, 10)
	for i in range(n):
		var orb := Control.new()
		orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orb.position = from_pos + Vector2(_rng.randf_range(-42.0, 42.0), _rng.randf_range(-16.0, 16.0))
		var orb_col: Color = color
		orb.draw.connect(func() -> void:
			orb.draw_circle(Vector2.ZERO, 9.5, Color(orb_col.r, orb_col.g, orb_col.b, 0.35))
			orb.draw_circle(Vector2.ZERO, 5.5, orb_col)
			orb.draw_circle(Vector2(-1.5, -1.5), 2.2, Color(1.0, 1.0, 1.0, 0.85))
		)
		_fx_layer.add_child(orb)
		var start_p: Vector2 = orb.position
		var ctrl_p: Vector2 = (start_p + target_pos) * 0.5 + Vector2(_rng.randf_range(-90.0, 90.0), -60.0)
		var dur: float = 0.28 + float(i) * 0.032
		var is_last: bool = (i == n - 1)
		var tw := orb.create_tween()
		tw.tween_method(func(t: float) -> void:
			var u: float = 1.0 - t
			orb.position = u * u * start_p + 2.0 * u * t * ctrl_p + t * t * target_pos
		, 0.0, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if is_last and on_arrive.is_valid():
				on_arrive.call()
			orb.queue_free()
		)


## Oyun içi anlık Yeni Rekor konfetisi (oyunu durdurmadan üstten yağar).
func play_record_confetti() -> void:
	if _fx_layer == null or DisplayServer.get_name() == "headless":
		return
	var vp: Viewport = get_viewport()
	var w: float = vp.get_visible_rect().size.x if vp != null else 720.0
	var cols: Array[Color] = [Color("#FDE047"), Color("#4AE3A7"), Color("#F59E0B"), Color("#C084FC"), Color("#60A5FA")]
	for i in range(5):
		var pos := Vector2(w * (0.15 + float(i) * 0.175), 90.0)
		burst_at(pos, cols[i], 14)
