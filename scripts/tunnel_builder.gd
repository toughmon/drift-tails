@tool
class_name TunnelBuilder
extends RefCounted
## 밝은 터널. 안쪽 아치·조명·돌 테두리와, 그 위를 덮는 바위산을 만든다.

const ROCK: Array[Color] = [Color("6f7a92"), Color("626c85"), Color("7d889f"), Color("566079")]
const SNOW: Array[Color] = [Color("f4f8fd"), Color("e4edf8"), Color("d6e3f3")]
const LAMP := Color("ffe2a0")
const ARCH_STEPS := 20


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
	var k := MeshKit.new().use_kind(Surfaces.Kind.CONCRETE)
	var glow := MeshKit.new()
	var rows := int((zone.y - zone.x) / 4.0)
	var stain := FastNoiseLite.new()
	stain.frequency = 0.05
	for r in rows:
		var a := lerpf(zone.x, zone.y, float(r) / rows)
		var b := lerpf(zone.x, zone.y, float(r + 1) / rows)
		for s in ARCH_STEPS:
			var p := _arch(half, float(s) / ARCH_STEPS)
			var q := _arch(half, float(s + 1) / ARCH_STEPS)
			# 안쪽을 보는 면: tri_out 의 중심을 바깥에 둔다
			var m := (p + q) * 0.5
			var outside := track.point((a + b) * 0.5, m.x * 2.0, m.y * 2.0 + 2.0)
			k.quad_out(track.point(a, p.x, p.y), track.point(b, p.x, p.y), track.point(b, q.x, q.y), track.point(a, q.x, q.y), outside, Color.WHITE)
			# 4 m 마다 도드라진 콘크리트 갈비
			var rib_p := _arch(half, float(s) / ARCH_STEPS, -0.22)
			var rib_q := _arch(half, float(s + 1) / ARCH_STEPS, -0.22)
			k.quad_out(track.point(a, rib_p.x, rib_p.y), track.point(a + 0.55, rib_p.x, rib_p.y), track.point(a + 0.55, rib_q.x, rib_q.y), track.point(a, rib_q.x, rib_q.y), outside, Color.WHITE)
			for edge: float in [a, a + 0.55]:
				k.quad_out(track.point(edge, p.x, p.y), track.point(edge, q.x, q.y), track.point(edge, rib_q.x, rib_q.y), track.point(edge, rib_p.x, rib_p.y), track.point(a + 0.27, m.x, m.y), Color.WHITE)
		if r % 2 == 0:
			for t: float in [0.3, 0.7]:
				var c := _arch(half, t, -0.3)
				var xf := Transform3D(Basis(Vector3.UP, track.yaw_at(a)) * Basis(Vector3.BACK, (0.5 - t) * -2.4), track.point((a + b) * 0.5, c.x, c.y))
				glow.box(xf, Vector3(0.9, 0.16, 2.6), LAMP)
		# 벽 양쪽의 유도등
		for s: float in [-1.0, 1.0]:
			glow.box(Transform3D(Basis(Vector3.UP, track.yaw_at(a)), track.point(a, s * (half - 0.15), 1.5)), Vector3(0.12, 0.3, 0.7), Color("7fe0ff") if s < 0 else Color("ffb86a"))
	k.recolor(0, func(p: Vector3, _kind: int) -> Color: return Color("8d94a4").lerp(Color("bcc1cc"), stain.get_noise_3dv(p) * 0.9 + 0.5))
	# 입구와 출구의 돌 테두리
	k.use_kind(Surfaces.Kind.ROCK)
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
	var ridges := FastNoiseLite.new()
	ridges.seed = 31
	ridges.frequency = 0.045
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridges.fractal_octaves = 3
	# 가로 위치와 높이: 왼쪽 산자락 → 아치 위 → 오른쪽 산자락
	var outline := Curve.new()
	outline.min_domain = -46.0
	outline.max_domain = 52.0
	outline.min_value = -10.0
	outline.max_value = 60.0
	for p: Vector2 in [Vector2(-46, -6), Vector2(-37, 8), Vector2(-28, 17), Vector2(-14, 21), Vector2(-5, 28), Vector2(2, 32), Vector2(12, 27), Vector2(25, 31), Vector2(37, 24), Vector2(52, -4)]:
		outline.add_point(p)
	var rows := int((zone.y - zone.x) / 2.8)
	# 아치 테두리와 딱 맞물리도록, 아치 위에서는 각도를 고르게 나눈다
	var edge := half + 1.9
	var across := PackedFloat32Array()
	for i in 11:
		across.append(lerpf(-46.0, -edge, i / 11.0))
	for i in 16:
		across.append(-cos(PI * i / 16.0) * edge)
	for i in 13:
		across.append(lerpf(edge, 52.0, i / 12.0))
	var cols := across.size() - 1
	var grid: Array[PackedVector3Array] = []
	for r in rows + 1:
		var row := PackedVector3Array()
		var t := float(r) / rows
		var hump := 0.72 + 0.5 * sin(PI * t)
		var at := lerpf(zone.x, zone.y, t)
		for c in cols + 1:
			var x := across[c]
			var rough := ridges.get_noise_2d(x, at)
			var y := outline.sample(x) * hump + rough * 5.5
			if absf(x) <= half + 3.5:
				y = maxf(y, 12.6 + rough * 1.5) # 아치보다 항상 위로
			row.append(track.point(at, x, y))
		grid.append(row)
	for r in rows:
		for c in cols:
			_rock_tri(k, grid[r][c], grid[r + 1][c], grid[r + 1][c + 1])
			_rock_tri(k, grid[r][c], grid[r + 1][c + 1], grid[r][c + 1])
	# 앞뒤 절벽: 아치 테두리 바깥을 울퉁불퉁한 바위로 막는다
	k.use_kind(Surfaces.Kind.ROCK)
	var steps := 9
	for end in 2:
		var top := grid[0] if end == 0 else grid[rows]
		var at := zone.x if end == 0 else zone.y
		var facing := -1.0 if end == 0 else 1.0
		var face: Array[PackedVector3Array] = []
		for s in steps + 1:
			var t := float(s) / steps
			var row := PackedVector3Array()
			for c in cols + 1:
				var x := across[c]
				var p := _face_point(track, at, top[c], x, half, t)
				var out := track.point(at + facing, x, 0.0) - track.point(at, x, 0.0)
				var bulge := (ridges.get_noise_3d(x * 1.4, t * 34.0, at) * 0.5 + 0.5) * 3.2 * sin(PI * t)
				row.append(p + out * bulge)
			face.append(row)
		for s in steps:
			for c in cols:
				var behind := (face[s][c] + face[s + 1][c + 1]) * 0.5 - track.forward_at(at) * facing * 20.0
				k.quad_out(face[s][c], face[s][c + 1], face[s + 1][c + 1], face[s + 1][c], behind, Color.WHITE)
	k.recolor(0, func(p: Vector3, kind: int) -> Color:
		var patch := clampf(ridges.get_noise_3dv(p * 1.6) * 0.5 + 0.5, 0.0, 1.0)
		return SNOW[1].lerp(SNOW[0], patch) if kind == Surfaces.Kind.SNOW else ROCK[1].lerp(ROCK[2].lightened(0.16), patch))
	RoadBuilder.add_mesh(root, k.commit(), "TunnelMountain").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


## 절벽의 점: 아래쪽은 아치 테두리(또는 땅), 위쪽은 산 윗면
static func _face_point(track: Track, at: float, top: Vector3, x: float, half: float, t: float) -> Vector3:
	var floor_y := -4.0
	if absf(x) < half + 1.88:
		var angle := acos(clampf(-x / (half + 1.9), -1.0, 1.0))
		floor_y = 2.6 + sin(angle) * 8.0
	return track.point(at, x, floor_y).lerp(top, t)


## 완만한 면에는 눈이 쌓인다
static func _rock_tri(k: MeshKit, a: Vector3, b: Vector3, c: Vector3) -> void:
	var up := absf((c - a).cross(b - a).normalized().y)
	k.use_kind(Surfaces.Kind.SNOW if up > 0.6 else Surfaces.Kind.ROCK)
	k.tri(a, b, c, Color.WHITE)
