@tool
class_name MeshKit
extends RefCounted
## 로우폴리 플랫 셰이딩 메시를 코드로 쌓는 작은 도구.
## 삼각형마다 노멀을 따로 두고 색은 버텍스 컬러로 넣어서, 모델 하나가 드로우콜 하나가 된다.
## kind 를 바꿔 가며 찍으면 바위·나무·금속 같은 재질이 색의 투명도에 함께 담긴다 (Surfaces 참고).

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
## 셰이더가 필요한 메시에서만 채운다 (버텍스 수와 같을 때만 저장된다)
var uvs := PackedVector2Array()
## 지금부터 찍는 면의 재질
var kind := Surfaces.Kind.PAINT
## 나뭇결이 흐르는 방향. ZERO 면 box 는 가장 긴 쪽, 나머지는 위쪽
var grain := Vector3.ZERO

static var _glow: StandardMaterial3D


## 각진 배경 물체가 함께 쓰는 머티리얼
static func shared_material() -> Material:
	return Surfaces.solid()


## 스스로 빛나는 부분(네온관·전등·창문)에 쓰는 머티리얼
## grow 는 크기 0 으로 켜 둔다. 켜져 있어야 깊이 단계까지 자기 셰이더로 그려서, AMD 에서 검게 깨지지 않는다.
## 불투명한 StandardMaterial3D 를 새로 만들 때는 모두 이렇게 한다.
static func glow_material() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
		_glow.albedo_color = Color(1.7, 1.7, 1.7)
		_glow.grow = true
	return _glow


static func multimesh(mesh: Mesh, spots: Array[Transform3D], tints := PackedColorArray()) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tints.is_empty()
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		if mm.use_colors:
			mm.set_instance_color(i, tints[i])
	return mm


func commit(material: Material = null) -> ArrayMesh:
	if not uvs.is_empty() and uvs.size() < verts.size():
		uvs.resize(verts.size())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	if uvs.size() == verts.size():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material if material else shared_material())
	return mesh


## 앞에서 볼 때 시계 방향 (Godot 앞면 규칙)
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	if kind != Surfaces.Kind.PAINT:
		color.a = 1.0 - kind / 32.0
		if kind in Surfaces.GRAINED:
			_add_grain(a, b, c, n)
	verts.append(a)
	verts.append(b)
	verts.append(c)
	for i in 3:
		normals.append(n)
		colors.append(color)


## 결을 따라가는 좌표: x = 결을 가로지르는 거리, y = 결의 반대 방향으로 간 거리 (m)
func _add_grain(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var along := (grain if grain else Vector3.UP)
	along = along - n * along.dot(n)
	along = along.normalized() if along.length_squared() > 0.01 else n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.UP).normalized()
	var across := along.cross(n)
	uvs.resize(verts.size())
	uvs.append(Vector2(a.dot(across), -a.dot(along)))
	uvs.append(Vector2(b.dot(across), -b.dot(along)))
	uvs.append(Vector2(c.dot(across), -c.dot(along)))


## from 번째 꼭짓점부터 자리에 따라 다시 칠한다. 면마다 뚝뚝 끊기지 않고 색이 이어진다.
## tone(자리, 재질) -> Color
func recolor(from: int, tone: Callable) -> void:
	for i in range(from, verts.size()):
		var old := colors[i]
		colors[i] = Color(tone.call(verts[i], roundi((1.0 - old.a) * 32.0)) as Color, old.a)


## 꼭짓점마다 노멀·색·UV 를 따로 주는 삼각형. 잎처럼 얇고 부드럽게 물드는 조각용.
func soft_tri(points: Array[Vector3], facing: Array[Vector3], tints: Array[Color], tags: Array[Vector2]) -> void:
	uvs.resize(verts.size())
	for i in 3:
		verts.append(points[i])
		normals.append(facing[i])
		colors.append(Color(tints[i], 1.0 - kind / 32.0))
		uvs.append(tags[i])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tri(a, b, c, color)
	tri(a, c, d, color)


