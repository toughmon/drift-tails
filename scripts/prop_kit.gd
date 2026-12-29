@tool
class_name PropKit
extends RefCounted
## 여러 트랙이 함께 쓰는 배경 소품 메시: 나무·덤불·바위·풀·집.
## 나무와 풀은 잎 한 장 한 장을 조각으로 붙이고 Surfaces.foliage() 로 그린다.

const SOIL := Surfaces.Kind.SOIL
const BARK := Surfaces.Kind.BARK
const LEAF := Surfaces.Kind.LEAF


## 침엽수. 아래로 처진 가지를 층층이 두른다. greens 는 아래에서 위 순서. snow 를 주면 가지 위에 눈이 쌓인다.
static func pine(greens: Array[Color], trunk: Color, snow := Color.TRANSPARENT, fine := true) -> ArrayMesh:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	k.use_kind(BARK).cone(Vector3(0, -0.4, 0), Vector3(0, 5.6, 0), 0.36, 0.08, 7, trunk)
	k.use_kind(LEAF)
	var layers := 11 if fine else (7 if Quality.rich else 6)
	for i in layers:
		var t := float(i) / (layers - 1)
		var y := lerpf(1.35, 7.35, t)
		var reach := lerpf(2.35, 0.3, pow(t, 0.9))
		var tone := greens[mini(int(t * greens.size()), greens.size() - 1)]
		# 가지 사이로 하늘이 비치지 않게 속을 채운다
		_tent(k, y - 0.15, y + 1.15, reach * 0.62, tone.darkened(0.42), i * 0.4)
		var count := maxi(int(lerpf(16.0, 6.0, t) * (1.0 if fine else (0.62 if Quality.rich else 0.45))), 5)
		for b in count:
			var a := TAU * (b + rng.randf_range(-0.22, 0.22)) / count + i * 0.7
			var length := reach * rng.randf_range(0.86, 1.1)
			var shade := tone.lerp(greens[-1], rng.randf() * 0.35)
			_frond(k, Vector3(0, y + 0.42, 0), a, length, length * 0.44, shade, 0.0, fine)
			if snow.a > 0.0:
				_frond(k, Vector3(0, y + 0.5, 0), a, length * 0.9, length * 0.44, snow, 0.035, fine)
	# 우듬지
	_tent(k, 7.45, 8.35, 0.2, greens[-1] if snow.a == 0.0 else snow, 0.0)
	return k.commit(Surfaces.foliage())


## 가지 한 줄기. 가운데 줄기에서 양옆으로 잔가지가 톱니처럼 뻗는다.
static func _frond(k: MeshKit, root: Vector3, angle: float, length: float, droop: float, color: Color, lift: float, fine: bool) -> void:
	var out := Vector3(cos(angle), 0, sin(angle))
	var side := Vector3(-out.z, 0, out.x)
	var facing := (out * 0.75 + Vector3.UP * 0.85).normalized()
	var steps := 4 if fine else 2
	var spine: Array[Vector3] = []
	for s in steps + 1:
		var t := float(s) / steps
		spine.append(root + out * length * t + Vector3.UP * (lift - droop * (0.35 * t + 0.65 * t * t)))
	var dark := color.darkened(0.3)
	for s in steps:
		var t := float(s) / steps
		var wide := length * lerpf(0.3, 0.17, t) * (1.0 if lift == 0.0 else 0.72) * (1.0 if fine else 1.35)
		var sway := 0.03 * (t + 0.4)
		for e: float in [-1.0, 1.0]:
			var tip := spine[s] + side * e * wide + out * length * 0.2 + Vector3.DOWN * wide * 0.32
			var n := (facing + side * e * 0.55).normalized()
			k.soft_tri([spine[s], spine[s + 1], tip], [facing, facing, n], [color.lerp(dark, 1.0 - t), color, color.lightened(0.06)],
				[Vector2(sway, 0.25 + t * 0.4), Vector2(sway + 0.02, 0.55 + t * 0.4), Vector2(sway + 0.02, 0.95)])


