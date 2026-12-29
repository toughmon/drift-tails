@tool
class_name ForgeKit
extends SoftKit
## 갑옷과 머신을 벼리는 도구. 각진 장갑판, 뿔, 칼날과 스스로 빛나는 부품을 만든다.
## use() 로 재질을 고르고 찍어 낸다. 재질은 UV(금속성, 거칠기)와 색의 투명도(빛)에 담겨 kart.gdshader 가 읽는다.

const PAINT := Vector3(0.12, 0.44, 0.0) ## 도색한 장갑판
const STEEL := Vector3(0.75, 0.42, 0.0)
const GOLD := Vector3(0.7, 0.36, 0.0)
const MATTE := Vector3(0.0, 0.72, 0.0)
const CLOTH := Vector3(0.0, 0.95, 0.0)
const GLOW := Vector3(0.0, 1.0, 1.0)

var _finish := PAINT


func use(finish: Vector3) -> ForgeKit:
	_finish = finish
	return self


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	super.tri(a, b, c, Color(color, 1.0 - _finish.z))
	for i in 3:
		uvs.append(Vector2(_finish.x, _finish.y))


func _append(points: PackedVector3Array, facing: PackedVector3Array, color: Color) -> void:
	super._append(points, facing, Color(color, 1.0 - _finish.z))
	var tags := PackedVector2Array()
	tags.resize(points.size())
	tags.fill(Vector2(_finish.x, _finish.y))
	uvs.append_array(tags)


