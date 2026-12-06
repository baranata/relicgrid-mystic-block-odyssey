extends Control
## Görünmez dokunma halkası: düğmenin GÖRÜNÜŞÜNÜ değiştirmeden dokunma alanını ~48 dp'ye büyütür.
## Düğmenin çocuğudur, çizim yapmaz. Kurallar (ThemeManager.hit_owner_at):
## - Düğmenin kendi alanında hiçbir şey yapmaz (orayı düğme kendisi işler).
## - Başka bir düğmenin gerçek alanına ya da tahta/tepsi gibi engel alanlarına taşmaz.
## - İki halka çakışırsa dokunuş en yakın düğmeye gider (belirsizlik yok).
## - Basıp sürükleyince (kaydırma) basma iptal olur.

const DRAG_CANCEL: float = 14.0

var _down: bool = false
var _down_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	name = "HitPad"
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	set_meta("touch_exempt", true)
	var b: Control = get_parent() as Control
	if b != null:
		b.resized.connect(refresh)
		b.visibility_changed.connect(refresh)
	get_viewport().size_changed.connect(refresh)
	refresh()


## Halka payını düğmenin o anki boyutuna göre yeniden hesaplar.
func refresh() -> void:
	var b: Control = get_parent() as Control
	if b == null:
		return
	var need: float = ThemeManager.hit_min_units()
	var px: float = maxf(0.0, (need - b.size.x) * 0.5)
	var py: float = maxf(0.0, (need - b.size.y) * 0.5)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = -px
	offset_right = px
	offset_top = -py
	offset_bottom = py
	visible = px > 0.5 or py > 0.5


func _has_point(point: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return false
	var b: BaseButton = get_parent() as BaseButton
	if b == null or b.disabled or not b.is_visible_in_tree():
		return false
	var gp: Vector2 = get_global_transform() * point
	if b.get_global_rect().has_point(gp):
		return false  # düğmenin kendi alanı: düğme işler
	return ThemeManager.hit_owner_at(gp) == b


func _gui_input(event: InputEvent) -> void:
	var b: BaseButton = get_parent() as BaseButton
	if b == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
			_down_pos = event.global_position
			accept_event()
		elif _down:
			_down = false
			accept_event()
			if b.disabled or event.global_position.distance_to(_down_pos) > DRAG_CANCEL:
				return
			if not _has_point(get_global_transform().affine_inverse() * event.global_position):
				return
			activate(b)
	elif event is InputEventMouseMotion and _down:
		if event.global_position.distance_to(_down_pos) > DRAG_CANCEL:
			_down = false


## Düğmeye normal dokunuşla aynı sonucu verir.
static func activate(b: BaseButton) -> void:
	if b.disabled:
		return
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	b.pressed.emit()
