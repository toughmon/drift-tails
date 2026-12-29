class_name SkidMarks
extends MeshInstance3D
## 드리프트하거나 기름에 미끄러질 때 길에 남는 타이어 자국.
## 모든 카트의 자국을 큰 메시 하나(고리처럼 돌려쓰는 버퍼)에 모아서 드로우콜은 언제나 하나다.

const CAPACITY := 1400
const SPACING := 0.8 ## 자국 한 칸의 길이(m)
const HALF_WIDTH := 0.2
const LIFT := 0.035
const LIFE := 5.0
const CORNERS: Array[int] = [0, 1, 3, 0, 3, 2]

var karts: Array[Kart] = []

var _now := 0.0
var _next := 0
var _last: Dictionary[Kart, Array] = {} ## 카트 → [왼쪽 두 점, 오른쪽 두 점, 중심]
var _mat: ShaderMaterial
var _surface: ArrayMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/skid.gdshader")
	_mat.set_shader_parameter(&"life", LIFE)
	_mat.render_priority = -1 # 웅덩이·리본보다 먼저
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	verts.resize(CAPACITY * 6)
	var colors := PackedColorArray()
	colors.resize(CAPACITY * 6)
	var uvs := PackedVector2Array()
	uvs.resize(CAPACITY * 6)
	var born := PackedVector2Array()
	born.resize(CAPACITY * 6)
	born.fill(Vector2(-LIFE * 2.0, 0))
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = born
	_surface = ArrayMesh.new()
	_surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	mesh = _surface
	material_override = _mat


func _physics_process(delta: float) -> void:
	_now += delta
	_mat.set_shader_parameter(&"now", _now)
	for kart in karts:
		if (kart.drifting or kart.slip_left > 0.0) and not kart.is_airborne() and not kart.on_grass:
			_draw_from(kart)
		else:
			_last.erase(kart)


func _draw_from(kart: Kart) -> void:
	var center := kart.global_position
	var fresh := not _last.has(kart)
	if not fresh and center.distance_squared_to(_last[kart][2]) < SPACING * SPACING:
		return
	var wheels := kart.global_transform * kart.visual.transform
	var across := wheels.basis.x.normalized() * HALF_WIDTH
	var marks := []
	for side: float in [-1.0, 1.0]:
		# 뒷바퀴 바로 아래, 경사에 붙여서
		var at := wheels * Vector3(MachineKit.REAR_WHEEL.x * side, LIFT, MachineKit.REAR_WHEEL.z)
		marks.append([at - across, at + across])
	if not fresh:
		for i in 2:
			_stamp(_last[kart][i], marks[i], 0.0 if _last[kart][3] else 1.0)
	_last[kart] = [marks[0], marks[1], center, fresh]


## 사각형 한 칸을 버퍼에 덮어쓴다. from_alpha = 0 이면 자국이 서서히 시작된다.
func _stamp(from: Array, to: Array, from_alpha: float) -> void:
	var points: Array[Vector3] = [from[0], from[1], to[0], to[1]]
	var verts := PackedByteArray()
	verts.resize(6 * 12)
	var attributes := PackedByteArray()
	attributes.resize(6 * 20) # 색 4 + UV 8 + UV2 8
	for i in 6:
		var corner := CORNERS[i]
		var p := points[corner]
		verts.encode_float(i * 12, p.x)
		verts.encode_float(i * 12 + 4, p.y)
		verts.encode_float(i * 12 + 8, p.z)
		var o := i * 20
		attributes.encode_u32(o, 0x00ffffff | (int((from_alpha if corner < 2 else 1.0) * 255.0) << 24))
		attributes.encode_float(o + 4, float(corner >> 1))
		attributes.encode_float(o + 8, float(corner & 1))
		attributes.encode_float(o + 12, _now)
		attributes.encode_float(o + 16, 0.0)
	_surface.surface_update_vertex_region(0, _next * 6 * 12, verts)
	_surface.surface_update_attribute_region(0, _next * 6 * 20, attributes)
	_next = (_next + 1) % CAPACITY
