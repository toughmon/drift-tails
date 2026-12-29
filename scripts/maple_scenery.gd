@tool
class_name MapleScenery
extends TrackScenery
## 단풍 협곡의 배경: 황혼의 단풍 숲, 가운데를 흐르는 개울과 폭포. 도로가 개울을 두 번 건넌다.

const GROUND: Array[Color] = [Color("b8702b"), Color("a9622a"), Color("c28136"), Color("9f6c30"), Color("b4582a")]
const ROCK: Array[Color] = [Color("8d7a74"), Color("7c6a68"), Color("9c8880"), Color("9a6a52")]
const BED: Array[Color] = [Color("7d7466"), Color("6b6459"), Color("8c8272")]
const LEAVES: Array[Color] = [Color("b3261f"), Color("d64a1a"), Color("e5761c"), Color("e39a28")]
const TRUNK := Color("6e4a30")
const STREAM_HALF := 6.5
const STREAM_STEP := 4.0

## 개울이 지나는 점 (x, z)
@export var stream_points: Array[Vector2] = [Vector2(10, -270), Vector2(20, -150), Vector2(15, -95), Vector2(4, -48), Vector2(0, -20),
	Vector2(30, 40), Vector2(0, 100), Vector2(-20, 180), Vector2(-10, 280)]
## 폭포가 있는 점의 번호와, 위쪽·아래쪽 물 높이
@export var falls_index := 3
@export var upper_level := Vector2(11.5, 9.6)
@export var lower_level := Vector2(2.8, 0.2)

var _stream := PackedVector3Array() # y = 물 높이
var _falls := 0


func _decorate() -> void:
	_trace_stream()
	build_terrain(110.0)
	_build_water()
	_build_trees()
	_build_rocks()
	_build_ground_leaves()
	build_signs(Color("8a5a30"), Color("8fd8f5"), Color("6b4626"))
	build_clouds(Color("ffd9bd"), Color("ff9d70"), 22, 110.0, 230.0)
	_build_mountains()
	_build_cabin()
	build_arch(ArchBuilder.Style.WOOD)


# --- 개울 ------------------------------------------------------------------

func _trace_stream() -> void:
	var curve := Curve3D.new()
	var n := stream_points.size()
	for i in n:
		var p := stream_points[i]
		var before := stream_points[maxi(i - 1, 0)]
		var after := stream_points[mini(i + 1, n - 1)]
		var tangent := Vector3(after.x - before.x, 0, after.y - before.y) / 6.0
		curve.add_point(Vector3(p.x, 0, p.y), -tangent, tangent)
	var total := curve.get_baked_length()
	var falls_at := curve.get_closest_offset(curve.get_point_position(falls_index))
	_stream.clear()
	var count := int(total / STREAM_STEP)
	for i in count + 1:
		var at := i * STREAM_STEP
		var p := curve.sample_baked(at, true)
		if at < falls_at:
			p.y = lerpf(upper_level.x, upper_level.y, at / falls_at)
			_falls = i
		else:
			p.y = lerpf(lower_level.x, lower_level.y, (at - falls_at) / (total - falls_at))
		_stream.append(p)


## (개울 가운데까지의 거리, 물 높이)
func _stream_at(x: float, z: float) -> Vector2:
	var best := INF
	var level := 0.0
	if x < -75.0 or x > 85.0:
		return Vector2(INF, 0)
	for p in _stream:
		var d := (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)
		if d < best:
			best = d
			level = p.y
	return Vector2(sqrt(best), level)


func ground_height(x: float, z: float) -> float:
	var near := road_distance(x, z)
	var d := near.x
	var bumps := noise.get_noise_2d(x, z) * 0.5 + 0.5
	var h := road_base(x, z, near)
	if is_inside(x, z):
		h += smoothstep(CORRIDOR + 1.0, 75.0, d) * (2.0 + 17.0 * bumps)
	else:
		h += smoothstep(CORRIDOR + 1.0, 95.0, d) * (12.0 + 34.0 * bumps) # 협곡의 벽
	var s := _stream_at(x, z)
	return lerpf(h, minf(s.y - 1.7, h), 1.0 - smoothstep(STREAM_HALF, STREAM_HALF + 14.0, s.x))


