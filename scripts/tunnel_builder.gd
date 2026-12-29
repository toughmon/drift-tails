@tool
class_name TunnelBuilder
extends RefCounted
## 밝은 터널. 안쪽 아치·조명·돌 테두리와, 그 위를 덮는 바위산을 만든다.

const ROCK: Array[Color] = [Color("6f7a92"), Color("626c85"), Color("7d889f"), Color("566079")]
const SNOW: Array[Color] = [Color("f4f8fd"), Color("e4edf8"), Color("d6e3f3")]
const LAMP := Color("ffe2a0")
const ARCH_STEPS := 12


static func add_tunnel(root: Node3D, track: Track, zone: Vector2) -> void:
	var half := track.wall_lateral + 1.0
	_add_inside(root, track, zone, half)
	_add_mountain(root, track, zone, half)
	# 안이 어둡지 않도록 따뜻한 등을 촘촘히 단다
	var lamps := maxi(int((zone.y - zone.x) / 13.0), 2)
	for i in lamps:
		var light := OmniLight3D.new()
		light.position = track.point(lerpf(zone.x, zone.y, (i + 0.5) / lamps), 0.0, 6.6)
		light.light_color = Color("ffe3b0")
		light.light_energy = 6.5
		light.omni_range = 24.0
		light.omni_attenuation = 0.7
		root.add_child(light)


## 아치 단면의 한 점. t = 0(왼쪽 바닥) ~ 1(오른쪽 바닥)
static func _arch(half: float, t: float, grow := 0.0) -> Vector2:
	var angle := PI * t
	return Vector2(-cos(angle) * (half + grow), 2.6 + sin(angle) * (6.4 + grow)) if t > 0.0 and t < 1.0 else Vector2((-1.0 if t <= 0.0 else 1.0) * (half + grow), -0.6)


static func _add_inside(root: Node3D, track: Track, zone: Vector2, half: float) -> void:
	var k := MeshKit.new()
	var glow := MeshKit.new()
	var rows := int((zone.y - zone.x) / 4.0)
	for r in rows:
		var a := lerpf(zone.x, zone.y, float(r) / rows)
		var b := lerpf(zone.x, zone.y, float(r + 1) / rows)
		for s in ARCH_STEPS:
			var p := _arch(half, float(s) / ARCH_STEPS)
			var q := _arch(half, float(s + 1) / ARCH_STEPS)
			var tone := Color("a9afbd").darkened(0.07 * ((r + s) % 3))
			# 안쪽을 보는 면: tri_out 의 중심을 바깥에 둔다
			var m := (p + q) * 0.5
			var outside := track.point((a + b) * 0.5, m.x * 2.0, m.y * 2.0 + 2.0)
			k.quad_out(track.point(a, p.x, p.y), track.point(b, p.x, p.y), track.point(b, q.x, q.y), track.point(a, q.x, q.y), outside, tone)
		if r % 2 == 0:
			for t: float in [0.3, 0.7]:
				var c := _arch(half, t, -0.3)
				var xf := Transform3D(Basis(Vector3.UP, track.yaw_at(a)) * Basis(Vector3.BACK, (0.5 - t) * -2.4), track.point((a + b) * 0.5, c.x, c.y))
				glow.box(xf, Vector3(0.9, 0.16, 2.6), LAMP)
		# 벽 양쪽의 유도등
		for s: float in [-1.0, 1.0]:
			glow.box(Transform3D(Basis(Vector3.UP, track.yaw_at(a)), track.point(a, s * (half - 0.15), 1.5)), Vector3(0.12, 0.3, 0.7), Color("7fe0ff") if s < 0 else Color("ffb86a"))
	# 입구와 출구의 돌 테두리
	for end: float in [zone.x, zone.y]:
		var facing := -1.0 if end == zone.x else 1.0
		for s in ARCH_STEPS:
			var t0 := float(s) / ARCH_STEPS
			var t1 := float(s + 1) / ARCH_STEPS
			var i0 := _arch(half, t0, -0.25)
			var i1 := _arch(half, t1, -0.25)
			var o0 := _arch(half, t0, 2.2)
			var o1 := _arch(half, t1, 2.2)
			var near := end + facing * 1.6
			var stone := ROCK[s % ROCK.size()].lightened(0.14)
			var inside := track.point(end - facing * 4.0, (i0.x + o0.x) * 0.5, (i0.y + o0.y) * 0.5)
			k.quad_out(track.point(near, i0.x, i0.y), track.point(near, i1.x, i1.y), track.point(near, o1.x, o1.y), track.point(near, o0.x, o0.y), inside, stone)
			var deep := end - facing * 3.0
			var axis := track.point(end, 0.0, 2.0)
			k.quad_out(track.point(near, o0.x, o0.y), track.point(near, o1.x, o1.y), track.point(deep, o1.x, o1.y), track.point(deep, o0.x, o0.y), axis, stone.darkened(0.08))
			var far := track.point(end, i0.x * 3.0, i0.y * 3.0)
			k.quad_out(track.point(near, i0.x, i0.y), track.point(near, i1.x, i1.y), track.point(end, i1.x, i1.y), track.point(end, i0.x, i0.y), far, stone.darkened(0.16))
	var mi := RoadBuilder.add_mesh(root, k.commit(), "Tunnel")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	RoadBuilder.add_mesh(root, glow.commit(MeshKit.glow_material()), "TunnelLamps", false)


