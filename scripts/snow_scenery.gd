@tool
class_name SnowScenery
extends TrackScenery
## 설산 호수의 배경: 가운데는 얼어붙은 호수, 바깥은 눈 덮인 산. 위쪽 구간은 터널로 지난다.

const SNOW: Array[Color] = [Color("f3f7fd"), Color("e6eef9"), Color("dbe6f5"), Color("eef4fc")]
const ROCK: Array[Color] = [Color("7d879c"), Color("6c778e"), Color("8c96aa"), Color("616c84")]
## 눈 셋, 드러난 바위 둘
const LAND: Array[Color] = [Color("eef4fc"), Color("dde8f6"), Color("f8fbff"), Color("8791a6"), Color("626d84")]
const GREENS: Array[Color] = [Color("2c5a4c"), Color("316654"), Color("38725c"), Color("417e64")]
const TRUNK := Color("5c4636")
const LAKE_Y := 3.0
const SHORE := 20.0

## 오두막과 부두가 있는 자리 (출발선부터의 거리)
@export var cabin_offset := 1210.0


func _decorate() -> void:
	build_terrain(Surfaces.ground(TrackTheme.Ground.SNOW, LAND), 130.0)
	_build_lake()
	_build_trees()
	_build_rocks()
	_build_ice_blocks()
	_build_snowmen()
	_build_cabin()
	build_signs(Color("2f7fd0"), Color("f4fbff"), Color("6d7788"))
	_build_mountains()
	build_arch(ArchBuilder.Style.SNOW)


## 터널 산자락 아래는 땅이 받쳐 주도록 호수를 멀리 물린다 (0 = 보통, 1 = 터널 한가운데)
func _tunnel_share(at: float) -> float:
	var share := 0.0
	for z in track.tunnels:
		share = maxf(share, smoothstep(z.x - 40.0, z.x - 5.0, at) * (1.0 - smoothstep(z.y + 5.0, z.y + 40.0, at)))
	return share


func ground_height(x: float, z: float) -> float:
	var at := track.closest_offset(Vector3(x, 8.0, z))
	var p := track.position_at(at)
	var near := Vector2(Vector2(x - p.x, z - p.z).length(), p.y)
	var d := near.x
	var base := road_base(x, z, near)
	var bumps := noise.get_noise_2d(x, z) * 0.5 + 0.5
	if is_inside(x, z):
		var shore := lerpf(SHORE + bumps * 9.0, 50.0, _tunnel_share(at))
		return lerpf(base, LAKE_Y - 2.0, smoothstep(shore, shore + 15.0, d))
	return base + smoothstep(CORRIDOR + 1.0, 120.0, d) * (14.0 + 44.0 * bumps)


# --- 호수 ------------------------------------------------------------------

