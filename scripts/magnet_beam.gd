class_name MagnetBeam
extends MeshInstance3D
## 자석 효과: 끌어당기는 카트와 앞 카트 사이에 빨강·파랑 물결이 이어진다.

const COLORS: Array[Color] = [Color("ff5a5a"), Color("6fb8ff"), Color("ffffff")]
const STEPS := 30

var puller: Kart

var _mesh := ImmediateMesh.new()
var _time := 0.0


func _ready() -> void:
	mesh = _mesh
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat


func _process(delta: float) -> void:
	if puller.magnet_left <= 0.0 or puller.magnet_target == null:
		queue_free()
		return
	_time += delta
	global_transform = Transform3D.IDENTITY
	var a := puller.get_global_transform_interpolated() * Vector3(0, 1.1, -1.6)
	var b := puller.magnet_target.get_global_transform_interpolated() * Vector3(0, 1.0, 1.6)
	var dir := (b - a).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	_mesh.clear_surfaces()
	for c in COLORS.size():
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in STEPS + 1:
			var t := float(i) / STEPS
			var swing := sin(t * 8.0 - _time * 16.0 + c * 2.1) * 0.8 * sin(PI * t)
			var p := a.lerp(b, t) + side * swing + Vector3.UP * (sin(PI * t) * (1.5 + c * 0.5))
			var color := COLORS[c]
			color.a = 0.9 * (1.0 - absf(t * 2.0 - 1.0) * 0.45)
			# 구슬이 끌려오듯 굵은 마디가 앞 카트에서 내 쪽으로 흐른다
			var wide := 0.15 + 0.2 * pow(0.5 + 0.5 * sin(t * 22.0 + _time * 24.0 + c), 3.0)
			for s: float in [-1.0, 1.0]:
				_mesh.surface_set_color(color)
				_mesh.surface_add_vertex(p + (Vector3.UP + side) * s * wide)
		_mesh.surface_end()
