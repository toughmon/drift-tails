@tool
class_name Track
extends Node3D
## 트랙 한 개. 중심선 Path3D 하나에서 도로 메시·벽·순위·AI 라인·미니맵을 모두 뽑아낸다.
## 에디터에서 Path 곡선을 고친 뒤 "도로 다시 만들기"를 누르면 바로 반영된다.
##
## 규칙: 오프셋 = 출발선부터의 거리(m), lateral = 중심선에서 오른쪽이 +, curvature = 오른쪽으로 휘면 +.

signal rebuilt

const STEP := 1.0
const CURVE_WINDOW := 6.0
const PAD_LENGTH := 6.5
const PAD_HALF_WIDTH := 2.3
const SEARCH := 5 ## 직전 위치에서 앞뒤로 살펴보는 점(1m 간격) 개수. 가장 빠른 축지 부적도 한 프레임에 1.5m 다.

@export var theme: TrackTheme
@export var road_half_width := 8.5
@export var kerb_width := 1.2
@export var wall_lateral := 13.4
@export_tool_button("도로 다시 만들기", "Reload") var _rebuild_button := rebuild

@export_group("특수 구간 (출발선부터의 거리 m)")
## 살짝 미끄러운 구간 [시작, 끝]
@export var slippery_zones: Array[Vector2] = []
## 다리 [시작, 끝]
@export var bridges: Array[Vector2] = []
## 터널 [시작, 끝]
@export var tunnels: Array[Vector2] = []
## 부스트 패드 [시작 거리, 가로 위치]
@export var boost_pads: Array[Vector2] = []

var length := 0.0

var _positions := PackedVector3Array()
var _forwards := PackedVector3Array()
var _yaws := PackedFloat32Array()
var _curvatures := PackedFloat32Array()
var _into_path := Transform3D.IDENTITY

@onready var path: Path3D = $Path


func _ready() -> void:
	Quality.apply(self)
	if theme == null:
		theme = TrackTheme.new()
	rebuild()


func rebuild() -> void:
	_bake()
	var old := get_node_or_null(^"Road")
	if old:
		remove_child(old)
		old.queue_free()
	var road := RoadBuilder.build(self)
	road.name = "Road"
	add_child(road)
	rebuilt.emit()


func _bake() -> void:
	var curve := path.curve
	_into_path = path.global_transform.affine_inverse()
	length = curve.get_baked_length()
	var n := int(length / STEP)
	_positions.resize(n)
	_forwards.resize(n)
	_yaws.resize(n)
	_curvatures.resize(n)
	for i in n:
		_positions[i] = path.transform * curve.sample_baked(i * length / n, true)
	for i in n:
		var f := (_positions[(i + 1) % n] - _positions[(i - 1 + n) % n]).normalized()
		_forwards[i] = f
		_yaws[i] = atan2(-f.x, -f.z)
	var w := int(CURVE_WINDOW / STEP)
	for i in n:
		var turn := wrapf(_yaws[(i + w) % n] - _yaws[(i - w + n) % n], -PI, PI)
		_curvatures[i] = -turn / (2.0 * CURVE_WINDOW)


# --- 트랙 좌표 -------------------------------------------------------------

func _index(at: float) -> float:
	return fposmod(at, length) / length * _positions.size()


func position_at(at: float) -> Vector3:
	var f := _index(at)
	var i := int(f) % _positions.size()
	return _positions[i].lerp(_positions[(i + 1) % _positions.size()], f - floorf(f))


func forward_at(at: float) -> Vector3:
	return _forwards[int(_index(at)) % _forwards.size()]


## 수평 오른쪽 방향
func right_at(at: float) -> Vector3:
	var yaw := yaw_at(at)
	return Vector3(cos(yaw), 0, -sin(yaw))


func yaw_at(at: float) -> float:
	var f := _index(at)
	var i := int(f) % _yaws.size()
	return lerp_angle(_yaws[i], _yaws[(i + 1) % _yaws.size()], f - floorf(f))


func curvature_at(at: float) -> float:
	return _curvatures[int(_index(at)) % _curvatures.size()]


## 트랙 전체에서 가장 가까운 오프셋
func closest_offset(world_pos: Vector3) -> float:
	return path.curve.get_closest_offset(_into_path * world_pos)


## 직전 오프셋 근처에서만 찾는다. 고가도로처럼 길이 위아래로 겹쳐도 다른 층과 헷갈리지 않는다.
func closest_offset_near(world_pos: Vector3, hint: float) -> float:
	var n := _positions.size()
	var center := int(_index(hint))
	var best := INF
	var best_i := center
	for k in range(-SEARCH, SEARCH + 1):
		var i := posmod(center + k, n)
		var d := world_pos.distance_squared_to(_positions[i])
		if d < best:
			best = d
			best_i = i
	var spacing := length / n
	var refine := clampf((world_pos - _positions[best_i]).dot(_forwards[best_i]), -spacing, spacing)
	return fposmod(best_i * spacing + refine, length)


func lateral_at(world_pos: Vector3, at: float) -> float:
	return (world_pos - position_at(at)).dot(right_at(at))


## 도로 표면에 붙은 좌표계 (경사 포함)
func surface_transform(at: float, side := 0.0) -> Transform3D:
	var r := right_at(at)
	var f := forward_at(at)
	return Transform3D(Basis(r, r.cross(f), -f), position_at(at) + r * side)


## 중심선에서 옆으로 side, 위로 up 만큼 떨어진 점
func point(at: float, side: float, up := 0.0) -> Vector3:
	return position_at(at) + right_at(at) * side + Vector3.UP * up


static func in_zone(zones: Array[Vector2], at: float) -> bool:
	for z in zones:
		if at >= z.x and at <= z.y:
			return true
	return false


## 이 자리에 있는 부스트 패드의 번호. 없으면 -1.
func pad_at(at: float, side: float) -> int:
	for i in boost_pads.size():
		var along := at - boost_pads[i].x
		if along > -0.6 and along < PAD_LENGTH and absf(side - boost_pads[i].y) < PAD_HALF_WIDTH + 0.5:
			return i
	return -1


func is_deck(at: float) -> bool:
	return theme.elevated or in_zone(bridges, at)
