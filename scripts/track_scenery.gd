@tool
class_name TrackScenery
extends Node3D
## 트랙 배경의 공통 도구. 트랙마다 이 클래스를 이어받아 _decorate 와 ground_height 를 채운다.
## 배경은 도로가 다시 만들어질 때마다 함께 다시 만들어진다.

const CELL := 3.5
## 중심선에서 이 거리까지는 땅이 도로를 따라간다
const CORRIDOR := 17.0
## 풀을 나눠 심는 칸의 한 변 (m)
const PATCH := 90.0

@export var seed_value := 11

var track: Track
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var loop := PackedVector2Array()
var _samples := PackedVector3Array()
# 만들어 둔 땅의 높이표
var _land := PackedVector3Array()
var _land_from := Vector2.ZERO
var _land_wide := 0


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
	_land.clear()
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


# --- 노드 만들기 --------------------------------------------------------------

func mesh_node(mesh: Mesh, node_name: String, shadow := true) -> MeshInstance3D:
	return RoadBuilder.add_mesh(self, mesh, node_name, shadow)


func scatter(mesh: Mesh, spots: Array[Transform3D], node_name: String, shadow := true, tints := PackedColorArray()) -> void:
	if Quality.rich or not shadow:
		_scatter_node(mesh, spots, node_name, shadow, tints)
	else: # 약한 그래픽에서는 그릴 양을 줄이는 쪽이 이득이다
		_scatter_patches(mesh, spots, node_name, shadow, tints)


