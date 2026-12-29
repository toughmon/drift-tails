class_name ClockWave
extends Node3D
## 스톱워치 효과: 쓴 카트에서 파란 시계 고리가 퍼져 나간다.

const LIFE := 1.1

var source: Kart

var _age := 0.0
var _material: StandardMaterial3D
var _rings: Array[MeshInstance3D] = []

static var _ring: ArrayMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = Color(0.45, 0.78, 1.0, 0.8)
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _ring == null:
		var k := MeshKit.new()
		k.torus(Transform3D.IDENTITY, 1.0, 0.03, Color.WHITE, 48, 4)
		# 시계 눈금
		for i in 12:
			var a := TAU * i / 12.0
			k.box(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * 0.9), Vector3(0.12 if i % 3 else 0.2, 0.02, 0.03), Color.WHITE)
		_ring = k.commit()
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = _ring
		mi.material_override = _material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_rings.append(mi)


func _process(delta: float) -> void:
	_age += delta
	if _age > LIFE:
		queue_free()
		return
	global_position = source.get_global_transform_interpolated().origin + Vector3.UP * 0.8
	_material.albedo_color.a = 0.8 * (1.0 - _age / LIFE)
	for i in _rings.size():
		var t := clampf(_age / LIFE * 1.3 - i * 0.15, 0.0, 1.0)
		_rings[i].scale = Vector3.ONE * lerpf(1.0, 55.0, t * t)
		_rings[i].rotation.y = _age * (2.0 - i)
