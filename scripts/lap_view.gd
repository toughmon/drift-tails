class_name LapView
extends Control
## 랩 표시: "1바퀴" 글자와 깃발 그림. 달리는 중인 바퀴의 깃발이 색으로 채워진다.

var total := 2:
	set(v):
		total = v
		queue_redraw()
var current := 1:
	set(v):
		current = v
		queue_redraw()


func _draw() -> void:
	draw_style_box(HudStyle.panel(0.14), Rect2(Vector2.ZERO, size))
	draw_string(HudStyle.TITLE_FONT, Vector2(34, 78), "%d바퀴" % current, HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color.WHITE)
	for i in total:
		_draw_flag(Vector2(208 + i * 74, 22), i < current)


func _draw_flag(at: Vector2, on: bool) -> void:
	var pole := Color.WHITE if on else Color(1, 1, 1, 0.35)
	draw_line(at, at + Vector2(0, 66), pole, 6.0, true)
	for row in 3:
		for c in 4:
			var dark := (row + c) % 2 == 0
			var color := (Color("191a28") if dark else Color("f4f1ff")) if on else Color(1, 1, 1, 0.12 if dark else 0.28)
			draw_rect(Rect2(at + Vector2(4 + c * 13, row * 13), Vector2(13, 13)), color)