static func _tent(k: MeshKit, y0: float, y1: float, radius: float, color: Color, spin: float) -> void:
	var sides := 8
	for s in sides:
		var d0 := Vector3(cos(TAU * s / sides + spin), 0, sin(TAU * s / sides + spin))
		var d1 := Vector3(cos(TAU * (s + 1) / sides + spin), 0, sin(TAU * (s + 1) / sides + spin))
		var n0 := (d0 + Vector3.UP * 0.6).normalized()
		var n1 := (d1 + Vector3.UP * 0.6).normalized()
		k.soft_tri([Vector3(0, y1, 0), d0 * radius + Vector3.UP * y0, d1 * radius + Vector3.UP * y0], [(n0 + n1).normalized(), n0, n1],
			[color, color, color], [Vector2(0, 0.7), Vector2(0, 0.3), Vector2(0, 0.3)])


## 잎이 풍성한 단풍나무
static func maple(leaves: Color, trunk: Color, seed_value: int, fine := true) -> ArrayMesh:
	var k := MeshKit.new()
	k.use_kind(BARK)
	k.cone(Vector3(0, -0.7, 0), Vector3(0.05, 0.5, 0), 0.72, 0.42, 8, trunk)
	k.cone(Vector3(0.05, 0.5, 0), Vector3(0.12, 3.9, 0), 0.42, 0.26, 8, trunk)
	for limb: Array in [[2.3, 1.5, 4.3, 0.6, 0.2], [2.7, -1.45, 4.5, -0.6, 0.2], [3.1, -0.25, 4.5, 1.35, 0.17], [3.4, 0.3, 5.6, -0.7, 0.18]]:
		k.cone(Vector3(0.08, limb[0], 0), Vector3(limb[1], limb[2], limb[3]), limb[4], 0.07, 6, trunk.lightened(0.04))
	k.use_kind(LEAF)
	var tops: Array = [[0.0, 5.4, 0.0, 2.3, 1.75], [1.8, 4.5, 0.7, 1.6, 1.25], [-1.7, 4.7, -0.7, 1.7, 1.3], [0.2, 6.9, -0.1, 1.6, 1.25], [-0.35, 4.55, 1.65, 1.4, 1.05], [0.6, 5.2, -1.6, 1.4, 1.1]]
	for i in tops.size():
		var t: Array = tops[i]
		_clump(k, Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[3]), leaves, int((150 if fine else (46 if Quality.rich else 17)) * t[3]), 0.42 if fine else (0.74 if Quality.rich else 1.15), seed_value + i)
	return k.commit(Surfaces.foliage())


## 잎 뭉치. 어두운 속심 위에 잎을 겹겹이 붙인다. 노멀은 뭉치 모양을 따라가서 통째로 둥글게 밝아진다.
static func _clump(k: MeshKit, center: Vector3, radius: Vector3, color: Color, count: int, size: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var core := MeshKit.new()
	core.kind = LEAF
	core.blob(Vector3.ZERO, Vector3.ONE, Color.WHITE, 5, 9)
	var deep := color.darkened(0.45)
	for i in range(0, core.verts.size(), 3):
		var pts: Array[Vector3] = []
		var facing: Array[Vector3] = []
		for j in 3:
			pts.append(center + core.verts[i + j] * radius * 0.84)
			facing.append(core.verts[i + j].normalized())
		k.soft_tri(pts, facing, [deep, deep, deep], [Vector2(0.02, 0.5), Vector2(0.02, 0.5), Vector2(0.02, 0.5)])
	for i in count:
		# 공 위에 고르게 흩은 자리 (피보나치)
		var y := 1.0 - 2.0 * (i + 0.5) / count
		var a := i * 2.39996 + rng.randf_range(-0.4, 0.4)
		var flat := sqrt(1.0 - y * y)
		var d := Vector3(cos(a) * flat, y, sin(a) * flat)
		var at := center + d * radius * rng.randf_range(0.84, 1.1)
		var n := (d + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.2, 0.6), rng.randf_range(-0.5, 0.5))).normalized()
		var tip_dir := n.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.2), rng.randf_range(-1, 1))).normalized()
		var side := n.cross(tip_dir)
		var s := size * rng.randf_range(0.75, 1.25)
		var facing := (d + Vector3.UP * 0.25).normalized()
		# 위쪽 바깥은 밝고 아래쪽 안은 어둡다
		var tone := color.darkened(clampf(0.3 - (d.y + 0.3) * 0.3, 0.0, 0.34)).lightened(clampf(d.y * 0.16, 0.0, 0.16) + rng.randf() * 0.08)
		var base := at - tip_dir * s * 0.45
		var tip := at + tip_dir * s * 0.55 + n * s * 0.1
		var l := at - side * s * 0.4 - n * s * 0.08
		var r := at + side * s * 0.4 - n * s * 0.08
		k.soft_tri([base, l, tip], [facing, facing, facing], [tone.darkened(0.12), tone, tone], [Vector2(0.03, 0.35), Vector2(0.05, 0.75), Vector2(0.06, 1.0)])
		k.soft_tri([base, tip, r], [facing, facing, facing], [tone.darkened(0.12), tone, tone], [Vector2(0.03, 0.35), Vector2(0.06, 1.0), Vector2(0.05, 0.75)])


