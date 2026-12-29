class_name HudStyle
extends RefCounted
## HUD 여러 곳에서 같이 쓰는 어두운 판. 왼쪽에 금빛 줄이 있다.

const NAVY := Color(0.043, 0.051, 0.141, 0.74)
const INK := Color("0b0d24")
const GOLD := Color("ffc53d")
const TITLE_FONT := preload("res://assets/fonts/BlackHanSans-Regular.ttf")

static var _panels: Dictionary[float, StyleBoxFlat] = {}


## lean = 오른쪽으로 기울이는 정도
static func panel(lean := 0.0) -> StyleBoxFlat:
	if not _panels.has(lean):
		var style := StyleBoxFlat.new()
		style.bg_color = NAVY
		style.skew = Vector2(lean, 0)
		style.set_corner_radius_all(10)
		style.border_width_left = 7
		style.border_color = GOLD
		style.anti_aliasing = true
		_panels[lean] = style
	return _panels[lean]
