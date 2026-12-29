class_name RingWave
extends Node3D
## 카트에서 퍼져 나가는 고리. 스톱워치는 눈금이 있는 파란 시계 고리, 징은 금빛 소리 물결.

var source: Kart
var color := Color(0.45, 0.78, 1.0, 0.8)
var reach := 55.0
var life := 1.1
var ticks := true ## 시계 눈금

var _age := 0.0
var _material: StandardMaterial3D
var _rings: Array[MeshInstance3D] = []

static var _meshes: Dictionary[bool, ArrayMesh] = {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = color
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = _ring(ticks)
		mi.material_override = _material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_rings.append(mi)
	_process(0.0)


static func _ring(with_ticks: bool) -> ArrayMesh:
	if not _meshes.has(with_ticks):
		var k := MeshKit.new()
		k.torus(Transform3D.IDENTITY, 1.0, 0.03, Color.WHITE, 48, 4)
		for i in 12 if with_ticks else 0:
			var a := TAU * i / 12.0
			k.box(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * 0.9), Vector3(0.12 if i % 3 else 0.2, 0.02, 0.03), Color.WHITE)
		_meshes[with_ticks] = k.commit()
	return _meshes[with_ticks]


func _process(delta: float) -> void:
	_age += delta
	if _age > life:
		queue_free()
		return
	global_position = source.get_global_transform_interpolated().origin + Vector3.UP * 0.8
	_material.albedo_color.a = color.a * (1.0 - _age / life)
	for i in _rings.size():
		var t := clampf(_age / life * 1.3 - i * 0.15, 0.0, 1.0)
		_rings[i].scale = Vector3.ONE * lerpf(1.0, reach, t * t if ticks else t)
		_rings[i].rotation.y = _age * (2.0 - i)
