class_name Minimap
extends Control
## 트랙 중심선에서 그대로 그리는 미니맵. 플레이어는 큰 화살표, 나머지는 색 점.

const MARGIN := 30.0

var _race: RaceManager
var _line := PackedVector2Array()
var _center := Vector2.ZERO
var _scale := 1.0


func setup(race: RaceManager) -> void:
	_race = race
	var points := PackedVector2Array()
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for i in 121:
		var p := race.track.position_at(i * race.track.length / 120.0)
		points.append(Vector2(p.x, p.z))
		lo = lo.min(points[i])
		hi = hi.max(points[i])
	_center = (lo + hi) * 0.5
	_scale = (minf(size.x, size.y) - MARGIN * 2.0) / maxf(hi.x - lo.x, hi.y - lo.y)
	_line.clear()
	for p in points:
		_line.append(_to_map(p))


func _to_map(p: Vector2) -> Vector2:
	return (p - _center) * _scale + size * 0.5


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _race == null:
		return
	draw_style_box(HudStyle.panel(), Rect2(Vector2.ZERO, size))
	draw_polyline(_line, Color(1, 1, 1, 0.9), 11.0, true)
	draw_polyline(_line, Color("8d97a8"), 6.0, true)
	draw_circle(_line[0], 6.0, Color("ffd23c"))
	for k in _race.karts:
		if k != _race.player:
			var at := _to_map(Vector2(k.global_position.x, k.global_position.z))
			draw_circle(at, 8.5, Color.WHITE, true, -1.0, true)
			draw_circle(at, 6.5, k.racer.kart_color, true, -1.0, true)
	var p := _race.player
	var center := _to_map(Vector2(p.global_position.x, p.global_position.z))
	var f3 := p.forward()
	var f := Vector2(f3.x, f3.z)
	var r := f.orthogonal()
	draw_colored_polygon(PackedVector2Array([center + f * 21, center - f * 14 + r * 15, center - f * 14 - r * 15]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([center + f * 15, center - f * 10 + r * 10, center - f * 10 - r * 10]), p.racer.glow_color)