## UV 를 함께 넣는 사각형. uv 는 a, b, c, d 순서.
func quad_uv(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	quad(a, b, c, d, color)
	uvs.append_array([ua, ub, uc, ua, uc, ud])


## 면이 center 반대쪽을 보도록 자동으로 뒤집어 준다. 볼록한 모양 전용.
func tri_out(a: Vector3, b: Vector3, c: Vector3, center: Vector3, color: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-12:
		return
	if n.dot((a + b + c) / 3.0 - center) < 0.0:
		tri(a, c, b, color)
	else:
		tri(a, b, c, color)


func quad_out(a: Vector3, b: Vector3, c: Vector3, d: Vector3, center: Vector3, color: Color) -> void:
	tri_out(a, b, c, center, color)
	tri_out(a, c, d, center, color)


func box(xf: Transform3D, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	var p := PackedVector3Array()
	for x: float in [-h.x, h.x]:
		for y: float in [-h.y, h.y]:
			for z: float in [-h.z, h.z]:
				p.append(xf * Vector3(x, y, z))
	var c := xf.origin
	var given := grain
	if grain == Vector3.ZERO and kind != Surfaces.Kind.PAINT:
		grain = xf.basis[size.max_axis_index()]
	quad_out(p[0], p[1], p[3], p[2], c, color)
	quad_out(p[4], p[5], p[7], p[6], c, color)
	quad_out(p[0], p[1], p[5], p[4], c, color)
	quad_out(p[2], p[3], p[7], p[6], c, color)
	quad_out(p[0], p[2], p[6], p[4], c, color)
	quad_out(p[1], p[3], p[7], p[5], c, color)
	grain = given


func box_at(center: Vector3, size: Vector3, color: Color) -> void:
	box(Transform3D(Basis(), center), size, color)


## 단면을 이어 붙인 덩어리. 단면은 {c: 중심, w: 반폭, h: 반높이, bevel: 모서리 깎기 0~1}.
## 모든 단면은 axis_x/axis_y 평면 위에 놓인다. 카트 차체처럼 각진 유선형에 쓴다.
func loft(sections: Array, color: Color, axis_x := Vector3.RIGHT, axis_y := Vector3.UP) -> void:
	var rings: Array[PackedVector3Array] = []
	for s: Dictionary in sections:
		var c: Vector3 = s.c
		var w: float = s.w
		var h: float = s.h
		var bevel: float = s.get("bevel", 0.35)
		var ring := PackedVector3Array()
		for k: Array in [[-1, -1, 0], [-1, -1, 1], [-1, 1, 1], [-1, 1, 0], [1, 1, 0], [1, 1, 1], [1, -1, 1], [1, -1, 0]]:
			# 팔각형 단면: 모서리마다 점 두 개
			var x: float = k[0] * w * (1.0 if k[2] == 1 else 1.0 - bevel)
			var y: float = k[1] * h * (1.0 - bevel if k[2] == 1 else 1.0)
			ring.append(c + axis_x * x + axis_y * y)
		rings.append(ring)
	for i in rings.size() - 1:
		var mid: Vector3 = (sections[i].c + sections[i + 1].c) * 0.5
		for j in 8:
			var j2 := (j + 1) % 8
			quad_out(rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j], mid, color)
	_cap(rings[0], sections[0].c, sections[1].c, color)
	_cap(rings[-1], sections[-1].c, sections[-2].c, color)


func _cap(ring: PackedVector3Array, center: Vector3, inner: Vector3, color: Color) -> void:
	for j in ring.size():
		tri_out(ring[j], ring[(j + 1) % ring.size()], center, inner, color)


## 원뿔대. top_r = 0 이면 원뿔.
func cone(base: Vector3, tip: Vector3, base_r: float, top_r: float, sides: int, color: Color, spin := 0.0) -> void:
	var dir := (tip - base).normalized()
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := side.cross(dir)
	var mid := (base + tip) * 0.5
	for i in sides:
		var a0 := TAU * i / sides + spin
		var a1 := TAU * (i + 1) / sides + spin
		var d0 := side * cos(a0) + fwd * sin(a0)
		var d1 := side * cos(a1) + fwd * sin(a1)
		var b0 := base + d0 * base_r
		var b1 := base + d1 * base_r
		tri_out(b0, b1, base, mid, color)
		if top_r <= 0.0:
			tri_out(b0, b1, tip, mid, color)
		else:
			var t0 := tip + d0 * top_r
			var t1 := tip + d1 * top_r
			quad_out(b0, b1, t1, t0, mid, color)
			tri_out(t0, t1, tip, mid, color)


## 재질과 결을 골라 이어서 찍는다: k.use_kind(WOOD).box(...)
func use_kind(value: Surfaces.Kind, along := Vector3.ZERO) -> MeshKit:
	kind = value
	grain = along
	return self


## 각진 구. jitter 로 바위처럼 울퉁불퉁하게, flat_bottom 으로 아랫면을 자른다.
func blob(center: Vector3, radius: Vector3, color: Color, rings := 5, sides := 8, jitter := 0.0,
		seed_value := 1, flat_bottom := -1.0, basis := Basis(), mottle := 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tones := RandomNumberGenerator.new()
	tones.seed = seed_value + 77
	var grid: Array[PackedVector3Array] = []
	for r in rings + 1:
		var phi := PI * r / rings
		var row := PackedVector3Array()
		for s in sides:
			var th := TAU * (s + 0.5 * (r % 2)) / sides
			var p := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			if r > 0 and r < rings:
				p *= 1.0 + rng.randf_range(-jitter, jitter)
			p.y = maxf(p.y, flat_bottom)
			row.append(center + basis * (p * radius))
		grid.append(row)
	for r in rings:
		for s in sides:
			var s2 := (s + 1) % sides
			var a := grid[r][s]
			var b := grid[r][s2]
			var c := grid[r + 1][s]
			var d := grid[r + 1][s2]
			var c1 := _mottled(color, mottle, tones)
			var c2 := _mottled(color, mottle, tones)
			if r % 2 == 0:
				tri_out(a, b, c, center, c1)
				tri_out(b, d, c, center, c2)
			else:
				tri_out(a, d, c, center, c1)
				tri_out(a, b, d, center, c2)


static func _mottled(color: Color, amount: float, rng: RandomNumberGenerator) -> Color:
	if amount <= 0.0:
		return color
	var v := rng.randf_range(-amount, amount)
	return color.lightened(v) if v > 0.0 else color.darkened(-v)


## 얇은 고리 (핸들, 링 이펙트)
func torus(xf: Transform3D, radius: float, thickness: float, color: Color, segments := 12, sides := 5) -> void:
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var c0 := Vector3(cos(a0), 0, sin(a0))
		var c1 := Vector3(cos(a1), 0, sin(a1))
		var mid := xf * ((c0 + c1) * 0.5 * radius)
		for j in sides:
			var b0 := TAU * j / sides
			var b1 := TAU * (j + 1) / sides
			var p00 := xf * (c0 * (radius + cos(b0) * thickness) + Vector3.UP * sin(b0) * thickness)
			var p01 := xf * (c0 * (radius + cos(b1) * thickness) + Vector3.UP * sin(b1) * thickness)
			var p10 := xf * (c1 * (radius + cos(b0) * thickness) + Vector3.UP * sin(b0) * thickness)
			var p11 := xf * (c1 * (radius + cos(b1) * thickness) + Vector3.UP * sin(b1) * thickness)
			quad_out(p00, p01, p11, p10, mid, color)
