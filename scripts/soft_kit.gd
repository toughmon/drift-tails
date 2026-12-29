@tool
class_name SoftKit
extends MeshKit
## 매끈하게 도는 모양(공, 돌려 깎은 통, 고리)을 쌓는 도구. 재질까지 다루는 ForgeKit 이 이어받는다.

static var _unit_balls: Dictionary[int, PackedVector3Array] = {}
static var _lock := Mutex.new() ## 카트 부품은 여러 스레드가 함께 만든다


## 반지름 1인 공의 삼각형 목록. 위치가 곧 노멀이다.
static func _unit_ball(rings: int, sides: int) -> PackedVector3Array:
	var key := rings * 100 + sides
	_lock.lock()
	var known: PackedVector3Array = _unit_balls.get(key, PackedVector3Array())
	_lock.unlock()
	if not known.is_empty():
		return known
	var grid: Array[PackedVector3Array] = []
	for r in rings + 1:
		var phi := PI * r / rings
		var row := PackedVector3Array()
		for s in sides + 1:
			var th := TAU * (s + 0.5) / sides
			row.append(Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th)))
		grid.append(row)
	var out := PackedVector3Array()
	for r in rings:
		for s in sides:
			var a := grid[r][s]
			var b := grid[r][s + 1]
			var c := grid[r + 1][s]
			var d := grid[r + 1][s + 1]
			if r > 0:
				out.append_array([a, b, d] if (d - a).cross(b - a).dot(a) > 0.0 else [a, d, b])
			if r < rings - 1:
				out.append_array([a, d, c] if (c - a).cross(d - a).dot(d) > 0.0 else [a, c, d])
	_lock.lock()
	_unit_balls[key] = out
	_lock.unlock()
	return out


func _append(points: PackedVector3Array, facing: PackedVector3Array, color: Color) -> void:
	if kind != Surfaces.Kind.PAINT:
		color.a = 1.0 - kind / 32.0
	verts.append_array(points)
	normals.append_array(facing)
	var tint := PackedColorArray()
	tint.resize(points.size())
	tint.fill(color)
	colors.append_array(tint)


## 매끈한 타원 공. sides 는 4의 배수.
func ball(center: Vector3, radius: Vector3, color: Color, turn := Basis(), rings := 10, sides := 16) -> void:
	var unit := _unit_ball(rings, sides)
	_append(Transform3D(turn * Basis.from_scale(radius), center) * unit, Transform3D(turn * Basis.from_scale(Vector3.ONE / radius), Vector3.ZERO) * unit, color)


## 축(xf 의 x) 둘레로 돌려 만든 모양. profile 은 (축 위치, 반지름). 바퀴와 접시처럼 둥근 부품용.
func lathe(xf: Transform3D, profile: PackedVector2Array, color: Color, sides := 20) -> void:
	var rows: Array[PackedVector3Array] = []
	var facing: Array[PackedVector3Array] = []
	for i in profile.size():
		var along := profile[mini(i + 1, profile.size() - 1)] - profile[maxi(i - 1, 0)]
		var n := Vector2(-along.y, along.x).normalized() # 진행 방향의 왼쪽이 바깥
		var row := PackedVector3Array()
		var out := PackedVector3Array()
		for s in sides + 1:
			var th := TAU * s / sides
			var spoke := Vector3(0, cos(th), sin(th))
			row.append(xf * (Vector3(profile[i].x, 0, 0) + spoke * profile[i].y))
			out.append((xf.basis * (Vector3(n.x, 0, 0) + spoke * n.y)).normalized())
		rows.append(row)
		facing.append(out)
	_skin(rows, facing, color)


## 매끈한 고리
func ring(xf: Transform3D, radius: float, thickness: float, color: Color, segments := 24, sides := 8) -> void:
	var rows: Array[PackedVector3Array] = []
	var facing: Array[PackedVector3Array] = []
	for i in segments + 1:
		var c := Vector3(cos(TAU * i / segments), 0, sin(TAU * i / segments))
		var row := PackedVector3Array()
		var out := PackedVector3Array()
		for j in sides + 1:
			var b := TAU * j / sides
			var n := c * cos(b) + Vector3.UP * sin(b)
			row.append(xf * (c * radius + n * thickness))
			out.append((xf.basis * n).normalized())
		rows.append(row)
		facing.append(out)
	_skin(rows, facing, color)


func _skin(rows: Array[PackedVector3Array], facing: Array[PackedVector3Array], color: Color) -> void:
	var points := PackedVector3Array()
	var out := PackedVector3Array()
	for i in rows.size() - 1:
		for j in rows[i].size() - 1:
			var p: Array[Vector3] = [rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]]
			var n: Array[Vector3] = [facing[i][j], facing[i][j + 1], facing[i + 1][j + 1], facing[i + 1][j]]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var face := (p[t[2]] - p[t[0]]).cross(p[t[1]] - p[t[0]])
				if face.length_squared() < 1e-14:
					continue
				var order: Array = t if face.dot(n[0] + n[1] + n[2] + n[3]) > 0.0 else [t[0], t[2], t[1]]
				for v: int in order:
					points.append(p[v])
					out.append(n[v])
	_append(points, out, color)