func _scatter_node(mesh: Mesh, spots: Array[Transform3D], node_name: String, shadow: bool, tints: PackedColorArray) -> MultiMeshInstance3D:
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
## 풀과 바위의 경계는 셰이더가 픽셀마다 나누므로 여기서는 높낮이만 정한다.
func build_terrain(look: Material, margin := 95.0, hide_below := -INF) -> void:
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p in loop:
		lo = lo.min(p)
		hi = hi.max(p)
	lo -= Vector2.ONE * margin
	hi += Vector2.ONE * margin
	var nx := int((hi.x - lo.x) / CELL)
	var nz := int((hi.y - lo.y) / CELL)
	var wide := nx + 1
	# 점마다 길까지의 거리를 재느라 오래 걸린다. 줄 단위로 나눠 여러 스레드가 함께 잰다.
	var rows: Array[PackedVector3Array] = []
	rows.resize(nz + 1)
	var measure := func(j: int) -> void:
		var row := PackedVector3Array()
		var z := lo.y + j * CELL
		for i in wide:
			var x := lo.x + i * CELL
			row.append(Vector3(x, ground_height(x, z), z))
		rows[j] = row
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(measure, nz + 1, -1, true))
	var grid := PackedVector3Array()
	for row in rows:
		grid.append_array(row)
	_land = grid
	_land_from = lo
	_land_wide = wide
	var normals := PackedVector3Array()
	for j in nz + 1:
		for i in wide:
			var at := j * wide + i
			var west := grid[at - 1 if i > 0 else at]
			var east := grid[at + 1 if i < nx else at]
			var north := grid[at - wide if j > 0 else at]
			var south := grid[at + wide if j < nz else at]
			normals.append(((south - north).cross(east - west)).normalized())
	var indices := PackedInt32Array()
	for j in nz:
		for i in nx:
			var a := j * wide + i
			var b := a + 1
			var c := a + wide
			var d := c + 1
			if maxf(maxf(grid[a].y, grid[b].y), maxf(grid[c].y, grid[d].y)) < hide_below:
				continue
			# 덜 꺾이는 쪽으로 대각선을 긋는다
			if absf(grid[a].y - grid[d].y) < absf(grid[b].y - grid[c].y):
				indices.append_array([a, b, d, a, d, c])
			else:
				indices.append_array([a, b, c, b, d, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = grid
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, look)
	mesh_node(mesh, "Terrain")


## 만들어 둔 땅에서 읽은 높이. 바로 재는 것보다 훨씬 빠르고, 보이는 땅과 꼭 맞는다.
func land_height(x: float, z: float) -> float:
	var u := (x - _land_from.x) / CELL
	var v := (z - _land_from.y) / CELL
	var i := int(u)
	var j := int(v)
	if _land.is_empty() or u < 0.0 or v < 0.0 or i >= _land_wide - 1 or (j + 1) * _land_wide + i + 1 >= _land.size():
		return ground_height(x, z)
	var at := j * _land_wide + i
	return lerpf(lerpf(_land[at].y, _land[at + 1].y, u - i), lerpf(_land[at + _land_wide].y, _land[at + _land_wide + 1].y, u - i), v - j)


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
		p.y = land_height(p.x, p.z)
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
	k.use_kind(Surfaces.Kind.METAL)
	for x: float in [-0.5, 0.5]:
		k.box_at(Vector3(x, 0.9, -0.09), Vector3(0.1, 2.9, 0.1), post)
	for y: float in [1.95, 2.65]:
		k.box_at(Vector3(0, y, -0.055), Vector3(1.3, 0.09, 0.05), post)
	k.use_kind(Surfaces.Kind.PAINT)
	k.box_at(Vector3(0, 2.3, 0), Vector3(1.78, 1.58, 0.05), arrow)
	k.box_at(Vector3(0, 2.3, 0.01), Vector3(1.68, 1.48, 0.07), plate)
	for i in 2:
		var x := (i - 0.5) * 0.62 * dir
		for v: float in [-1.0, 1.0]:
			var tip := Vector3(x + 0.26 * dir, 2.3, 0.075)
			var tail := Vector3(x - 0.2 * dir, 2.3 + v * 0.48, 0.075)
			k.box(Transform3D(Basis(Vector3.BACK, (tip - tail).angle_to(Vector3.RIGHT * dir) * -v * dir), (tip + tail) * 0.5),
				Vector3((tip - tail).length() + 0.08, 0.2, 0.05), arrow)
	return k.commit()


## 나무를 심는다. 길에서 가까운 나무는 잎을 촘촘히, 먼 나무는 성기게 만든다. make(촘촘히) 가 메시를 돌려준다.
func plant(make: Callable, spots: Array[Transform3D], node_name: String, spread := 0.16) -> void:
	var near: Array[Transform3D] = []
	var far: Array[Transform3D] = []
	for xf in spots:
		var close := Quality.rich and road_distance(xf.origin.x, xf.origin.z).x < 46.0
		(near if close else far).append(xf)
	if not near.is_empty():
		scatter(make.call(true), near, node_name, true, varied(near.size(), spread))
	if not far.is_empty():
		scatter(make.call(false), far, node_name + "Far", true, varied(far.size(), spread))


## 같은 나무라도 밝기와 색이 조금씩 다르게
func varied(count: int, spread := 0.16) -> PackedColorArray:
	var out := PackedColorArray()
	for i in count:
		var v := rng.randf_range(1.0 - spread, 1.0)
		out.append(Color(v, clampf(v + rng.randf_range(-0.05, 0.05), 0.0, 1.0), v * rng.randf_range(0.88, 1.0)))
	return out


## 갓길의 풀처럼 자잘하고 많은 것. 바둑판으로 나눠 멀리 있는 칸은 그리지 않는다.
func scatter_along(mesh: Mesh, spots: Array[Transform3D], node_name: String, colors := PackedColorArray(), reach := 150.0) -> void:
	for node in _scatter_patches(mesh, spots, node_name, false, colors):
		node.visibility_range_end = reach
		node.visibility_range_end_margin = 10.0


## 바둑판 한 칸마다 따로 심는다. 화면 밖에 있는 칸은 통째로 건너뛴다.
func _scatter_patches(mesh: Mesh, spots: Array[Transform3D], node_name: String, shadow: bool, colors: PackedColorArray) -> Array[MultiMeshInstance3D]:
	var patches: Dictionary[Vector2i, Array] = {}
	for i in spots.size():
		var key := Vector2i((Vector2(spots[i].origin.x, spots[i].origin.z) / PATCH).floor())
		if not patches.has(key):
			patches[key] = []
		patches[key].append(i)
	var nodes: Array[MultiMeshInstance3D] = []
	for key in patches:
		var own: Array[Transform3D] = []
		var shades := PackedColorArray()
		for i: int in patches[key]:
			own.append(spots[i])
			if not colors.is_empty():
				shades.append(colors[i])
		nodes.append(_scatter_node(mesh, own, "%s_%d_%d" % [node_name, key.x, key.y], shadow, shades))
	return nodes


## 가장 가까운 길까지의 거리 (어림값)
func _road_gap(at: Vector2) -> float:
	var best := INF
	for p in _samples:
		best = minf(best, Vector2(p.x, p.z).distance_squared_to(at))
	return sqrt(best)


## 트랙을 멀리서 둘러싸는 산
func build_far_mountains(mesh: Mesh, count: int, from: float, to: float, min_scale: float, max_scale: float, y := -4.0) -> void:
	var spots: Array[Transform3D] = []
	var box := mesh.get_aabb()
	var width := Vector2(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)).length()
	for i in count:
		var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / count
		var r := rng.randf_range(from, to)
		var s := rng.randf_range(min_scale, max_scale)
		# 산자락이 길을 덮지 않을 때까지 뒤로 물린다
		while _road_gap(Vector2(cos(a), sin(a)) * r) < width * s + 30.0:
			r += 15.0
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.25), s)), Vector3(cos(a) * r, y, sin(a) * r)))
	scatter(mesh, spots, "FarMountains", false)


## 출발선 위의 문
func build_arch(style: ArchBuilder.Style) -> void:
	var arch := ArchBuilder.build(track.wall_lateral + 1.4, style)
	arch.name = "StartArch"
	arch.transform = Transform3D(Basis(Vector3.UP, track.yaw_at(0.0)), track.position_at(0.0))
	add_child(arch)
