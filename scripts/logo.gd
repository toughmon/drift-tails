@tool
class_name Logo
extends Control
## 게임 이름. 앞으로 쏠린 두꺼운 글자에 금빛을 입히고, 뒤로 속도의 칼자국이 지나간다.

const LINES: Array[String] = ["드리프트", "테일즈"]
const TAG := "설화 레이서"
const INK := Color("0b0d24")
const CRIMSON := Color("c81f36")
const FONT := preload("res://assets/fonts/BlackHanSans-Regular.ttf")
const LEAN := -0.2

@export var font_size := 230:
	set(v):
		font_size = v
		queue_redraw()

var _time := 0.0
var _face := Control.new()


func _ready() -> void:
	# 글자 겉면만 따로 그려서 금빛 그러데이션 셰이더를 건다
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/logo.gdshader")
	mat.set_shader_parameter(&"size", float(font_size))
	_face.material = mat
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(func() -> void: _write(_face, 0, Color.WHITE))
	add_child(_face, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		_face.material.set_shader_parameter(&"shine", fmod(_time * 0.28, 1.6) * 1.6 - 0.4)


func _draw() -> void:
	# 칼자국 세 줄
	for d: Array in [[0.40, 26.0, CRIMSON, -60.0, 990.0], [0.47, 12.0, Color("ffc53d"), 40.0, 1060.0], [0.92, 20.0, Color("35c8ff"), 120.0, 900.0]]:
		var y: float = size.y * d[0]
		var h: float = d[1]
		draw_colored_polygon(PackedVector2Array([Vector2(d[3], y), Vector2(d[4], y - 46.0), Vector2(d[4] - 70.0, y - 46.0 + h), Vector2(d[3] + 60.0, y + h)]), d[2])
	_write(self, 76, CRIMSON)
	_write(self, 54, INK)
	# 이름표
	var wide := FONT.get_string_size(TAG, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	var at := Vector2(size.x - 96.0, size.y - 84.0)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-20, -50), at + Vector2(wide + 44, -50), at + Vector2(wide + 28, 18), at + Vector2(-36, 18)]), INK)
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(LEAN, 1), at))
	draw_string(FONT, Vector2.ZERO, TAG, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color("8fe6ff"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## outline 이 0 이면 글자 겉면, 아니면 그 굵기의 테두리
func _write(on: Control, outline: int, color: Color) -> void:
	for i in LINES.size():
		on.draw_set_transform_matrix(Transform2D(Vector2(1, -0.045), Vector2(LEAN, 1), Vector2(66.0 + i * 96.0, font_size * (0.94 + i * 0.86))))
		if outline > 0:
			on.draw_string_outline(FONT, Vector2(0, 8), LINES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, color)
		else:
			on.draw_string(FONT, Vector2.ZERO, LINES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)