func _build_lake() -> void:
	var k := MeshKit.new().use_kind(Surfaces.Kind.ICE)
	var tones: Array[Color] = [Color("9fd6ef"), Color("a8dbf1"), Color("97d0ec"), Color("afe0f4"), Color("a4d9f0")]
	var cell := 13.0
	var n := 34
	var grid := PackedVector3Array()
	for j in n + 1:
		for i in n + 1:
			var x := (i - n * 0.5) * cell + rng.randf_range(-4.0, 4.0)
			var z := (j - n * 0.5) * cell + 10.0 + rng.randf_range(-4.0, 4.0)
			grid.append(Vector3(x, LAKE_Y, z))
	for j in n:
		for i in n:
			var a := grid[j * (n + 1) + i]
			var b := grid[j * (n + 1) + i + 1]
			var c := grid[(j + 1) * (n + 1) + i]
			var d := grid[(j + 1) * (n + 1) + i + 1]
			if not is_inside((a.x + d.x) * 0.5, (a.z + d.z) * 0.5):
				continue
			k.tri(a, b, c, pick(tones))
			k.tri(b, d, c, pick(tones))
	mesh_node(k.commit(), "Lake", false)

	# 얼음 위의 하얀 금과 눈 더미
	var marks := MeshKit.new().use_kind(Surfaces.Kind.SNOW)
	for i in 90:
		var p := Vector3(rng.randf_range(-190, 190), LAKE_Y + 0.04, rng.randf_range(-130, 150))
		if not is_inside(p.x, p.z) or road_distance(p.x, p.z).x < 38.0:
			continue
		var dir := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
		for s in 3:
			var q := p + dir * rng.randf_range(4.0, 11.0)
			var w := dir.cross(Vector3.UP) * rng.randf_range(0.12, 0.3)
			marks.quad(p - w, q - w * 0.6, q + w * 0.6, p + w, Color("f2fbff"))
			p = q
			dir = dir.rotated(Vector3.UP, rng.randf_range(-0.8, 0.8))
		if i % 4 == 0:
			marks.blob(p, Vector3(rng.randf_range(2.5, 6.0), 0.35, rng.randf_range(2.0, 4.5)), SNOW[0], 4, 9, 0.12, i, 0.0)
	mesh_node(marks.commit(), "LakeMarks", false)


func _build_ice_blocks() -> void:
	var k := MeshKit.new().use_kind(Surfaces.Kind.ICE)
	k.loft([{c = Vector3(0, 0.55, -0.9), w = 0.8, h = 0.7, bevel = 0.3}, {c = Vector3(0.1, 0.6, 0.9), w = 0.95, h = 0.6, bevel = 0.3}], Color("a6dcf4"))
	k.loft([{c = Vector3(1.3, 0.3, 0.2), w = 0.45, h = 0.4, bevel = 0.3}, {c = Vector3(1.4, 0.3, 1.1), w = 0.4, h = 0.35, bevel = 0.3}], Color("c4ebfa"))
	k.use_kind(Surfaces.Kind.SNOW).box_at(Vector3(0, 1.22, 0), Vector3(1.4, 0.14, 1.6), Color("f4faff"))
	var spots: Array[Transform3D] = []
	var tries := 0
	while spots.size() < 60 and tries < 900:
		tries += 1
		var p := track.point(rng.randf() * track.length, -outer_side() * rng.randf_range(24.0, 60.0))
		if not is_inside(p.x, p.z) or ground_height(p.x, p.z) > LAKE_Y + 0.6:
			continue
		p.y = LAKE_Y - 0.1
		var s := rng.randf_range(0.7, 2.0)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
	scatter(k.commit(), spots, "IceBlocks")


# --- 눈밭 ------------------------------------------------------------------

func _blocked(p: Vector3) -> bool:
	var at := track.closest_offset(Vector3(p.x, 8.0, p.z))
	if _tunnel_share(at) > 0.05 and absf(track.lateral_at(p, at)) < 50.0:
		return true
	var c := track.point(cabin_offset, -outer_side() * 25.0)
	return p.y < LAKE_Y + 0.7 or Vector2(p.x - c.x, p.z - c.z).length() < 12.0


func _build_trees() -> void:
	var pines := land_spots(330, 19.5, 125.0, 0.85, 1.9, 0.4, 0.7, _blocked)
	plant(func(fine: bool) -> Mesh: return PropKit.pine(GREENS, TRUNK, Color("f1f6fd"), fine), pines, "Pines", 0.1)
	var mound := SoftKit.new()
	mound.kind = Surfaces.Kind.SNOW
	mound.ball(Vector3.ZERO, Vector3(2.2, 0.9, 1.7), SNOW[0], Basis(), 12, 20)
	mound.ball(Vector3(1.6, 0, 0.5), Vector3(1.3, 0.6, 1.2), SNOW[1], Basis(), 10, 16)
	scatter(mound.commit(), land_spots(150, 16.5, 70.0, 0.6, 1.6, 0.0, 0.55, _blocked), "SnowMounds")