func ground_color(_y: float, up: float) -> Color:
	return pick(ROCK) if up < 0.68 else pick(GROUND)


func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var half := STREAM_HALF + 4.5
	for i in _stream.size() - 1:
		var a := _stream[i]
		var b := _stream[i + 1]
		var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var side := Vector3(-dir.z, 0, dir.x) * half
		if i == _falls:
			# 폭포: 평평하게 가다가 뚝 떨어진다
			var lip := a.lerp(b, 0.7)
			lip.y = a.y
			var foot := a.lerp(b, 0.96)
			foot.y = b.y - 0.3
			_water_quad(st, a, lip, side, i * STREAM_STEP, (i + 0.7) * STREAM_STEP, 0.0)
			_water_quad(st, lip, foot, side, 0.0, a.y - b.y, 1.0)
			_water_quad(st, Vector3(foot.x, b.y, foot.z), b, side, (i + 0.96) * STREAM_STEP, (i + 1) * STREAM_STEP, 0.0)
		else:
			_water_quad(st, a, b, side, i * STREAM_STEP, (i + 1) * STREAM_STEP, 0.0)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/stream.gdshader")
	st.set_material(mat)
	mesh_node(st.commit(), "Stream", false)
	_build_mist()


func _water_quad(st: SurfaceTool, a: Vector3, b: Vector3, side: Vector3, va: float, vb: float, steep: float) -> void:
	var steps := 4
	for i in steps:
		var u0 := float(i) / steps
		var u1 := float(i + 1) / steps
		var s0 := side * (u0 * 2.0 - 1.0)
		var s1 := side * (u1 * 2.0 - 1.0)
		for v: Array in [[a + s0, u0, va], [b + s0, u0, vb], [b + s1, u1, vb], [a + s0, u0, va], [b + s1, u1, vb], [a + s1, u1, va]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.set_uv2(Vector2(steep, 0))
			st.add_vertex(v[0])


## 폭포 아래 피어오르는 물안개
func _build_mist() -> void:
	var p := GPUParticles3D.new()
	p.name = "Mist"
	p.amount = 26
	p.lifetime = 1.6
	p.position = _stream[mini(_falls + 1, _stream.size() - 1)] + Vector3.UP * 0.4
	p.visibility_aabb = AABB(Vector3(-14, -4, -14), Vector3(28, 14, 28))
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(7.0, 0.3, 1.5)
	mat.direction = Vector3.UP
	mat.spread = 40.0
	mat.initial_velocity_min = 1.2
	mat.initial_velocity_max = 2.8
	mat.gravity = Vector3(0, -1.0, 0)
	mat.scale_min = 0.6
	mat.scale_max = 1.6
	p.process_material = mat
	var puff := SphereMesh.new()
	puff.radius = 0.7
	puff.height = 1.4
	puff.radial_segments = 8
	puff.rings = 4
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_color = Color(1, 1, 1, 0.22)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = pm
	p.draw_pass_1 = puff
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


# --- 숲 --------------------------------------------------------------------

func _in_stream(p: Vector3) -> bool:
	return _stream_at(p.x, p.z).x < STREAM_HALF + 6.0


func _build_trees() -> void:
	var counts := [150, 160, 130, 60] # 진홍·주홍이 주인공, 노랑은 조금만
	for i in LEAVES.size():
		var spots := land_spots(counts[i], 19.0, 105.0, 0.85, 1.75, 0.2, 0.45, _in_stream)
		scatter(PropKit.maple(LEAVES[i], TRUNK, 20 + i * 9), spots, "Maples%d" % i)
	var greens: Array[Color] = [Color("5d6b2c"), Color("6f7a30"), Color("8a8a36"), Color("a39a3e")]
	scatter(PropKit.pine(greens, TRUNK), land_spots(90, 30.0, 110.0, 1.0, 1.9, 0.4, 0.6, _in_stream), "Pines")
	scatter(PropKit.bush(Color("d9541f"), Color("eb8f2a")), land_spots(120, 17.0, 60.0, 0.6, 1.3, 0.1, 0.4, _in_stream), "BushesOrange")
	scatter(PropKit.bush(Color("b32c2c"), Color("cf4427")), land_spots(80, 17.0, 60.0, 0.6, 1.3, 0.1, 0.4, _in_stream), "BushesRed")


func _build_rocks() -> void:
	var mesh := PropKit.rock(Color("857872"), Color("74686a"), Color("8f8a3c"))
	var spots := land_spots(70, 18.0, 80.0, 0.6, 1.9, 0.3, 0.4, _in_stream)
	# 물가를 따라 늘어선 바위
	for i in range(1, _stream.size() - 1):
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.35 and i != _falls:
				continue
			var p := _stream[i]
			var dir := (_stream[i + 1] - _stream[i - 1])
			var side := Vector3(-dir.z, 0, dir.x).normalized() * s * (STREAM_HALF + rng.randf_range(0.5, 4.5))
			var at := Vector3(p.x + side.x, 0, p.z + side.z)
			at.y = maxf(ground_height(at.x, at.z), p.y - 0.8)
			if at.y > p.y + 3.5:
				continue
			var size := rng.randf_range(0.7, 1.8) * (1.5 if absi(i - _falls) < 2 else 1.0)
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * rng.randf_range(0.7, 1.1), size)), at))
	scatter(mesh, spots, "Rocks")


