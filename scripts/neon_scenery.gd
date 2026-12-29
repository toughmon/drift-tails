@tool
class_name NeonScenery
extends TrackScenery
## 네온 고가의 배경: 저녁 도시 위를 지나는 고가도로. 창문 불빛, 네온 간판, 대관람차와 네온 탑.

const WALLS: Array[Color] = [Color("5a4a96"), Color("6a4f9e"), Color("4a4a92"), Color("7a539c"), Color("50609f")]
const CYAN := Color("35ecff")
const PINK := Color("ff58d8")
const YELLOW := Color("ffe25a")
const GREEN := Color("6dffb0")
const NEONS: Array[Color] = [CYAN, PINK, YELLOW, GREEN]
const ROAD_ROOM := 23.0

@export var wheel_at := Vector2(172, -8)
@export var tower_at := Vector2(-182, 4)

var _blocks: Array[Rect2] = []


func _decorate() -> void:
	_blocks.clear()
	_build_ground()
	var spots: Array[Transform3D] = []
	var glow := MeshKit.new()
	var panel := MeshKit.new()
	_place_sign_towers(spots, glow, panel)
	_place_city(spots)
	_place_skyline(spots)
	_build_buildings(spots)
	mesh_node(panel.commit(), "SignPanels")
	mesh_node(glow.commit(MeshKit.glow_material()), "NeonSigns", false)
	_build_palms()
	_build_wheel()
	_build_tower()
	_build_stars()
	build_signs(Color("2b2350"), CYAN, Color("4a4470"), 15.0)
	build_arch(ArchBuilder.Style.NEON)


func ground_height(_x: float, _z: float) -> float:
	return 0.0


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2400, 2400)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/city_ground.gdshader")
	plane.material = mat
	mesh_node(plane, "Ground", false)


# --- 건물 ------------------------------------------------------------------

## 도로와 다른 건물에서 충분히 떨어진 자리인지
func _is_free(x: float, z: float, half: float, room := ROAD_ROOM) -> bool:
	if road_distance(x, z).x < room + half:
		return false
	for landmark: Vector2 in [wheel_at, tower_at]:
		if landmark.distance_to(Vector2(x, z)) < 40.0 + half:
			return false
	var rect := Rect2(x - half, z - half, half * 2.0, half * 2.0)
	for b in _blocks:
		if b.intersects(rect):
			return false
	return true


func _add_building(spots: Array[Transform3D], x: float, z: float, size: Vector3, yaw: float) -> void:
	var half := maxf(size.x, size.z) * 0.5
	_blocks.append(Rect2(x - half, z - half, half * 2.0, half * 2.0))
	spots.append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), Vector3(x, size.y * 0.5 - 0.5, z)))


## 길가를 따라 네온 간판을 단 건물을 번갈아 세운다
func _place_sign_towers(spots: Array[Transform3D], glow: MeshKit, panel: MeshKit) -> void:
	var at := 34.0
	var i := 0
	while at < track.length - 20.0:
		var side := 1.0 if i % 2 == 0 else -1.0
		var width := rng.randf_range(13.0, 18.0)
		var center := track.point(at, side * (ROAD_ROOM + width * 0.5 + 2.0))
		if _is_free(center.x, center.z, width * 0.5):
			var road_y := track.position_at(at).y
			var top := road_y + rng.randf_range(15.0, 26.0)
			var yaw := track.yaw_at(at)
			_add_building(spots, center.x, center.z, Vector3(width, top, width), yaw)
			# 도로를 보는 면에 간판. 간판의 앞(+Z)이 도로 쪽, 달려오는 차 쪽으로 살짝 튼다.
			var face := Transform3D(Basis(Vector3.UP, yaw - side * PI * 0.5 + side * 0.0), center)
			face.origin = track.point(at, side * (ROAD_ROOM + 1.2), rng.randf_range(6.5, 9.5))
			_neon_sign(glow, panel, face, i, NEONS[i % NEONS.size()])
			i += 1
			at += 40.0
		else:
			at += 9.0


func _place_city(spots: Array[Transform3D]) -> void:
	for i in range(-9, 10):
		for j in range(-7, 8):
			var x := i * 40.0 + rng.randf_range(-7.0, 7.0)
			var z := j * 40.0 + rng.randf_range(-7.0, 7.0)
			var w := rng.randf_range(14.0, 22.0)
			var room := road_distance(x, z).x
			if not _is_free(x, z, w * 0.75):
				continue
			var tall := rng.randf_range(12.0, 24.0) if is_inside(x, z) or room < 45.0 else rng.randf_range(26.0, 62.0)
			_add_building(spots, x, z, Vector3(w, tall, w * rng.randf_range(0.75, 1.2)), rng.randf_range(-0.15, 0.15))