## 정해 준 쪽을 바라보는 삼각형
func _tri_to(a: Vector3, b: Vector3, c: Vector3, dir: Vector3, color: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-14:
		return
	if n.dot(dir) < 0.0:
		tri(a, c, b, color)
	else:
		tri(a, b, c, color)


## 왼쪽 절반(s = -1)은 거울에 비춘 오른쪽
static func side(s: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)


static func at(position: Vector3, degrees := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(degrees * PI / 180.0), position)


# --- 장갑판 ----------------------------------------------------------------

## 앞뒤로 이어 붙인 좌우 대칭 덮개. 단면 하나 = [z, 반폭, 높이, 반폭, 높이, ...] (아래에서 위로)
## bands: 옆면 번호 → 다른 색. 맨 위 면의 번호는 점 개수 - 1
func cowl(sections: Array, color: Color, xf := Transform3D.IDENTITY, bands := {}) -> void:
	var rows: Array[PackedVector3Array] = []
	var half := 0
	for s: Array in sections:
		half = (s.size() - 1) / 2
		var row := PackedVector3Array()
		for i in half:
			row.append(Vector3(s[1 + i * 2], s[2 + i * 2], s[0]))
		for i in range(half - 1, -1, -1):
			row.append(Vector3(-s[1 + i * 2], s[2 + i * 2], s[0]))
		rows.append(row)
	var paint_of := func(j: int) -> Color:
		var band := j if j < half else half * 2 - 2 - j
		return bands.get(band, color) if j < half * 2 - 1 else color
	_wrap(rows, paint_of, xf)


## 위로 쌓은 팔각 기둥. 단면 하나 = [높이, 반폭(x), 반깊이(z), 앞뒤 치우침]
func tower(sections: Array, color: Color, xf := Transform3D.IDENTITY, cut := 0.4) -> void:
	var rows: Array[PackedVector3Array] = []
	for s: Array in sections:
		var row := PackedVector3Array()
		var x: float = s[1]
		var z: float = s[2]
		for p: Vector2 in [Vector2(1 - cut, -1), Vector2(1, cut - 1), Vector2(1, 1 - cut), Vector2(1 - cut, 1), Vector2(cut - 1, 1), Vector2(-1, 1 - cut), Vector2(-1, cut - 1), Vector2(cut - 1, -1)]:
			row.append(Vector3(p.x * x, s[0], p.y * z + (s[3] if s.size() > 3 else 0.0)))
		rows.append(row)
	_wrap(rows, func(_j: int) -> Color: return color, xf)


func _wrap(rows: Array[PackedVector3Array], paint_of: Callable, xf: Transform3D) -> void:
	var middles := PackedVector3Array()
	for i in rows.size():
		rows[i] = xf * rows[i]
		var sum := Vector3.ZERO
		for p in rows[i]:
			sum += p
		middles.append(sum / rows[i].size())
	var count := rows[0].size()
	for i in rows.size() - 1:
		var mid := (middles[i] + middles[i + 1]) * 0.5
		for j in count:
			var j2 := (j + 1) % count
			quad_out(rows[i][j], rows[i][j2], rows[i + 1][j2], rows[i + 1][j], mid, paint_of.call(j))
	_cap(rows[0], middles[0], middles[1], paint_of.call(count - 1))
	_cap(rows[-1], middles[-1], middles[-2], paint_of.call(count - 1))


## 납작한 판을 외곽선대로 오려 낸 조각. 두께 방향 = xf 의 z. 모서리를 깎아 빛이 걸린다. 오목한 모양도 된다.
func slab(xf: Transform3D, outline: Array, depth: float, bevel: float, color: Color, edge := Color.TRANSPARENT) -> void:
	var line := PackedVector2Array(outline)
	if Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	var count := line.size()
	var inner := PackedVector2Array()
	for i in count: # 양쪽 변에서 같은 거리만큼 안으로
		var e0 := (line[i] - line[posmod(i - 1, count)]).normalized()
		var e1 := (line[(i + 1) % count] - line[i]).normalized()
		var n := Vector2(-e0.y, e0.x) + Vector2(-e1.y, e1.x)
		inner.append(line[i] + n / maxf(n.length_squared() * 0.5, 0.35) * bevel)
	var trim := edge if edge.a > 0.0 else color
	var faces := Geometry2D.triangulate_polygon(inner)
	for s: float in [-1.0, 1.0]:
		var z := s * depth * 0.5
		var low := s * maxf(depth * 0.5 - bevel, 0.0)
		for i in range(0, faces.size(), 3):
			_tri_to(xf * _lift(inner[faces[i]], z), xf * _lift(inner[faces[i + 1]], z), xf * _lift(inner[faces[i + 2]], z), xf.basis.z * s, color)
		for i in count:
			var j := (i + 1) % count
			var out := (line[j] - line[i]).normalized()
			var dir := xf.basis * Vector3(out.y, -out.x, s)
			_quad_to(xf * _lift(line[i], low), xf * _lift(line[j], low), xf * _lift(inner[j], z), xf * _lift(inner[i], z), dir, trim)
			if s > 0.0 and low > 0.0:
				_quad_to(xf * _lift(line[i], -low), xf * _lift(line[j], -low), xf * _lift(line[j], low), xf * _lift(line[i], low), xf.basis * Vector3(out.y, -out.x, 0), trim)


static func _lift(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


func _quad_to(a: Vector3, b: Vector3, c: Vector3, d: Vector3, dir: Vector3, color: Color) -> void:
	_tri_to(a, b, c, dir, color)
	_tri_to(a, c, d, dir, color)


## 모서리를 깎은 상자
func plate(xf: Transform3D, size: Vector3, bevel: float, color: Color) -> void:
	var h := size * 0.5
	slab(xf, [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)], size.z, bevel, color)


## 바퀴를 감싸는 각진 덮개. 각도는 위가 0, 뒤쪽이 +
func arch(center: Vector3, radius: float, thick: float, from: float, to: float, half_width: float, color: Color, steps := 5, flare := 0.0, xf := Transform3D.IDENTITY) -> void:
	var rows: Array[PackedVector3Array] = []
	var b := minf(thick, half_width) * 0.45
	for i in steps + 1:
		var t := float(i) / steps
		var a := lerpf(from, to, t)
		var up := Vector3(0, cos(a), sin(a))
		var r := radius + flare * t * t
		var row := PackedVector3Array()
		for p: Vector2 in [Vector2(half_width, 0), Vector2(half_width, thick - b), Vector2(half_width - b, thick), Vector2(b - half_width, thick), Vector2(-half_width, thick - b), Vector2(-half_width, 0)]:
			row.append(center + Vector3.RIGHT * p.x + up * (r + p.y))
		rows.append(row)
	_wrap(rows, func(_j: int) -> Color: return color, xf)


# --- 뿔과 관 ----------------------------------------------------------------

## 면이 살아 있는 휜 관. 뿔·송곳니·꼬리·코에 쓴다. 끝 반지름을 0 으로 하면 뾰족해진다.
func horn(points: Array[Vector3], radii: Array[float], color: Color, sides := 6, smooth := 2, xf := Transform3D.IDENTITY, flat := 1.0, across := Vector3.ZERO) -> void:
	_wrap(_sweep(points, radii, sides, smooth, flat, across), func(_j: int) -> Color: return color, xf)


## 끝부분만 빛나는 뿔. tip = 빛나는 마디 수
func horn_lit(points: Array[Vector3], radii: Array[float], color: Color, glow: Color, tip: int, sides := 6, smooth := 2) -> void:
	var rows := _sweep(points, radii, sides, smooth, 1.0, Vector3.ZERO)
	var cut := rows.size() - 1 - tip
	_wrap(rows.slice(0, cut + 1), func(_j: int) -> Color: return color, Transform3D.IDENTITY)
	var finish := _finish
	use(GLOW)._wrap(rows.slice(cut), func(_j: int) -> Color: return glow, Transform3D.IDENTITY)
	use(finish)


static func _sweep(points: Array[Vector3], radii: Array[float], sides: int, smooth: int, flat: float, across: Vector3) -> Array[PackedVector3Array]:
	var path: Array[Vector3] = []
	var wide: Array[float] = []
	for i in points.size() - 1:
		for s in smooth:
			var t := float(s) / smooth
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], t))
			wide.append(lerpf(radii[i], radii[i + 1], t))
	path.append(points[-1])
	wide.append(maxf(radii[-1], 0.0005))
	var rows: Array[PackedVector3Array] = []
	var a := across
	for i in path.size():
		var dir := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if a.is_zero_approx():
			a = Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT
		a = (a - dir * a.dot(dir)).normalized()
		var b := dir.cross(a)
		var row := PackedVector3Array()
		for s in sides:
			var th := TAU * (s + 0.5) / sides
			row.append(path[i] + (a * cos(th) + b * sin(th) * flat) * wide[i])
		rows.append(row)
	return rows


