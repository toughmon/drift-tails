extends Control
## 역주행 안내: 돌아가야 할 방향을 알려 주는 큰 유턴 화살표.

var _time := 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5 + Vector2(0, sin(_time * 6.0) * 10.0)
	for pass_index in 2:
		var color := Color("2c3140") if pass_index == 0 else Color("ffd23c")
		var w := 66.0 if pass_index == 0 else 46.0
		var grow := 13.0 if pass_index == 0 else 0.0
		draw_line(c + Vector2(80, 130 + grow), c + Vector2(80, -20), color, w)
		draw_arc(c + Vector2(0, -20), 80.0, PI, TAU, 32, color, w)
		draw_line(c + Vector2(-80, -22), c + Vector2(-80, 50), color, w)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-80 - 78 - grow * 1.7, 42 - grow), c + Vector2(-80 + 78 + grow * 1.7, 42 - grow), c + Vector2(-80, 140 + grow * 1.6),
		]), color)
