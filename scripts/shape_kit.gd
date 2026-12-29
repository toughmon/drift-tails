class_name ShapeKit
extends RefCounted
## 이펙트에 쓰는 작은 모양: 도톰한 별, 하트, 몸을 감싸는 바람 줄기. 한 번 만들어 다 같이 쓴다.

static var _cache: Dictionary[StringName, ArrayMesh] = {}


static func star() -> ArrayMesh:
	if not _cache.has(&"star"):
		var rim := PackedVector2Array()
		for i in 10:
			var a := TAU * i / 10.0
			rim.append(Vector2(sin(a), cos(a)) * (0.26 if i % 2 == 0 else 0.12))
		_cache[&"star"] = _puffy(rim, 0.09)
	return _cache[&"star"]


static func heart() -> ArrayMesh:
	if not _cache.has(&"heart"):
		var rim := PackedVector2Array()
		for i in 14:
			var t := TAU * i / 14.0
			rim.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * 0.0145)
		_cache[&"heart"] = _puffy(rim, 0.1)
	return _cache[&"heart"]


## 테두리 안쪽을 앞뒤로 볼록하게 채운다. 면마다 밝기를 조금씩 달리해 작아도 입체로 보인다.
static func _puffy(rim: PackedVector2Array, depth: float) -> ArrayMesh:
	var k := MeshKit.new()
	for i in rim.size():
		var a := Vector3(rim[i].x, rim[i].y, 0)
		var j := (i + 1) % rim.size()
		var b := Vector3(rim[j].x, rim[j].y, 0)
		for s: float in [-1.0, 1.0]:
			k.tri_out(a, b, Vector3(0, 0, depth * s), Vector3(0, 0, -depth * s), Color.WHITE if (i + int(s > 0.0)) % 2 else Color(0.86, 0.86, 0.86))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.grow = true
	return k.commit(mat)


## 카트를 휘감는 바람 줄기 세 가닥. UV.x = 줄기 길이 방향(0 꼬리 ~ 1 머리), UV.y = 폭 방향.
static func swirl() -> ArrayMesh:
	if _cache.has(&"swirl"):
		return _cache[&"swirl"]
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var steps := 22
	for arm in 3:
		var from := TAU * arm / 3.0
		var lift := arm * 0.32
		for i in steps:
			for corner: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
				var t := (i + corner.x) / steps
				var a := from + t * 2.5
				var wide := 0.34 * sin(PI * pow(t, 0.8)) # 가운데가 통통하고 양 끝이 뾰족하다
				var r := 1.0 + 0.1 * sin(t * PI) + (corner.y - 0.5) * wide * 0.45
				verts.append(Vector3(cos(a) * r, lift + t * 0.34 + (corner.y - 0.5) * wide, sin(a) * r))
				uvs.append(Vector2(t, corner.y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_cache[&"swirl"] = mesh
	return mesh