## 곧은 막대나 가시
func rod(from: Vector3, to: Vector3, r0: float, r1: float, color: Color, sides := 6, xf := Transform3D.IDENTITY) -> void:
	horn([from, to], [r0, r1], color, sides, 1, xf)


# --- 마무리 -----------------------------------------------------------------

## 각진 모서리를 폭 width 만큼 둥글게 다듬어, 모서리를 따라 빛이 맺히게 한다. 마지막에 한 번 부른다.
## 윤곽은 그대로 두고 면 가장자리에 띠를 둘러 노멀만 이웃 면과 이어 준다. 매끈한 부품과 빛나는 부품은 건드리지 않는다.
func soften(width: float) -> ForgeKit:
	if not Quality.rich: # 모서리를 둥글리면 면이 몇 배로 는다
		return self
	var count := verts.size() / 3
	var ids := PackedInt32Array()
	ids.resize(verts.size())
	var seen: Dictionary[Vector3i, int] = {}
	for i in verts.size():
		var key := Vector3i((verts[i] * 4000.0).round())
		var id: int = seen.get(key, -1)
		if id < 0:
			id = seen.size()
			seen[key] = id
		ids[i] = id
	# 모서리마다 맞닿은 두 면을 찾는다
	var first: Dictionary[int, int] = {}
	var second: Dictionary[int, int] = {}
	for i in verts.size():
		if normals[i - i % 3] != normals[i - i % 3 + 1]:
			continue
		var edge := _edge(ids[i], ids[i - 2 if i % 3 == 2 else i + 1])
		if not first.has(edge):
			first[edge] = i / 3
		elif not second.has(edge):
			second[edge] = i / 3
	var out_verts := PackedVector3Array()
	var out_normals := PackedVector3Array()
	var out_colors := PackedColorArray()
	var out_uvs := PackedVector2Array()
	for t in count:
		var at := t * 3
		var p: Array[Vector3] = [verts[at], verts[at + 1], verts[at + 2]]
		var n := normals[at]
		var bent: Array[Vector3] = [n, n, n] # 모서리(i → i+1)의 노멀
		var sharp := 0
		if n == normals[at + 1] and n == normals[at + 2] and colors[at].a > 0.5:
			for e in 3:
				var edge := _edge(ids[at + e], ids[at + (e + 1) % 3])
				var other: int = second.get(edge, -1)
				if other == t:
					other = first[edge]
				if other < 0:
					continue
				var turn := n.dot(normals[other * 3])
				if turn < 0.985 and turn > -0.9:
					bent[e] = (n + normals[other * 3]).normalized()
					sharp |= 1 << e
		if sharp == 0:
			for i in 3:
				out_verts.append(p[i])
				out_normals.append(normals[at + i])
			_paint(out_colors, out_uvs, at, 3)
			continue
		var ab := p[1] - p[0]
		var bc := p[2] - p[1]
		var ca := p[0] - p[2]
		var dirs: Array[Vector3] = [ab.normalized(), bc.normalized(), ca.normalized()]
		var area := ab.cross(ca).length()
		var w := minf(width, 0.32 * area / (ab.length() + bc.length() + ca.length()))
		var inner: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		for i in 3:
			var back := dirs[(i + 2) % 3]
			var sine := maxf(dirs[i].cross(back).length(), 0.05)
			var next_w := w if sharp & (1 << i) else 0.0
			var last_w := w if sharp & (1 << ((i + 2) % 3)) else 0.0
			inner[i] = p[i] + (dirs[i] * last_w - back * next_w) / sine
		out_verts.append_array([inner[0], inner[1], inner[2]])
		out_normals.append_array([n, n, n])
		var made := 3
		for e in 3:
			if sharp & (1 << e) == 0:
				continue
			var j := (e + 1) % 3
			out_verts.append_array([p[e], p[j], inner[j], p[e], inner[j], inner[e]])
			out_normals.append_array([bent[e], bent[e], n, bent[e], n, n])
			made += 6
		_paint(out_colors, out_uvs, at, made)
	verts = out_verts
	normals = out_normals
	colors = out_colors
	uvs = out_uvs
	return self


static func _edge(a: int, b: int) -> int:
	return mini(a, b) * 0x100000 + maxi(a, b)


func _paint(out_colors: PackedColorArray, out_uvs: PackedVector2Array, at: int, count: int) -> void:
	for i in count:
		out_colors.append(colors[at])
		out_uvs.append(uvs[at])
