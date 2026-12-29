@tool
class_name StarRow
extends Control
## 별 세 개로 보여 주는 트랙 난이도

@export_range(0, 3) var filled := 1:
	set(v):
		filled = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(168, 76)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	for i in 3:
		var c := Vector2(28 + i * 56, size.y * 0.5 + 2)
		for layer in 2:
			var points := PackedVector2Array()
			for k in 10:
				var a := TAU * k / 10.0 - PI * 0.5
				points.append(c + Vector2(cos(a), sin(a)) * ((26.0 if k % 2 == 0 else 12.5) - layer * 4.0))
			var inner := Color("ffc53d") if i < filled else Color("2a2f5c")
			draw_colored_polygon(points, (Color("b86a12") if i < filled else Color("4a5599")) if layer == 0 else inner)