func _build_rocks() -> void:
	scatter(PropKit.rock(Color("76819a"), Color("67728b"), SNOW[0], Surfaces.Kind.SNOW), land_spots(110, 18.0, 90.0, 0.7, 2.3, 0.3, 0.6, _blocked), "Rocks")


func _build_snowmen() -> void:
	var k := SoftKit.new()
	k.kind = Surfaces.Kind.SNOW
	k.ball(Vector3(0, 0.6, 0), Vector3(0.85, 0.75, 0.85), SNOW[0], Basis(), 14, 24)
	k.ball(Vector3(0, 1.65, 0), Vector3(0.6, 0.56, 0.6), SNOW[0], Basis(), 14, 24)
	k.ball(Vector3(0, 2.45, 0), Vector3(0.44, 0.42, 0.44), SNOW[0], Basis(), 14, 24)
	k.kind = Surfaces.Kind.PAINT
	k.cone(Vector3(0, 2.42, -0.4), Vector3(0, 2.38, -0.95), 0.09, 0.0, 6, Color("f08a24"))
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(s * 0.16, 2.56, -0.38), Vector3.ONE * 0.06, Color("2a2b31"), 4, 6)
		k.cone(Vector3(s * 0.5, 1.75, 0), Vector3(s * 1.25, 2.2, -0.1), 0.05, 0.03, 4, TRUNK)
	for i in 5: # 웃는 입
		var a := lerpf(-0.9, 0.9, i / 4.0)
		k.blob(Vector3(sin(a) * 0.2, 2.34 - cos(a) * 0.1, -0.4), Vector3.ONE * 0.035, Color("2a2b31"), 4, 5)
	k.ring(Transform3D(Basis(), Vector3(0, 2.08, 0)), 0.42, 0.13, Color("d8402f"), 28, 10)
	k.box_at(Vector3(0.3, 1.75, -0.48), Vector3(0.2, 0.6, 0.1), Color("d8402f"))
	k.cone(Vector3(0, 2.75, 0), Vector3(0, 2.83, 0), 0.52, 0.52, 24, Color("3f8fe0"))
	k.cone(Vector3(0, 2.83, 0), Vector3(0, 3.3, 0), 0.34, 0.3, 24, Color("3f8fe0"))
	k.cone(Vector3(0, 2.83, 0), Vector3(0, 2.93, 0), 0.35, 0.345, 24, Color("f4f8fd"))
	var spots: Array[Transform3D] = []
	for at: float in [48.0, 170.0, 395.0, 505.0, 860.0, 1030.0, 1130.0, 1290.0]:
		var side := outer_side() * (1.0 if spots.size() % 2 else -1.0) * 17.0
		var p := track.point(at, side)
		p.y = ground_height(p.x, p.z) - 0.1
		spots.append(Transform3D(Basis(Vector3.UP, track.yaw_at(at) + PI + rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * rng.randf_range(1.2, 1.6)), p))
	scatter(k.commit(), spots, "Snowmen")