func _place_skyline(spots: Array[Transform3D]) -> void:
	for i in 120:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / 120.0
		var r := rng.randf_range(430.0, 640.0)
		var w := rng.randf_range(20.0, 36.0)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(w, rng.randf_range(45.0, 135.0), w)), Vector3(cos(a) * r, 0, sin(a) * r)))


func _build_buildings(spots: Array[Transform3D]) -> void:
	var box := BoxMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/building.gdshader")
	mat.set_shader_parameter(&"grain", Surfaces.GRAIN)
	mat.set_shader_parameter(&"detail", Surfaces.DETAIL)
	box.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = box
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		mm.set_instance_color(i, pick(WALLS))
		mm.set_instance_custom_data(i, Color(rng.randf(), [0.0, 0.5, 1.0][rng.randi() % 3], 0, 0))
	var node := MultiMeshInstance3D.new()
	node.name = "Buildings"
	node.multimesh = mm
	add_child(node)


# --- 네온 간판 ----------------------------------------------------------------

## 단순한 도형 간판. 글자는 쓰지 않는다. xf 의 +Z 가 보는 쪽.
func _neon_sign(glow: MeshKit, panel: MeshKit, xf: Transform3D, kind: int, color: Color) -> void:
	panel.box(xf, Vector3(8.6, 8.6, 0.5), Color("2a2150"))
	var second := NEONS[(NEONS.find(color) + 1) % NEONS.size()]
	var z := 0.42
	match kind % 7:
		0:
			_neon_polygon(glow, xf, 3, 3.3, color, PI * 0.5, z)
			_neon_polygon(glow, xf, 3, 1.7, second, PI * 0.5, z)
		1:
			_neon_polygon(glow, xf, 20, 3.2, color, 0.0, z)
			_neon_polygon(glow, xf, 20, 1.7, second, 0.0, z)
		2:
			_neon_star(glow, xf, 3.5, 1.5, color, z)
		3:
			_neon_polygon(glow, xf, 6, 3.3, color, 0.0, z)
			for i in 3:
				_neon_line(glow, xf, Vector2(-1.4, -1.2 + i * 1.2), Vector2(1.4, -1.2 + i * 1.2), second, z)
		4:
			_neon_heart(glow, xf, 3.1, color, z)
		5: # 음표
			_neon_line(glow, xf, Vector2(-1.6, -1.9), Vector2(-1.6, 2.3), color, z)
			_neon_line(glow, xf, Vector2(-1.6, 2.3), Vector2(1.8, 2.9), color, z)
			_neon_line(glow, xf, Vector2(1.8, 2.9), Vector2(1.8, -1.3), color, z)
			for p: Vector2 in [Vector2(-2.3, -2.0), Vector2(1.1, -1.4)]:
				glow.blob(xf * Vector3(p.x, p.y, z), Vector3(0.85, 0.65, 0.2), second, 5, 10, 0.0, 1, -1.0, xf.basis)
		6: # 웃는 얼굴
			_neon_polygon(glow, xf, 20, 3.2, color, 0.0, z)
			for s: float in [-1.0, 1.0]:
				_neon_line(glow, xf, Vector2(s * 1.1, 0.6), Vector2(s * 1.1, 1.4), second, z)
			var last := Vector2(-1.7, -0.6)
			for i in range(1, 7):
				var a := lerpf(-1.05, 1.05, i / 6.0)
				var p := Vector2(sin(a) * 1.96, 0.38 - cos(a) * 1.96)
				_neon_line(glow, xf, last, p, second, z)
				last = p


func _neon_line(glow: MeshKit, xf: Transform3D, a: Vector2, b: Vector2, color: Color, z: float) -> void:
	var mid := (a + b) * 0.5
	var line := xf * Transform3D(Basis(Vector3.BACK, (b - a).angle()), Vector3(mid.x, mid.y, z))
	glow.box(line, Vector3((b - a).length() + 0.26, 0.28, 0.22), color)


func _neon_polygon(glow: MeshKit, xf: Transform3D, sides: int, radius: float, color: Color, spin: float, z: float) -> void:
	for i in sides:
		var a := TAU * i / sides + spin
		var b := TAU * (i + 1) / sides + spin
		_neon_line(glow, xf, Vector2(cos(a), sin(a)) * radius, Vector2(cos(b), sin(b)) * radius, color, z)