## 터널 위를 덮는 눈 덮인 바위산
static func _add_mountain(root: Node3D, track: Track, zone: Vector2, half: float) -> void:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var rows := int((zone.y - zone.x) / 8.0)
	# 가로 위치와 높이: 왼쪽 산자락 → 아치 위 → 오른쪽 산자락
	var columns: Array[Vector2] = [Vector2(-46, -6), Vector2(-37, 8), Vector2(-28, 17), Vector2(-half - 2.0, 21), Vector2(-7, 27), Vector2(2, 33),
		Vector2(10, 30), Vector2(half + 2.0, 26), Vector2(25, 31), Vector2(37, 24), Vector2(52, 10)]
	var grid: Array[PackedVector3Array] = []
	for r in rows + 1:
		var row := PackedVector3Array()
		var t := float(r) / rows
		var hump := 0.72 + 0.5 * sin(PI * t)
		for c in columns.size():
			var p := columns[c]
			var y := p.y * hump + rng.randf_range(-2.4, 3.0)
			if absf(p.x) <= half + 2.5:
				y = maxf(y, 13.0) # 아치보다 항상 위로
			row.append(track.point(lerpf(zone.x, zone.y, t) + (rng.randf_range(-2.0, 2.0) if r > 0 and r < rows else 0.0), p.x + rng.randf_range(-1.0, 1.0), y))
		grid.append(row)
	for r in rows:
		for c in columns.size() - 1:
			_rock_tri(k, rng, grid[r][c], grid[r + 1][c], grid[r + 1][c + 1])
			_rock_tri(k, rng, grid[r][c], grid[r + 1][c + 1], grid[r][c + 1])
	# 앞뒤 절단면: 아치 테두리 바깥을 바위로 막는다
	for end in 2:
		var row := grid[0] if end == 0 else grid[rows]
		var at := zone.x if end == 0 else zone.y
		var inside := track.point(zone.x + 12.0 if end == 0 else zone.y - 12.0, 0.0, 8.0)
		for c in columns.size() - 1:
			var steps := 5
			for s in steps:
				var lo0 := _face_point(track, at, row[c], columns[c].x, half, float(s) / steps)
				var hi0 := _face_point(track, at, row[c], columns[c].x, half, float(s + 1) / steps)
				var lo1 := _face_point(track, at, row[c + 1], columns[c + 1].x, half, float(s) / steps)
				var hi1 := _face_point(track, at, row[c + 1], columns[c + 1].x, half, float(s + 1) / steps)
				k.quad_out(lo0, lo1, hi1, hi0, inside, ROCK[rng.randi() % ROCK.size()])
	RoadBuilder.add_mesh(root, k.commit(), "TunnelMountain").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


## 절단면의 점: 아래쪽은 아치 테두리(또는 땅), 위쪽은 산 윗면
static func _face_point(track: Track, at: float, top: Vector3, x: float, half: float, t: float) -> Vector3:
	var floor_y := -4.0
	if absf(x) < half + 1.9:
		var angle := acos(clampf(-x / (half + 1.9), -1.0, 1.0))
		floor_y = 2.6 + sin(angle) * 8.0
	return track.point(at, x, floor_y).lerp(top, t)


static func _rock_tri(k: MeshKit, rng: RandomNumberGenerator, a: Vector3, b: Vector3, c: Vector3) -> void:
	var up := absf((c - a).cross(b - a).normalized().y)
	k.tri(a, b, c, SNOW[rng.randi() % SNOW.size()] if up > 0.62 else ROCK[rng.randi() % ROCK.size()])