static func bush(a: Color, b: Color) -> ArrayMesh:
	var k := MeshKit.new().use_kind(LEAF)
	var thin := 1.0 if Quality.rich else 0.25
	var size := 1.0 if Quality.rich else 1.9
	_clump(k, Vector3(0, 0.45, 0), Vector3(1.05, 0.8, 1.0), a, int(120 * thin), 0.33 * size, 2)
	_clump(k, Vector3(0.95, 0.3, 0.3), Vector3(0.75, 0.55, 0.75), b, int(72 * thin), 0.3 * size, 3)
	_clump(k, Vector3(-0.7, 0.28, 0.45), Vector3(0.62, 0.5, 0.62), a.lerp(b, 0.5), int(56 * thin), 0.28 * size, 4)
	return k.commit(Surfaces.foliage())


## 깨진 면이 살아 있는 바위. cap 을 주면 위를 보는 면에 눈·이끼가 앉는다.
static func rock(a: Color, b: Color, cap := Color.TRANSPARENT, cap_kind := Surfaces.Kind.ROCK) -> ArrayMesh:
	var k := MeshKit.new()
	var rings := 9 if Quality.rich else 6
	var sides := 14 if Quality.rich else 9
	boulder(k, Vector3(0, 0.5, 0), Vector3(1.75, 1.45, 1.45), a, 5, cap, cap_kind, rings, sides)
	boulder(k, Vector3(1.6, 0.2, 0.5), Vector3(0.95, 0.8, 0.85), b, 6, cap, cap_kind, rings, sides)
	boulder(k, Vector3(-1.1, 0.05, 1.05), Vector3(0.6, 0.45, 0.55), a.lerp(b, 0.5), 9, cap, cap_kind, rings, sides)
	return k.commit()


## 공을 여러 평면으로 깎아 낸 돌덩이
static func boulder(k: MeshKit, center: Vector3, radius: Vector3, color: Color, seed_value: int, cap := Color.TRANSPARENT, cap_kind := Surfaces.Kind.ROCK, rings := 9, sides := 14, cuts := 15) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var planes: Array[Plane] = []
	for i in cuts:
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1.0), rng.randf_range(-1, 1)).normalized()
		planes.append(Plane(n, rng.randf_range(0.6, 0.86)))
	var grid: Array[PackedVector3Array] = []
	for r in rings + 1:
		var phi := PI * r / rings
		var row := PackedVector3Array()
		for s in sides:
			var th := TAU * (s + 0.5 * (r % 2)) / sides
			var p := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var reach := 1.0
			for plane in planes:
				var toward := p.dot(plane.normal)
				if toward > 0.05:
					reach = minf(reach, plane.d / toward)
			if r > 0 and r < rings:
				reach *= 1.0 + rng.randf_range(-0.018, 0.018)
			row.append(center + p * reach * radius)
		grid.append(row)
	for r in rings:
		for s in sides:
			var s2 := (s + 1) % sides
			var q := [grid[r][s], grid[r][s2], grid[r + 1][s], grid[r + 1][s2]]
			for t: Array in ([[0, 1, 2], [1, 3, 2]] if r % 2 == 0 else [[0, 3, 2], [0, 1, 3]]):
				var up := (((q[t[2]] - q[t[0]]) as Vector3).cross(q[t[1]] - q[t[0]])).normalized()
				if up.dot(((q[t[0]] + q[t[1]] + q[t[2]]) as Vector3) / 3.0 - center) < 0.0:
					up = -up
				var topped := cap.a > 0.0 and up.y > 0.55
				k.kind = cap_kind if topped else Surfaces.Kind.ROCK
				k.tri_out(q[t[0]], q[t[1]], q[t[2]], center, cap if topped else color.lerp(color.darkened(0.25), clampf(-up.y, 0.0, 1.0)))


