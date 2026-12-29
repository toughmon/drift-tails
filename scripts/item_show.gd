class_name ItemShow
extends Node3D
## 아이템을 쓸 때 카트 곁에 잠깐 나타나는 소품: 휘두르는 도깨비방망이와 울리는 징.
## 내려치는 순간 beat 를 보낸다. 효과는 그때 일어난다.

signal beat

const LIFE := 1.05
const BEAT := 0.34

var kart: Kart
var gong := false

var _age := 0.0
var _struck := false
var _hand: Node3D ## 휘두르는 쪽 (방망이 또는 징채)
var _bell: Node3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if gong:
		_bell = _mesh(ItemKit.gong(), Vector3.ZERO)
		_hand = _mesh(ItemKit.mallet(), Vector3(0.75, -0.1, 0.42))
	else:
		_hand = _mesh(ItemKit.club(), Vector3(-0.35, 0.0, 0.0))
	_process(0.0)


func _mesh(mesh: Mesh, at: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= BEAT and not _struck:
		_struck = true
		beat.emit()
	if _age >= LIFE:
		queue_free()


func _process(_delta: float) -> void:
	var xf := kart.get_global_transform_interpolated()
	# 내 카트는 앞길을 가리지 않게 옆에서 작게
	var size := 0.9 if kart.is_player else 1.05
	var home := Vector3(-1.9, 1.2, 0.0) if kart.is_player else Vector3(0, 2.1, 0.2)
	size *= clampf(_age / 0.12, 0.05, 1.0) * clampf((LIFE - _age) / 0.18, 0.05, 1.0)
	global_transform = Transform3D(xf.basis.scaled(Vector3.ONE * size), xf * home)
	# 뒤로 젖혔다가 내려친다
	var t := clampf(_age / BEAT, 0.0, 1.0)
	var swing := lerpf(0.35, 0.8, t / 0.55) if t < 0.55 else lerpf(0.8, -0.95, ease((t - 0.55) / 0.45, 1.8))
	var after := maxf(_age - BEAT, 0.0)
	if gong:
		_hand.rotation = Vector3(-0.9 * (swing - 0.8) - 1.0 * after, 0.0, 0.5)
		_bell.rotation = Vector3(sin(after * 38.0) * 0.16 * exp(-after * 4.0), 0.0, 0.0)
	else:
		_hand.rotation.z = swing + sin(after * 30.0) * 0.18 * exp(-after * 7.0)