## 갓길과 숲 바닥에 쌓인 낙엽
func _build_ground_leaves() -> void:
	var spots := shoulder_spots(1500, 9.4, 13.2, 0.7, 1.5)
	var tints := PackedColorArray()
	for i in spots.size():
		spots[i].origin.y += 0.05
		spots[i].basis = spots[i].basis * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
		tints.append(pick(LEAVES))
	scatter(RoadBuilder.leaf_mesh(), spots, "GroundLeaves", false, tints)
	scatter(PropKit.grass_tuft(Color("e8b04a"), Color("cf8f30")), shoulder_spots(600, 10.4, 13.0, 0.6, 1.2), "GrassTufts", false)


func _build_mountains() -> void:
	var k := MeshKit.new()
	k.blob(Vector3(0, 0, 0), Vector3(120, 105, 90), Color("6f5f96"), 5, 8, 0.16, 41, -0.05, Basis(), 0.06)
	k.blob(Vector3(105, -8, 25), Vector3(90, 72, 70), Color("8570a6"), 5, 8, 0.16, 42, -0.05, Basis(), 0.06)
	build_far_mountains(k.commit(), 13, 480.0, 660.0, 0.9, 1.5, -10.0)


## 숲속 통나무집
func _build_cabin() -> void:
	var at := 520.0
	var p := track.point(at, -outer_side() * 34.0)
	var k := MeshKit.new()
	PropKit.add_house(k, Transform3D(), Vector3(8, 4, 6), Color("a06a3a"), Color("6b3a2a"), Color("5a3620"), Color("ffd98a"))
	k.box_at(Vector3(2.6, 6.6, 1.2), Vector3(0.9, 2.6, 0.9), Color("8b7d78"))
	k.box_at(Vector3(0, 0.1, -4.4), Vector3(8, 0.3, 3.0), Color("8a5a30"))
	var node := mesh_node(k.commit(), "Cabin")
	node.position = Vector3(p.x, ground_height(p.x, p.z) + 0.2, p.z)
	node.rotation.y = track.yaw_at(at) + PI * 0.5 * outer_side()
