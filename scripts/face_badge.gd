@tool
class_name FaceBadge
extends Control
## 두 모서리를 비스듬히 자른 명패 안의 레이서 얼굴. 스티커, 순위표, 고르기 버튼에서 같이 쓴다.

@export var racer: RacerData:
	set(v):
		racer = v
		queue_redraw()
## 아직 못 받은 스티커는 어두운 그림자로
@export var locked := false:
	set(v):
		locked = v
		queue_redraw()
@export var ring := Color(1, 1, 1, 0.85):
	set(v):
		ring = v
		queue_redraw()


static var _portraits: Dictionary[StringName, Texture2D] = {}


static func portrait(id: StringName) -> Texture2D:
	if not _portraits.has(id): # 그린 뒤에도 그림이 남아 있어야 하므로 붙잡아 둔다
		_portraits[id] = load("res://assets/portraits/%s.png" % id)
	return _portraits[id]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if racer == null:
		return
	var side := minf(size.x, size.y)
	var box := Rect2((size - Vector2.ONE * side) * 0.5, Vector2.ONE * side)
	var edge := maxf(side * 0.035, 2.0)
	if locked:
		draw_colored_polygon(_plate(box, 0.0), Color(0.24, 0.28, 0.5, 0.5))
		var rim := _plate(box, edge * 0.5)
		rim.append(rim[0])
		draw_polyline(rim, Color(1, 1, 1, 0.2), edge * 0.7, true)
	else:
		draw_colored_polygon(_plate(box, 0.0), ring)
		# 위는 카트 색, 아래로 갈수록 어둡게
		var back := _plate(box, edge)
		var colors := PackedColorArray()
		for p in back:
			var t := (p.y - box.position.y) / side
			colors.append(racer.kart_color.lerp(racer.glow_color, 0.12).lightened(0.12).lerp(Color("0f1230"), smoothstep(0.1, 1.05, t)))
		draw_polygon(back, colors)
	var inside := _plate(box, edge)
	var uvs := PackedVector2Array()
	for p in inside:
		uvs.append((p - box.position) / side)
	draw_colored_polygon(inside, Color(0.0, 0.0, 0.03, 0.6) if locked else Color.WHITE, uvs, portrait(racer.id))


## 왼쪽 위와 오른쪽 아래를 자른 네모
static func _plate(box: Rect2, inset: float) -> PackedVector2Array:
	var b := box.grow(-inset)
	var cut := box.size.x * 0.2
	return PackedVector2Array([
		b.position + Vector2(cut, 0), Vector2(b.end.x, b.position.y), Vector2(b.end.x, b.end.y - cut),
		Vector2(b.end.x - cut, b.end.y), Vector2(b.position.x, b.end.y), b.position + Vector2(0, cut),
	])
