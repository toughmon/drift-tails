@tool
class_name TrackScenery
extends Node3D
## 트랙 배경의 공통 도구. 트랙마다 이 클래스를 이어받아 _decorate 와 ground_height 를 채운다.
## 배경은 도로가 다시 만들어질 때마다 함께 다시 만들어진다.

const CELL := 7.0
## 중심선에서 이 거리까지는 땅이 도로를 따라간다
const CORRIDOR := 17.0

@export var seed_value := 11

var track: Track
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var loop := PackedVector2Array()
var _samples := PackedVector3Array()


func _ready() -> void:
	track = get_parent() as Track
	track.rebuilt.connect(build)
	if track.length > 0.0:
		build()


func build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	rng.seed = seed_value
	noise.seed = seed_value
	noise.frequency = 0.012
	_samples.clear()
	loop.clear()
	var n := 120
	for i in n:
		var p := track.position_at(i * track.length / n)
		_samples.append(p)
		loop.append(Vector2(p.x, p.z))
	_decorate()


## 하위 클래스가 채운다
func _decorate() -> void:
	pass


func ground_height(_x: float, _z: float) -> float:
	return 0.0


## up = 면이 위를 보는 정도 (1 = 평지, 0 = 절벽)
func ground_color(_y: float, _up: float) -> Color:
	return Color.GREEN


# --- 노드 만들기 --------------------------------------------------------------

func mesh_node(mesh: Mesh, node_name: String, shadow := true) -> MeshInstance3D:
	return RoadBuilder.add_mesh(self, mesh, node_name, shadow)


func scatter(mesh: Mesh, spots: Array[Transform3D], node_name: String, shadow := true, tints := PackedColorArray()) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = MeshKit.multimesh(mesh, spots, tints)
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func pick(colors: Array[Color]) -> Color:
	return colors[rng.randi() % colors.size()]


# --- 지형 ------------------------------------------------------------------

func is_inside(x: float, z: float) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(x, z), loop)


## (도로까지의 수평 거리, 그 지점의 도로 높이)
func road_distance(x: float, z: float) -> Vector2:
	var at := track.closest_offset(Vector3(x, 8.0, z))
	var p := track.position_at(at)
	return Vector2(Vector2(x - p.x, z - p.z).length(), p.y)


## 도로 높이를 따라가되, 멀어질수록 여러 구간의 높이를 섞어 언덕이 끊기지 않게 한다
func road_base(x: float, z: float, near: Vector2) -> float:
	if near.x <= CORRIDOR:
		return near.y - 0.9
	var sum := 0.0
	var total := 0.0
	for p in _samples:
		var w := 1.0 / pow(Vector2(p.x - x, p.z - z).length_squared() + 40.0, 2.0)
		sum += p.y * w
		total += w
	return lerpf(near.y, sum / total, smoothstep(CORRIDOR, 40.0, near.x)) - 0.9


## 격자 지형을 만든다. 모든 꼭짓점이 hide_below 보다 낮은 칸은 그리지 않는다.
func build_terrain(margin := 95.0, hide_below := -INF) -> void:
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p in loop:
		lo = lo.min(p)
		hi = hi.max(p)
	lo -= Vector2.ONE * margin
	hi += Vector2.ONE * margin
	var nx := int((hi.x - lo.x) / CELL)
	var nz := int((hi.y - lo.y) / CELL)
	var grid := PackedVector3Array()
	for j in nz + 1:
		for i in nx + 1:
			var x := lo.x + i * CELL
			var z := lo.y + j * CELL
			if road_distance(x, z).x > CORRIDOR + 6.0:
				x += rng.randf_range(-1.7, 1.7)
				z += rng.randf_range(-1.7, 1.7)
			grid.append(Vector3(x, ground_height(x, z), z))
	var k := MeshKit.new()
	for j in nz:
		for i in nx:
			var a := grid[j * (nx + 1) + i]
			var b := grid[j * (nx + 1) + i + 1]
			var c := grid[(j + 1) * (nx + 1) + i]
			var d := grid[(j + 1) * (nx + 1) + i + 1]
			if maxf(maxf(a.y, b.y), maxf(c.y, d.y)) < hide_below:
				continue
			if (i + j) % 2 == 0:
				_ground_tri(k, a, b, c)
				_ground_tri(k, b, d, c)
			else:
				_ground_tri(k, a, b, d)
				_ground_tri(k, a, d, c)
	mesh_node(k.commit(), "Terrain")


func _ground_tri(k: MeshKit, a: Vector3, b: Vector3, c: Vector3) -> void:
	var up := absf((c - a).cross(b - a).normalized().y)
	k.tri(a, b, c, ground_color((a.y + b.y + c.y) / 3.0, up))


# --- 소품 자리 ----------------------------------------------------------------

