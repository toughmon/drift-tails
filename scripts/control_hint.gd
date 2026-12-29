class_name ControlHint
extends Control
## 처음 한두 판만, 출발 전에 보여 주는 조작 안내. 지금 쓰는 기기에 맞는 그림으로 바꾼다.

const FIRST_RACES := 2 ## 스티커가 이만큼 모이기 전까지 보여 준다
const KEY := 92.0
const INK := HudStyle.INK

## [키에 적을 글들, 하는 일]. "<" 와 ">" 는 화살표로 그린다.
var _groups: Array[Array] = [[["<", ">"], "움직이기"], [["스페이스"], "아이템 쓰기"]]


func _ready() -> void:
	visible = SaveData.stickers.size() < FIRST_RACES
	if OS.has_feature("mobile"):
		_groups = [[["화면 왼쪽", "화면 오른쪽"], "움직이기"], [["큰 동그라미"], "아이템 쓰기"]]
	elif not Input.get_connected_joypads().is_empty():
		_groups = [[["왼쪽 스틱"], "움직이기"], [["아무 버튼"], "아이템 쓰기"]]


## 출발하면 조금 뒤에 사라진다
func fade_out() -> void:
	if not visible:
		return
	var tween := create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(hide)


func _draw() -> void:
	var font := get_theme_default_font()
	var widths := PackedFloat32Array()
	var total := 70.0 * (_groups.size() - 1)
	for g in _groups:
		var w: float = 14.0 * (g[0].size() - 1)
		for key: String in g[0]:
			w += _key_width(font, key)
		widths.append(w)
		total += w
	var x := (size.x - total) * 0.5
	for i in _groups.size():
		var left := x
		for key: String in _groups[i][0]:
			_draw_key(font, Vector2(left, 0), key)
			left += _key_width(font, key) + 14.0
		var middle := x + widths[i] * 0.5
		var caption: String = _groups[i][1]
		var wide := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		var at := Vector2(middle - wide * 0.5, KEY + 60.0)
		draw_string_outline(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, 16, INK)
		draw_string(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color.WHITE)
		x += widths[i] + 70.0


func _key_width(font: Font, key: String) -> float:
	return KEY if key in ["<", ">"] else font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 56.0


## 입체로 보이는 키캡 하나
func _draw_key(font: Font, at: Vector2, key: String) -> void:
	var wide := _key_width(font, key)
	var cap := StyleBoxFlat.new()
	cap.bg_color = Color.WHITE
	cap.set_corner_radius_all(10)
	cap.border_width_bottom = 9
	cap.border_color = Color("8f9ad0")
	draw_style_box(cap, Rect2(at, Vector2(wide, KEY)))
	var c := at + Vector2(wide, KEY - 9.0) * 0.5
	if key in ["<", ">"]:
		var s := -1.0 if key == "<" else 1.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(s * 24, 0), c + Vector2(-s * 16, -24), c + Vector2(-s * 16, 24)]), INK)
	else:
		draw_string(font, c + Vector2(-wide * 0.5 + 28.0, 17.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, INK)
