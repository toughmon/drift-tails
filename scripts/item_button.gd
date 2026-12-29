class_name ItemButton
extends Control
## 아이템 칸이자 터치 버튼. 큰 동그라미가 지금 쓸 아이템, 왼쪽 위 작은 동그라미가 다음 아이템.

const NAME_TIME := 2.0
const SECOND_AT := Vector2(-134, -128) ## 큰 칸 가운데에서 본 작은 칸 자리
const SECOND_RADIUS := 62.0

var _kart: Kart
var _time := 0.0
var _pulse: Array[float] = [0.0, 0.0] ## 칸마다 아이템이 들어올 때 한 번 커진다
var _slide := 0.0 ## 앞 아이템을 쓰면 다음 것이 큰 칸으로 미끄러져 온다. 1에서 0으로
var _name_left := 0.0 ## 받은 아이템의 이름을 잠깐 보여 준다
var _name_slot := 0


func setup(kart: Kart) -> void:
	_kart = kart
	kart.item_gained.connect(_on_item_gained)
	kart.item_used.connect(_on_item_used)


func _on_item_gained() -> void:
	_name_slot = _kart.items.size() - 1
	_name_left = NAME_TIME
	_pulse[_name_slot] = 1.0


func _on_item_used(_item: int) -> void:
	_pulse[0] = 0.5
	_slide = 1.0
	if _name_slot == 0:
		_name_left = 0.0
	_name_slot = 0


## 손가락이 두 칸 중 어디에 닿았든 아이템을 쓴다. 조향으로 새지 않게 조금 넉넉히 잡는다.
func covers(at: Vector2) -> bool:
	var c := global_position + size * 0.5
	return at.distance_to(c) < size.x * 0.55 or at.distance_to(c + SECOND_AT) < SECOND_RADIUS + 22.0


func radius() -> float:
	return size.x * 0.5 - 34.0


func _process(delta: float) -> void:
	_time += delta
	for i in _pulse.size():
		_pulse[i] = move_toward(_pulse[i], 0.0, delta * 2.5)
	_slide = move_toward(_slide, 0.0, delta * 6.0)
	_name_left = maxf(_name_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if _kart == null:
		return
	var c := size * 0.5
	var r := radius()
	var second := c + SECOND_AT
	var count := _kart.items.size()
	if _name_left > 0.0 and _name_slot < count: # 칸 밑에서 미끄러져 나오도록 먼저 그린다
		var right := c + Vector2(-r - 44.0, 0) if _name_slot == 0 else second + Vector2(-SECOND_RADIUS - 30.0, 0)
		_draw_name(right, _kart.items[_name_slot])
	_draw_slot(second, SECOND_RADIUS, 6.0, count > 1, _pulse[1])
	_draw_slot(c, r, 8.0, count > 0, _pulse[0])
	if count > 1:
		_draw_icon(_kart.items[1], second, SECOND_RADIUS * 1.5 * (1.0 + _pulse[1] * 0.25))
	if count > 0:
		var ease_out := _slide * _slide
		var wide := lerpf(r, SECOND_RADIUS, ease_out) * 1.5
		_draw_icon(_kart.items[0], c.lerp(second, ease_out), wide * (1.0 + _pulse[0] * 0.25 + sin(_time * 5.0) * 0.03))


func _draw_slot(at: Vector2, r: float, rim: float, filled: bool, pulse: float) -> void:
	draw_circle(at, r + rim + pulse * 10.0, HudStyle.GOLD if filled else Color(1, 1, 1, 0.4), true, -1.0, true)
	draw_circle(at, r, Color("2c3474") if filled else Color(HudStyle.INK, 0.78), true, -1.0, true)


func _draw_icon(item: int, at: Vector2, wide: float) -> void:
	draw_texture_rect(Items.INFO[item].icon, Rect2(at - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false)


## 칸 왼쪽에 이름표
func _draw_name(right: Vector2, item: int) -> void:
	var font := HudStyle.TITLE_FONT
	var text: String = Items.INFO[item].name
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
	var fade := minf(_name_left / 0.25, 1.0)
	var slide := (1.0 - minf((NAME_TIME - _name_left) / 0.18, 1.0)) * 60.0
	var box := Rect2(right + Vector2(-wide - 56.0 + slide, -42.0), Vector2(wide + 56.0, 84.0))
	var style: StyleBoxFlat = HudStyle.panel(0.14).duplicate() # 같이 쓰는 판이라 복사해서 흐리게 한다
	style.bg_color.a *= fade
	style.border_color.a *= fade
	draw_style_box(style, box)
	draw_string(font, box.position + Vector2(28.0, 60.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color(1.0, 0.86, 0.35, fade))