## 풀 한 포기. 밑동은 어둡고 끝은 밝은 휜 잎.
static func grass_tuft(a: Color, b: Color, blades := 11, height := 0.62) -> ArrayMesh:
	var k := MeshKit.new().use_kind(LEAF)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in blades:
		var angle := TAU * (i + rng.randf_range(-0.35, 0.35)) / blades
		var out := Vector3(cos(angle), 0, sin(angle))
		var root := out * rng.randf_range(0.02, 0.22)
		var h := height * rng.randf_range(0.6, 1.1)
		var lean := rng.randf_range(0.18, 0.5) * height
		var mid := root + out * lean * 0.35 + Vector3.UP * h * 0.62
		var tip := root + out * lean + Vector3.UP * h
		var side := Vector3(-out.z, 0, out.x).rotated(Vector3.UP, rng.randf_range(-0.7, 0.7)) * 0.034
		var tone := a.lerp(b, rng.randf())
		var n := (Vector3.UP + out * 0.25).normalized()
		var facing: Array[Vector3] = [n, n, n]
		var low := tone.darkened(0.35)
		k.soft_tri([root - side, mid - side * 0.75, root + side], facing, [low, tone, low], [Vector2(0, 0.1), Vector2(0.05, 0.7), Vector2(0, 0.1)])
		k.soft_tri([root + side, mid - side * 0.75, mid + side * 0.75], facing, [low, tone, tone], [Vector2(0, 0.1), Vector2(0.05, 0.7), Vector2(0.05, 0.7)])
		k.soft_tri([mid - side * 0.75, tip, mid + side * 0.75], facing, [tone, tone.lightened(0.12), tone], [Vector2(0.05, 0.7), Vector2(0.13, 1.0), Vector2(0.05, 0.7)])
	return k.commit(Surfaces.foliage())


## 들꽃 세 송이. 꽃잎 색은 인스턴스마다 곱해진다 (잎과 줄기도 함께 물들어 흰색에 가깝게 둔다).
static func flowers(stem: Color) -> ArrayMesh:
	var k := MeshKit.new().use_kind(LEAF)
	var up: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP]
	for f: Array in [[0.0, 0.0, 0.46, 0.1], [0.2, 0.1, 0.36, 0.085], [-0.14, 0.18, 0.4, 0.09]]:
		var foot := Vector3(f[0], 0, f[1])
		var tall: float = f[2]
		var size: float = f[3]
		var head := foot * 1.35 + Vector3.UP * tall
		var w := Vector3(0.012, 0, 0.012)
		k.soft_tri([foot - w, head, foot + w], up, [stem, stem, stem], [Vector2(0, 0.4), Vector2(0.06, 0.8), Vector2(0, 0.4)])
		for p in 6:
			var a := TAU * p / 6.0
			var out := Vector3(cos(a), 0.12, sin(a)) * size
			var s := Vector3(-sin(a), 0, cos(a)) * size * 0.42
			var c := Color.WHITE
			var tag: Array[Vector2] = [Vector2(0.06, 0.7), Vector2(0.06, 1.0), Vector2(0.06, 1.0)]
			k.soft_tri([head, head + out - s, head + out + s], up, [c.darkened(0.2), c, c], tag)
			k.soft_tri([head, head + out - s, head + out + s], up, [c.darkened(0.2), c, c], tag)
		k.blob(head + Vector3.UP * 0.012, Vector3.ONE * size * 0.32, Color("ffd34a"), 3, 6)
	return k.commit(Surfaces.foliage())