## 길에서 min~max 떨어진 땅 위의 무작위 자리.
## outside_share = 바깥쪽 비율, reject(Vector3) 가 true 면 그 자리는 버린다.
func land_spots(count: int, min_distance: float, max_distance: float, min_scale: float, max_scale: float,
		sink := 0.4, outside_share := 0.28, reject := Callable()) -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	var outer := outer_side()
	var tries := 0
	while spots.size() < count and tries < count * 8:
		tries += 1
		var at := rng.randf() * track.length
		# 길 가까이를 더 빽빽하게 채운다
		var side := lerpf(min_distance, max_distance, pow(rng.randf(), 1.7)) * (outer if rng.randf() < outside_share else -outer)
		var p := track.point(at, side)
		if road_distance(p.x, p.z).x < min_distance - 0.5:
			continue
		p.y = ground_height(p.x, p.z)
		if reject.is_valid() and reject.call(p):
			continue
		var s := rng.randf_range(min_scale, max_scale)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s))
		spots.append(Transform3D(b, p - Vector3.UP * sink * s))
	return spots


## 트랙 고리의 바깥이 진행 방향의 오른쪽이면 1, 왼쪽이면 -1
func outer_side() -> float:
	var p := track.point(0.0, 20.0)
	return -1.0 if is_inside(p.x, p.z) else 1.0


## 갓길을 따라 촘촘히 뿌리는 풀·낙엽 자리
func shoulder_spots(count: int, from: float, to: float, min_scale: float, max_scale: float) -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for i in count:
		var at := rng.randf() * track.length
		if track.is_deck(at) or Track.in_zone(track.tunnels, at):
			continue
		var side := rng.randf_range(from, to) * (1.0 if rng.randf() < 0.5 else -1.0)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(min_scale, max_scale)), track.point(at, side)))
	return spots


## 커브 바깥쪽에 휘는 방향을 알려 주는 표지판
func build_signs(plate: Color, arrow: Color, post: Color, spacing := 17.0) -> void:
	var left: Array[Transform3D] = []
	var right: Array[Transform3D] = []
	var at := 30.0
	while at < track.length - 20.0:
		var c := track.curvature_at(at)
		if absf(c) > 0.012 and not Track.in_zone(track.tunnels, at) and not track.is_deck(at):
			var xf := Transform3D(Basis(Vector3.UP, track.yaw_at(at - 8.0)), track.point(at, -signf(c) * (track.wall_lateral + 1.2)))
			if c > 0.0:
				right.append(xf)
			else:
				left.append(xf)
			at += spacing
		else:
			at += 4.0
	scatter(_sign_mesh(-1.0, plate, arrow, post), left, "SignsLeft")
	scatter(_sign_mesh(1.0, plate, arrow, post), right, "SignsRight")


func _sign_mesh(dir: float, plate: Color, arrow: Color, post: Color) -> ArrayMesh:
	var k := MeshKit.new()
	k.box_at(Vector3(0, 0.9, 0.06), Vector3(0.14, 2.6, 0.14), post)
	k.box_at(Vector3(0, 2.3, 0), Vector3(1.7, 1.5, 0.08), plate)
	for i in 2:
		var x := (i - 0.5) * 0.62 * dir
		for v: float in [-1.0, 1.0]:
			var tip := Vector3(x + 0.26 * dir, 2.3, 0.075)
			var tail := Vector3(x - 0.2 * dir, 2.3 + v * 0.48, 0.075)
			k.box(Transform3D(Basis(Vector3.BACK, (tip - tail).angle_to(Vector3.RIGHT * dir) * -v * dir), (tip + tail) * 0.5),
				Vector3((tip - tail).length() + 0.08, 0.2, 0.05), arrow)
	return k.commit()


## 하늘에 둥글게 둘러 놓는 뭉게구름
func build_clouds(color: Color, glow: Color, count := 26, low := 120.0, high := 260.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.emission_enabled = true
	mat.emission = glow
	mat.emission_energy_multiplier = 0.45
	mat.disable_fog = true
	var k := MeshKit.new()
	for b: Array in [[0, 0, 0, 22, 8, 13], [17, -1, 3, 15, 6, 10], [-18, -1.5, -2, 14, 5, 9], [5, 4, -3, 13, 7, 9]]:
		k.blob(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), color, 5, 8, 0.1, int(b[3]), -0.35)
	var spots: Array[Transform3D] = []
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(420.0, 900.0)
		var s := rng.randf_range(0.9, 2.4)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.8, s)),
			Vector3(cos(a) * r, rng.randf_range(low, high), sin(a) * r)))
	scatter(k.commit(mat), spots, "Clouds", false)


## 트랙을 멀리서 둘러싸는 산
func build_far_mountains(mesh: Mesh, count: int, from: float, to: float, min_scale: float, max_scale: float, y := -4.0) -> void:
	var spots: Array[Transform3D] = []
	for i in count:
		var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / count
		var r := rng.randf_range(from, to)
		var s := rng.randf_range(min_scale, max_scale)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.25), s)), Vector3(cos(a) * r, y, sin(a) * r)))
	scatter(mesh, spots, "FarMountains", false)


## 출발선 위의 문
func build_arch(style: ArchBuilder.Style) -> void:
	var arch := ArchBuilder.build(track.wall_lateral + 1.4, style)
	arch.name = "StartArch"
	arch.transform = Transform3D(Basis(Vector3.UP, track.yaw_at(0.0)), track.position_at(0.0))
	add_child(arch)