## 호숫가 오두막과 부두
func _build_cabin() -> void:
	var k := MeshKit.new()
	var wood := Color("8a5f3c")
	PropKit.add_house(k, Transform3D(Basis(), Vector3(0, 0.6, 0)), Vector3(8, 4, 6), wood, Color("6e4630"), Color("5a3a24"), Color("ffe09a"), SNOW[0])
	k.use_kind(Surfaces.Kind.PLANK, Vector3.RIGHT).box_at(Vector3(0, 0.3, 0), Vector3(12, 0.5, 11), wood.darkened(0.15))
	k.use_kind(Surfaces.Kind.WOOD)
	for x: float in [-5.4, 0.0, 5.4]:
		for z: float in [-4.8, 4.8]:
			k.box_at(Vector3(x, -1.6, z), Vector3(0.45, 4.4, 0.45), wood.darkened(0.3))
	for i in 9: # 호수로 뻗은 부두
		k.box_at(Vector3(2.5, 0.2, -6.6 - i * 1.25), Vector3(3.0, 0.22, 1.1), wood.lightened(0.05 * (i % 3)))
		if i % 3 == 2:
			for s: float in [-1.0, 1.0]:
				k.box_at(Vector3(2.5 + s * 1.5, -0.6, -6.6 - i * 1.25), Vector3(0.3, 2.6, 0.3), wood.darkened(0.3))
	k.use_kind(Surfaces.Kind.ROCK).box_at(Vector3(-2.4, 5.8, 1.0), Vector3(1.0, 2.6, 1.0), Color("7d879c"))
	k.use_kind(Surfaces.Kind.SNOW).box_at(Vector3(-2.4, 7.2, 1.0), Vector3(1.2, 0.3, 1.2), SNOW[0])
	var p := track.point(cabin_offset, -outer_side() * 26.0)
	var node := mesh_node(k.commit(), "Cabin")
	node.position = Vector3(p.x, maxf(ground_height(p.x, p.z), LAKE_Y + 1.6), p.z)
	node.rotation.y = track.yaw_at(cabin_offset) + PI * 0.5 * outer_side() # 앞문과 부두가 호수를 본다


func _build_mountains() -> void:
	var k := MeshKit.new()
	_peak(k, Vector3.ZERO, 130.0, 150.0, 51)
	_peak(k, Vector3(120, 0, 30), 95.0, 98.0, 52)
	_peak(k, Vector3(-105, 0, 15), 85.0, 82.0, 53)
	build_far_mountains(k.commit(), 12, 470.0, 690.0, 0.9, 1.5, -12.0)


## 봉우리 하나: 가파른 면은 바위, 완만한 면과 위쪽은 눈
func _peak(k: MeshKit, base: Vector3, radius: float, height: float, seed_value_: int) -> void:
	var ridges := FastNoiseLite.new()
	ridges.seed = seed_value_
	ridges.frequency = 0.02
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridges.fractal_octaves = 4
	var sides := 72
	var rows := 26
	var from := k.verts.size()
	var grid: Array[PackedVector3Array] = []
	for j in rows + 1:
		var t := float(j) / rows
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * (i + 0.5 * (j % 2)) / sides
			var out := Vector3(cos(a), 0, sin(a))
			var w := radius * pow(1.0 - t, 1.12)
			var rough := ridges.get_noise_3dv(out * w + Vector3.UP * t * height * 0.4)
			ring.append(base + out * w * (1.0 + rough * 0.26) + Vector3.UP * height * clampf(t + rough * 0.075 * sin(PI * t), 0.0, 1.0))
		grid.append(ring)
	for j in rows:
		for i in sides:
			var i2 := (i + 1) % sides
			var t := (j + 0.5) / rows
			for p: Array in ([[grid[j][i], grid[j][i2], grid[j + 1][i]], [grid[j][i2], grid[j + 1][i2], grid[j + 1][i]]] if j % 2 == 0
					else [[grid[j][i], grid[j + 1][i2], grid[j + 1][i]], [grid[j][i], grid[j][i2], grid[j + 1][i2]]]):
				var up := absf((((p[2] - p[0]) as Vector3).cross(p[1] - p[0])).normalized().y)
				var snowy := up + t * 0.42 > 0.72
				k.use_kind(Surfaces.Kind.SNOW if snowy else Surfaces.Kind.ROCK)
				k.tri_out(p[0], p[1], p[2], base, SNOW[0])
	k.recolor(from, func(p: Vector3, kind: int) -> Color:
		var patch := clampf(ridges.get_noise_3dv(p * 1.7) * 0.5 + 0.5, 0.0, 1.0)
		return SNOW[1].lerp(SNOW[0], patch) if kind == Surfaces.Kind.SNOW else ROCK[0].darkened(0.12).lerp(ROCK[0].lightened(0.3), patch))