func _neon_star(glow: MeshKit, xf: Transform3D, outer: float, inner: float, color: Color, z: float) -> void:
	for i in 10:
		var a := TAU * i / 10.0 + PI * 0.5
		var b := TAU * (i + 1) / 10.0 + PI * 0.5
		var ra := outer if i % 2 == 0 else inner
		var rb := inner if i % 2 == 0 else outer
		_neon_line(glow, xf, Vector2(cos(a), sin(a)) * ra, Vector2(cos(b), sin(b)) * rb, color, z)


func _neon_heart(glow: MeshKit, xf: Transform3D, size: float, color: Color, z: float) -> void:
	var last := Vector2.INF
	for i in 21:
		var t := TAU * i / 20.0
		var p := Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 16.0 * size
		if last != Vector2.INF:
			_neon_line(glow, xf, last, p, color, z)
		last = p


# --- 볼거리 ------------------------------------------------------------------

func _build_palms() -> void:
	var k := MeshKit.new().use_kind(Surfaces.Kind.BARK)
	var trunk := Color("7d6a88")
	for i in 5:
		k.cone(Vector3(sin(i * 0.25) * 0.5, i * 1.9 - 0.3, 0), Vector3(sin((i + 1) * 0.25) * 0.5, (i + 1) * 1.9, 0), 0.42 - i * 0.04, 0.34 - i * 0.04, 8, trunk.lightened(0.05 * (i % 2)))
	var top := Vector3(sin(1.25) * 0.5, 9.4, 0)
	k.use_kind(Surfaces.Kind.LEAF)
	for i in 15:
		_palm_leaf(k, top, TAU * i / 15.0 + 0.2 * (i % 3), 3.9 - 0.35 * (i % 3), 0.9 - 0.75 * (i % 3), Color("2f9a7a") if i % 2 else Color("3bb086"))
	var spots: Array[Transform3D] = []
	var tries := 0
	while spots.size() < 70 and tries < 900:
		tries += 1
		var at := rng.randf() * track.length
		var side := rng.randf_range(16.5, 21.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var p := track.point(at, side)
		if road_distance(p.x, p.z).x < 16.0 or p.y > 15.0:
			continue
		var s := rng.randf_range(0.95, 1.15) * (p.y + 1.6) / 9.5
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.05, s, 1.05)), Vector3(p.x, 0, p.z)))
	scatter(k.commit(Surfaces.foliage()), spots, "Palms", true, varied(spots.size()))


## 야자 잎 한 줄기. 휜 줄기 양옆으로 가느다란 잎이 갈라진다.
func _palm_leaf(k: MeshKit, top: Vector3, angle: float, length: float, rise: float, color: Color) -> void:
	var out := Vector3(cos(angle), 0, sin(angle))
	var side := Vector3(-out.z, 0, out.x)
	var steps := 9
	for s in steps:
		var t0 := float(s) / steps
		var t1 := float(s + 1) / steps
		var p0 := top + out * length * t0 + Vector3.UP * (rise * sin(PI * t0 * 0.8) * 1.2 - 2.1 * t0 * t0)
		var p1 := top + out * length * t1 + Vector3.UP * (rise * sin(PI * t1 * 0.8) * 1.2 - 2.1 * t1 * t1)
		var wide := 0.95 * sin(PI * clampf(t0 * 0.85 + 0.15, 0.0, 1.0)) + 0.08
		var sway := 0.12 * t0
		for e: float in [-1.0, 1.0]:
			var tip := p1 + side * e * wide + out * 0.35 + Vector3.DOWN * wide * 0.45
			var n := (Vector3.UP + side * e * 0.5 + out * 0.2).normalized()
			k.soft_tri([p0, p1, tip], [Vector3.UP, Vector3.UP, n], [color.darkened(0.2), color, color.lightened(0.12)],
				[Vector2(sway, 0.4), Vector2(sway + 0.02, 0.6), Vector2(sway + 0.04, 1.0)])


