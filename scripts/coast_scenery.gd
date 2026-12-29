@tool
class_name CoastScenery
extends TrackScenery
## 등대 해안의 배경. 트랙 안쪽(왼쪽)은 숲 언덕, 바깥쪽(오른쪽)은 절벽 아래 바다.

const SEA_FLOOR := -7.0
const GRASS: Array[Color] = [Color("78ab3c"), Color("6a9c34"), Color("88b848"), Color("5f9031")]
const ROCK: Array[Color] = [Color("c2aa86"), Color("ad9673"), Color("9d8b73"), Color("cdb794")]
const SAND := Color("ecd9a4")

@export var lighthouse_offset := 560.0
@export var lighthouse_distance := 46.0

var _lighthouse := Vector3.ZERO


func _decorate() -> void:
	var lp := track.point(lighthouse_offset, lighthouse_distance)
	_lighthouse = Vector3(lp.x, 14.0, lp.z)
	build_terrain(95.0, SEA_FLOOR + 0.1)
	_build_sea()
	_build_trees()
	_build_rocks()
	scatter(PropKit.grass_tuft(Color("8fd052"), Color("79b941")), shoulder_spots(1500, 10.4, 13.0, 0.6, 1.15), "GrassTufts", false)
	build_signs(Color("2f6fc0"), Color("ffd84a"), Color("757c86"))
	build_clouds(Color.WHITE, Color("cfe3f5"))
	_build_islands()
	mesh_node(_lighthouse_mesh(), "Lighthouse").position = Vector3(_lighthouse.x, ground_height(_lighthouse.x, _lighthouse.z) - 0.3, _lighthouse.z)
	build_arch(ArchBuilder.Style.COAST)


func ground_height(x: float, z: float) -> float:
	var near := road_distance(x, z)
	var d := near.x
	var base := road_base(x, z, near)
	var bumps := noise.get_noise_2d(x, z) * 0.5 + 0.5
	if is_inside(x, z):
		return base + smoothstep(CORRIDOR + 1.0, 75.0, d) * (7.0 + 22.0 * bumps)
	var cliff := 18.5 + bumps * 15.0
	var h := lerpf(base, SEA_FLOOR, smoothstep(cliff, cliff + 10.0, d))
	var land := 1.0 - smoothstep(20.0, 33.0, _from_lighthouse(x, z))
	return maxf(h, lerpf(SEA_FLOOR, _lighthouse.y, land)) if d > CORRIDOR else h


func ground_color(y: float, up: float) -> Color:
	if y < 1.2 and up > 0.6:
		return SAND
	return pick(ROCK) if up < 0.7 else pick(GRASS)


func _from_lighthouse(x: float, z: float) -> float:
	return Vector2(x - _lighthouse.x, z - _lighthouse.z).length()


func _build_sea() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2600, 2600)
	plane.subdivide_width = 150
	plane.subdivide_depth = 150
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sea.gdshader")
	plane.material = mat
	mesh_node(plane, "Sea", false)


func _build_trees() -> void:
	var taken := func(p: Vector3) -> bool: return p.y < 2.0 or _from_lighthouse(p.x, p.z) < 13.0
	var greens: Array[Color] = [Color("2f6b3c"), Color("35773f"), Color("3d8445"), Color("48924b")]
	scatter(PropKit.pine(greens, Color("7a5230")), land_spots(330, 20.0, 95.0, 0.85, 1.7, 0.4, 0.28, taken), "Pines")
	scatter(PropKit.bush(Color("4f9a35"), Color("5cab3d")), land_spots(170, 17.0, 60.0, 0.7, 1.5, 0.1, 0.28, taken), "Bushes")


func _build_rocks() -> void:
	var taken := func(p: Vector3) -> bool: return p.y < 2.0 or _from_lighthouse(p.x, p.z) < 13.0
	scatter(PropKit.rock(Color("a89c8c"), Color("95897b")), land_spots(90, 18.0, 80.0, 0.7, 2.1, 0.3, 0.28, taken), "Rocks")

	# 바다 위로 솟은 뾰족 바위
	var stack := MeshKit.new()
	stack.blob(Vector3(0, 2, 0), Vector3(5, 13, 4.5), Color("b39d7d"), 6, 7, 0.2, 9, -0.4)
	stack.blob(Vector3(4.5, 0, 2), Vector3(3.2, 6, 3), Color("a18c6f"), 5, 6, 0.2, 10, -0.4)
	var spots: Array[Transform3D] = []
	while spots.size() < 16:
		var p := track.point(rng.randf() * track.length, rng.randf_range(75.0, 150.0))
		if road_distance(p.x, p.z).x < 70.0 or is_inside(p.x, p.z) or _from_lighthouse(p.x, p.z) < 45.0:
			continue
		p.y = -1.0
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.3)), p))
	scatter(stack.commit(), spots, "SeaStacks", false)


func _build_islands() -> void:
	var k := MeshKit.new()
	k.blob(Vector3.ZERO, Vector3(120, 34, 60), Color("8fae8a"), 6, 9, 0.18, 21, -0.1)
	k.blob(Vector3(90, 0, 20), Vector3(80, 22, 45), Color("9cba92"), 5, 8, 0.18, 22, -0.1)
	build_far_mountains(k.commit(), 7, 850.0, 1050.0, 0.7, 1.4, -2.0)


func _lighthouse_mesh() -> ArrayMesh:
	var k := MeshKit.new()
	var white := Color("f6f2ea")
	var red := Color("d8402f")
	k.cone(Vector3(0, -2, 0), Vector3(0, 1.0, 0), 7.5, 7.0, 10, Color("9d968a"))
	var bands: Array = [[1.0, 7.0, 3.6, 3.25, white], [7.0, 12.0, 3.25, 2.95, red], [12.0, 17.5, 2.95, 2.6, white], [17.5, 21.5, 2.6, 2.4, red], [21.5, 24.0, 2.4, 2.25, white]]
	for b: Array in bands:
		k.cone(Vector3(0, b[0], 0), Vector3(0, b[1], 0), b[2], b[3], 12, b[4])
	k.cone(Vector3(0, 24.0, 0), Vector3(0, 24.6, 0), 3.4, 3.4, 12, Color("454a55"))
	for i in 12:
		var a := TAU * i / 12.0
		k.box_at(Vector3(cos(a) * 3.2, 25.2, sin(a) * 3.2), Vector3(0.12, 1.2, 0.12), Color("454a55"))
	k.torus(Transform3D(Basis(), Vector3(0, 25.8, 0)), 3.2, 0.09, Color("454a55"), 12, 4)
	k.cone(Vector3(0, 24.6, 0), Vector3(0, 27.4, 0), 1.7, 1.7, 10, Color("ffe9a0"))
	k.cone(Vector3(0, 27.4, 0), Vector3(0, 30.2, 0), 2.5, 0.0, 10, red)
	k.blob(Vector3(0, 30.3, 0), Vector3.ONE * 0.35, Color("454a55"), 4, 6)
	PropKit.add_house(k, Transform3D(Basis(), Vector3(5.6, 0.8, 0)), Vector3(6, 3.6, 5), white, red, Color("8a5a34"), Color("8fc6e8"))
	return k.commit()
