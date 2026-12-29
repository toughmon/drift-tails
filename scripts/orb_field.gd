class_name OrbField
extends Node3D
## 바람 구슬. 길을 가로질러 한 줄에 6개씩 놓고, 하나를 먹으면 아이템 하나를 준다. 먹힌 자리는 잠시 뒤 다시 찬다.
## 구슬이 많아도 MultiMesh 두 개(구슬·고리)로만 그린다.

const PICKUP_RADIUS := 2.1
const HEIGHT := 1.0
const RESPAWN_TIME := 0.35 ## 여덟 대가 몰려가도 바로 뒤차가 빈손으로 지나가지 않을 만큼 짧게
const PER_ROW := 6
const SIDE_GAP := 2.8 ## 한 줄 안에서 구슬 사이
const PAD_ROOM := 14.0 ## 부스트 패드와 겹치지 않게 비워 두는 거리

## 줄과 줄 사이. 트랙 길이에 맞춰 조금 늘거나 준다
@export var row_spacing := 100.0
@export var first_row_at := 60.0

var track: Track
var karts: Array[Kart] = []

## 구슬마다 트랙 오프셋과 가로 위치. AI 가 노릴 때도 쓴다.
var offsets := PackedFloat32Array()
var laterals := PackedFloat32Array()

var _positions := PackedVector3Array()
var _cooldowns := PackedFloat32Array()
var _sizes := PackedFloat32Array()
var _taken := PackedInt32Array()
var _rows := 0
var _row_gap := 0.0
## 카트마다 지금 지나는 줄과, 그 줄에서 이미 먹었는지
var _row_of: Dictionary[Kart, int] = {}
var _done: Dictionary[Kart, bool] = {}
var _balls: MultiMesh
var _rings: MultiMesh


func setup(p_track: Track, p_karts: Array[Kart]) -> void:
	track = p_track
	karts = p_karts
	_place_orbs()
	_balls = _make_multimesh(_ball_mesh())
	_rings = _make_multimesh(_ring_mesh())
	for i in _positions.size():
		_apply(i)


func is_ready_at(i: int) -> bool:
	return _cooldowns[i] <= 0.0


func _place_orbs() -> void:
	_rows = maxi(roundi(track.length / row_spacing), 1)
	_row_gap = track.length / _rows
	for row in _rows:
		var at := first_row_at + row * _row_gap
		for pad in track.boost_pads:
			if absf(pad.x - at) < PAD_ROOM:
				at = pad.x - PAD_ROOM
		for i in PER_ROW:
			var side := (i - (PER_ROW - 1) * 0.5) * SIDE_GAP
			offsets.append(at)
			laterals.append(side)
			_positions.append(track.point(at, side, HEIGHT))
	_cooldowns.resize(_positions.size())
	_sizes.resize(_positions.size())
	_sizes.fill(1.0)


func _physics_process(delta: float) -> void:
	_regrow(delta)
	for kart in karts:
		if kart.finished:
			continue
		# 줄은 일정한 간격으로 놓이므로, 카트와 가장 가까운 줄만 살펴보면 된다
		var row := posmod(roundi((kart.offset - first_row_at) / _row_gap), _rows)
		if _row_of.get(kart, -1) != row:
			_row_of[kart] = row
			_done[kart] = false
		if _done[kart]:
			continue # 한 줄에서 하나만. 옆 구슬은 뒤따르는 카트 몫이다
		var here := kart.global_position
		for i in range(row * PER_ROW, (row + 1) * PER_ROW):
			if _cooldowns[i] <= 0.0 and here.distance_squared_to(_positions[i]) < PICKUP_RADIUS * PICKUP_RADIUS:
				_cooldowns[i] = RESPAWN_TIME
				_sizes[i] = 0.0
				_taken.append(i)
				_apply(i)
				_done[kart] = true
				kart.pick_orb()
				break


## 먹힌 구슬만 따로 모아 두었다가 잠시 뒤 다시 키운다
func _regrow(delta: float) -> void:
	for n in range(_taken.size() - 1, -1, -1):
		var i := _taken[n]
		if _cooldowns[i] > 0.0:
			_cooldowns[i] -= delta
			continue
		_sizes[i] = minf(_sizes[i] + delta * 5.0, 1.0)
		_apply(i)
		if _sizes[i] >= 1.0:
			_taken.remove_at(n)


func _apply(i: int) -> void:
	var custom := Color(_sizes[i], fmod(i * 0.37, 1.0), 0, 0)
	_balls.set_instance_custom_data(i, custom)
	_rings.set_instance_custom_data(i, custom)


func _make_multimesh(mesh: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = _positions.size()
	for i in _positions.size():
		mm.set_instance_transform(i, Transform3D(Basis(), _positions[i]))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	return mm


func _orb_material(is_ring: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/orb.gdshader")
	mat.set_shader_parameter(&"is_ring", is_ring)
	return mat


func _ball_mesh() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 0.8
	m.height = 1.6
	m.radial_segments = 20
	m.rings = 10
	m.material = _orb_material(false)
	return m


func _ring_mesh() -> Mesh:
	var k := MeshKit.new()
	k.torus(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3.ZERO), 1.16, 0.045, Color.WHITE, 20, 4)
	return k.commit(_orb_material(true))