## 맞배지붕 집. xf 의 원점 = 바닥 가운데, 문은 -Z 쪽. 나무색 벽은 널빤지, 그 밖에는 회벽.
static func add_house(k: MeshKit, xf: Transform3D, size: Vector3, wall: Color, roof: Color, door: Color, window: Color, snow := Color.TRANSPARENT) -> void:
	var h := size * 0.5
	var timber := wall.s > 0.35
	var trim := wall.darkened(0.35) if timber else Color("e8e2d6")
	var x_dir := xf.basis.x.normalized()
	k.use_kind(Surfaces.Kind.PLANK if timber else Surfaces.Kind.CONCRETE, x_dir)
	k.box(xf.translated_local(Vector3(0, h.y, 0)), size, wall)
	k.use_kind(Surfaces.Kind.WOOD)
	for x: float in [-h.x, h.x]:
		for z: float in [-h.z, h.z]:
			k.box(xf.translated_local(Vector3(x, h.y, z)), Vector3(0.26, size.y, 0.26), trim)
	k.use_kind(Surfaces.Kind.CONCRETE).box(xf.translated_local(Vector3(0, 0.12, 0)), Vector3(size.x + 0.4, 0.5, size.z + 0.4), Color("8d8880"))
	k.use_kind(Surfaces.Kind.PLANK, xf.basis.y.normalized()).box(xf.translated_local(Vector3(0, 1.2, -h.z - 0.05)), Vector3(1.15, 2.3, 0.14), door)
	k.use_kind(Surfaces.Kind.WOOD)
	_frame(k, xf.translated_local(Vector3(0, 1.22, -h.z - 0.07)), Vector2(1.2, 2.35), 0.14, trim)
	for z: float in [-1.0, 1.0]:
		for x: float in [-h.x * 0.6, h.x * 0.6]:
			_window(k, xf * Transform3D(Basis(Vector3.UP, 0.0 if z < 0.0 else PI), Vector3(x, h.y * 1.15, z * (h.z + 0.02))), window, trim)
	for s: float in [-1.0, 1.0]:
		_window(k, xf * Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * (h.x + 0.02), h.y * 1.15, 0)), window, trim)
	var eave := size.y
	var ridge := size.y + h.z * 0.95
	var inside := xf * Vector3(0, h.y, 0)
	var slope := atan2(ridge - eave + 0.2, h.z + 0.5)
	var run := Vector2(ridge - eave + 0.2, h.z + 0.5).length() + 0.12
	for s: float in [-1.0, 1.0]:
		k.use_kind(Surfaces.Kind.PLANK if timber else Surfaces.Kind.CONCRETE, x_dir)
		k.tri_out(xf * Vector3(s * h.x, eave, -h.z), xf * Vector3(s * h.x, eave, h.z), xf * Vector3(s * h.x, ridge - 0.2, 0), inside, wall.darkened(0.05))
		var tilt := xf * Transform3D(Basis(Vector3.RIGHT, s * slope), Vector3(0, (eave + ridge) * 0.5 - 0.02, s * (h.z + 0.5) * 0.5))
		k.use_kind(Surfaces.Kind.SHINGLE, tilt.basis.z.normalized() * -s).box(tilt, Vector3(size.x + 1.1, 0.16, run), roof)
		k.use_kind(Surfaces.Kind.WOOD)
		for x: float in [-1.0, 1.0]: # 박공 끝의 널
			k.box(tilt.translated_local(Vector3(x * (h.x + 0.56), -0.02, 0)), Vector3(0.1, 0.26, run + 0.04), trim)
		if snow.a > 0.0:
			k.use_kind(Surfaces.Kind.SNOW).box(tilt.translated_local(Vector3(0, 0.2, s * 0.05)), Vector3(size.x + 1.2, 0.26, run + 0.12), snow)
	k.use_kind(Surfaces.Kind.WOOD).box(xf.translated_local(Vector3(0, ridge + 0.06, 0)), Vector3(size.x + 1.2, 0.18, 0.3), roof.darkened(0.2) if snow.a == 0.0 else snow)
	k.use_kind(Surfaces.Kind.PAINT)


## xf 의 -Z 를 보는 네모 틀
static func _frame(k: MeshKit, xf: Transform3D, size: Vector2, width: float, color: Color) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(xf.translated_local(Vector3(s * size.x * 0.5, 0, 0)), Vector3(width, size.y + width, 0.16), color)
		k.box(xf.translated_local(Vector3(0, s * size.y * 0.5, 0)), Vector3(size.x + width, width, 0.16), color)


static func _window(k: MeshKit, xf: Transform3D, glass: Color, trim: Color) -> void:
	k.use_kind(Surfaces.Kind.GLASS).box(xf, Vector3(0.95, 0.95, 0.08), glass)
	k.use_kind(Surfaces.Kind.WOOD)
	_frame(k, xf, Vector2(0.98, 0.98), 0.1, trim)
	k.box(xf.translated_local(Vector3(0, 0, -0.03)), Vector3(0.05, 0.95, 0.08), trim)
	k.box(xf.translated_local(Vector3(0, 0, -0.03)), Vector3(0.95, 0.05, 0.08), trim)
	k.box(xf.translated_local(Vector3(0, -0.6, -0.08)), Vector3(1.25, 0.09, 0.26), trim)