## 천천히 도는 대관람차
func _build_wheel() -> void:
	var root := Node3D.new()
	root.name = "FerrisWheel"
	root.position = Vector3(wheel_at.x, 0, wheel_at.y)
	add_child(root)
	var stand := MeshKit.new().use_kind(Surfaces.Kind.METAL)
	for z: float in [-4.0, 4.0]:
		for s: float in [-1.0, 1.0]:
			stand.cone(Vector3(s * 15.0, 0, z * 1.6), Vector3(0, 42, z), 1.1, 0.7, 6, Color("5b5290"))
	stand.box_at(Vector3(0, 1.0, 0), Vector3(38, 2, 18), Color("4a427c"))
	RoadBuilder.add_mesh(root, stand.commit(), "Stand")
	var spin := Spinner.new()
	spin.name = "Wheel"
	spin.position = Vector3(0, 42, 0)
	root.add_child(spin)
	var rim := MeshKit.new().use_kind(Surfaces.Kind.METAL)
	var glow := MeshKit.new()
	var upright := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	for z: float in [-2.6, 2.6]:
		glow.torus(upright.translated(Vector3(0, 0, z)), 32.0, 0.42, CYAN if z < 0 else PINK, 40, 4)
		glow.torus(upright.translated(Vector3(0, 0, z)), 17.0, 0.28, YELLOW, 28, 4)
	var cabins := 12
	for i in cabins:
		var a := TAU * i / cabins
		var d := Vector3(cos(a), sin(a), 0)
		rim.box(Transform3D(Basis(Vector3.BACK, a), d * 16.0), Vector3(32.0, 0.35, 0.35), Color("8a80c8"))
		glow.blob(d * 32.0, Vector3(1.9, 1.9, 1.9), NEONS[i % NEONS.size()], 5, 8)
	RoadBuilder.add_mesh(spin, rim.commit(), "Spokes", false)
	RoadBuilder.add_mesh(spin, glow.commit(MeshKit.glow_material()), "Lights", false)


## 고리가 둘린 네온 탑
func _build_tower() -> void:
	var k := MeshKit.new()
	var glow := MeshKit.new()
	k.cone(Vector3.ZERO, Vector3(0, 56, 0), 7.0, 2.4, 8, Color("5b4f98"))
	k.blob(Vector3(0, 60, 0), Vector3(9, 4.4, 9), Color("6d5fb0"), 6, 12)
	k.cone(Vector3(0, 63, 0), Vector3(0, 84, 0), 1.0, 0.2, 6, Color("8a80c8"))
	glow.torus(Transform3D(Basis(), Vector3(0, 60, 0)), 9.4, 0.4, PINK, 28, 4)
	glow.torus(Transform3D(Basis(), Vector3(0, 57.6, 0)), 7.6, 0.3, CYAN, 28, 4)
	for i in 5:
		glow.torus(Transform3D(Basis(), Vector3(0, 9.0 + i * 9.0, 0)), 6.6 - i * 0.75, 0.24, NEONS[i % NEONS.size()], 20, 4)
	glow.blob(Vector3(0, 85, 0), Vector3.ONE * 1.1, YELLOW, 5, 8)
	mesh_node(k.commit(), "Tower").position = Vector3(tower_at.x, 0, tower_at.y)
	mesh_node(glow.commit(MeshKit.glow_material()), "TowerLights", false).position = Vector3(tower_at.x, 0, tower_at.y)


## 초저녁 하늘의 별과 초승달
func _build_stars() -> void:
	var mat := MeshKit.glow_material().duplicate() as StandardMaterial3D
	mat.disable_fog = true
	var k := MeshKit.new()
	for i in 160:
		var a := rng.randf() * TAU
		var tilt := rng.randf_range(0.28, 1.35)
		var p := Vector3(cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt)) * 1500.0
		k.blob(p, Vector3.ONE * rng.randf_range(1.8, 4.2), Color("fff6dc"), 2, 4)
	var moon := Vector3(-0.55, 0.42, -0.72).normalized() * 1400.0
	var face := Basis.looking_at(-moon)
	var steps := 14
	for i in steps:
		# 초승달: 바깥 원호와 안쪽 원호 사이를 채운다
		var a0 := lerpf(-1.9, 1.9, float(i) / steps)
		var a1 := lerpf(-1.9, 1.9, float(i + 1) / steps)
		var pts: Array[Vector3] = []
		for v: Array in [[a0, 1.0], [a1, 1.0], [a1, 0.0], [a0, 0.0]]:
			var a: float = v[0]
			var outer := Vector2(cos(a), sin(a)) * 78.0
			var inner := Vector2(cos(a) * 60.0 - 24.0 * cos(a * 0.8), sin(a) * 78.0)
			var q := outer if v[1] == 1.0 else inner
			pts.append(moon + face * Vector3(q.x, q.y, 0))
		k.quad_out(pts[0], pts[1], pts[2], pts[3], moon * 1.2, Color("fff0c2"))
	mesh_node(k.commit(mat), "Stars", false)
