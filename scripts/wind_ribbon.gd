class_name WindRibbon
extends MeshInstance3D
## 꼬리 리본. 드리프트 중에는 민트→노랑→분홍으로 차오르고, 부스트가 터지면 레이서의 빛깔로 하얗게 타오른다.
## 이 게임의 "드리프트 신호"는 스파크가 아니라 이 리본이다.

const MINT := Color("5cf2c0")
const YELLOW := Color("ffe04a")
const PINK := Color("ff72c8")

@export var life := 0.3

## 0 이면 새 마디를 만들지 않는다
var width := 0.0
var heat := 0.0 ## 1 = 부스트로 타오르는 중
var tint := MINT

var _source: Node3D
var _points: Array[Dictionary] = []
var _time := 0.0
var _mesh := ImmediateMesh.new()


func _ready() -> void:
	_source = get_parent()
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)


static func charge_color(charge: float) -> Color:
	if charge < 0.5:
		return MINT.lerp(YELLOW, charge * 2.0)
	return YELLOW.lerp(PINK, charge * 2.0 - 1.0)


func _process(delta: float) -> void:
	_time += delta
	for p in _points:
		p.age += delta
	while not _points.is_empty() and _points[0].age > life:
		_points.pop_front()
	if width > 0.01:
		var xf := _source.get_global_transform_interpolated()
		var wave := sin(_time * 13.0) * 0.2
		_points.append({
			pos = xf * Vector3(wave, 0.75 + wave * 0.6, 1.5),
			side = xf.basis.x * width * 0.5 + xf.basis.y * wave,
			color = tint, heat = heat, age = 0.0,
		})
	_rebuild()


func _rebuild() -> void:
	_mesh.clear_surfaces()
	if _points.size() < 2:
		visible = false
		return
	visible = true
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in _points:
		var t: float = p.age / life
		var side: Vector3 = p.side * lerpf(1.0, 0.45, t)
		var lift := Vector3.UP * t * 0.25
		var c: Color = p.color
		c.a = (1.0 - t) * 0.85
		for s: float in [-1.0, 1.0]:
			_mesh.surface_set_color(c)
			_mesh.surface_set_uv(Vector2(t, s * 0.5 + 0.5))
			_mesh.surface_set_uv2(Vector2(p.heat, 0.0))
			_mesh.surface_add_vertex(p.pos + side * s + lift)
	_mesh.surface_end()
