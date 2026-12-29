class_name MagpieFlock
extends Node3D
## 까치떼. 카트를 줄에 매달아 들고 날다가, 내려놓으면 하늘로 흩어진다.

const LEAVE_TIME := 0.7
## 카트에서 본 까치들의 자리
const SPOTS: Array[Vector3] = [Vector3(-1.5, 2.5, -0.9), Vector3(-0.55, 3.0, -1.5), Vector3(0.55, 3.0, -1.5), Vector3(1.5, 2.5, -0.9), Vector3(-1.2, 2.75, 0.9), Vector3(1.2, 2.75, 0.9)]
const HOOK := Vector3(0.55, 0.75, 0.6)

var kart: Kart

var _arrive := 0.0
var _leave := 0.0
var _strings: MeshInstance3D

static var _string_mesh: ArrayMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var spots: Array[Transform3D] = []
	for at in SPOTS:
		# 뒤에서 봐도 날개 윗면이 보이게 고개를 든다
		spots.append(Transform3D(Basis.from_euler(Vector3(0.5, -at.x * 0.12, 0)), at))
	var birds := MultiMeshInstance3D.new()
	birds.multimesh = MeshKit.multimesh(ItemKit.magpie(), spots)
	birds.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 6, 8))
	add_child(birds)
	if _string_mesh == null:
		var k := MeshKit.new()
		for at in SPOTS:
			k.cone(Vector3(signf(at.x) * HOOK.x, HOOK.y, signf(at.z) * HOOK.z), at + Vector3(0, -0.12, 0), 0.018, 0.018, 4, Color("e2483d"))
		_string_mesh = k.commit()
	_strings = MeshInstance3D.new()
	_strings.mesh = _string_mesh
	_strings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_strings)
	_process(0.0)


func _process(delta: float) -> void:
	_arrive = minf(_arrive + delta / 0.3, 1.0)
	if kart.is_riding() and _leave == 0.0:
		var xf := kart.get_global_transform_interpolated()
		global_transform = xf.translated_local(Vector3.UP * 5.0 * pow(1.0 - _arrive, 2.0))
		return
	# 줄을 놓고 앞으로 날아오른다
	_strings.visible = false
	_leave += delta / LEAVE_TIME
	global_position += (Vector3.UP * 13.0 + kart.forward() * 30.0) * delta
	scale = Vector3.ONE * maxf(1.0 - _leave * _leave, 0.01)
	if _leave >= 1.0:
		queue_free()
