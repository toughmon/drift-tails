class_name SpringPad
extends Node3D
## 스프링 패드 소품. 카트를 튕겨 올리고 잠시 뒤 사라진다.

static var _base: ArrayMesh
static var _coil: ArrayMesh
static var _top: ArrayMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build_meshes()
	var parts: Array[MeshInstance3D] = []
	for mesh: Mesh in [_base, _coil, _top]:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		add_child(mi)
		parts.append(mi)
	var coil := parts[1]
	var top := parts[2]
	coil.scale.y = 0.15
	top.position.y = 0.35
	var tween := create_tween().set_parallel()
	tween.tween_property(coil, "scale:y", 1.0, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(top, "position:y", 1.45, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.chain().tween_interval(0.5)
	tween.chain().tween_property(self, "scale", Vector3.ONE * 0.01, 0.25)
	tween.chain().tween_callback(queue_free)


static func _build_meshes() -> void:
	if _base:
		return
	var red := Color("e2483d")
	var steel := Color("7c8696")
	var k := MeshKit.new()
	k.box_at(Vector3(0, 0.1, 0), Vector3(2.5, 0.2, 2.5), Color("3f8fe0"))
	k.box_at(Vector3(0, 0.23, 0), Vector3(1.9, 0.08, 1.9), red)
	_base = k.commit()
	k = MeshKit.new()
	var turns := 4
	var steps := turns * 8
	for i in steps:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 1) / 8.0
		k.cone(Vector3(cos(a0) * 0.55, 0.25 + 1.15 * i / steps, sin(a0) * 0.55), Vector3(cos(a1) * 0.55, 0.25 + 1.15 * (i + 1) / steps, sin(a1) * 0.55), 0.07, 0.07, 5, steel.lightened(0.3))
	_coil = k.commit()
	k = MeshKit.new()
	k.box_at(Vector3.ZERO, Vector3(2.3, 0.18, 2.3), steel)
	k.box_at(Vector3(0, 0.12, 0), Vector3(2.0, 0.08, 2.0), red)
	for i in 2:
		for s: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.UP, s * 0.7), Vector3(s * 0.3, 0.18, -0.1 + i * 0.55)), Vector3(0.85, 0.05, 0.22), Color("fff4e6"))
	_top = k.commit()
