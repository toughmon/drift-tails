@tool
class_name CoastScenery
extends TrackScenery
## 등대 해안의 배경. 트랙 안쪽(왼쪽)은 숲 언덕, 바깥쪽(오른쪽)은 절벽 아래 바다.

const SEA_FLOOR := -7.0
## 풀 셋, 절벽 둘
const LAND: Array[Color] = [Color("74a83a"), Color("5b8f30"), Color("9cc04e"), Color("c4ad8a"), Color("94836d")]
const SAND := Color("ecd9a4")

@export var lighthouse_offset := 560.0
@export var lighthouse_distance := 46.0

var _lighthouse := Vector3.ZERO


func _decorate() -> void:
	var lp := track.point(lighthouse_offset, lighthouse_distance)
	_lighthouse = Vector3(lp.x, 14.0, lp.z)
	build_terrain(Surfaces.ground(TrackTheme.Ground.GRASS, LAND, SAND, 1.4), 95.0, SEA_FLOOR + 0.1)
	_build_sea()
	_build_trees()
	_build_rocks()
	_build_meadow()
	build_signs(Color("2f6fc0"), Color("ffd84a"), Color("757c86"))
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


func _from_lighthouse(x: float, z: float) -> float:
	return Vector2(x - _lighthouse.x, z - _lighthouse.z).length()


func _build_sea() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2600, 2600)
	plane.subdivide_width = 200
	plane.subdivide_depth = 200
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sea.gdshader")
	mat.set_shader_parameter(&"grain", Surfaces.GRAIN)
	plane.material = mat
	mesh_node(plane, "Sea", false).sorting_offset = -2000.0 # 다른 반투명한 것들보다 먼저 그린다


func _build_trees() -> void:
	var taken := func(p: Vector3) -> bool: return p.y < 2.0 or _from_lighthouse(p.x, p.z) < 13.0
	var greens: Array[Color] = [Color("2f6b3c"), Color("35773f"), Color("3d8445"), Color("48924b")]
	var pines := land_spots(330, 20.0, 95.0, 0.85, 1.7, 0.4, 0.28, taken)
	plant(func(fine: bool) -> Mesh: return PropKit.pine(greens, Color("7a5a42"), Color.TRANSPARENT, fine), pines, "Pines")
	var bushes := land_spots(170, 17.0, 60.0, 0.7, 1.5, 0.1, 0.28, taken)
	scatter(PropKit.bush(Color("4f9a35"), Color("63ad3f")), bushes, "Bushes", true, varied(bushes.size()))


## 갓길과 난간 너머의 풀, 사이사이 들꽃
func _build_meadow() -> void:
	var thick := 1.0 if Quality.rich else 0.4
	var dry := func(p: Vector3) -> bool: return p.y < 2.0
	var grass := shoulder_spots(int(4200 * thick), 10.2, 13.2, 0.55, 1.1)
	grass.append_array(land_spots(int(5200 * thick), 16.0, 42.0, 0.7, 1.5, 0.05, 0.3, dry))
	scatter_along(PropKit.grass_tuft(Color("6fae3a"), Color("93c653")), grass, "Grass", varied(grass.size(), 0.22))
	var blooms := shoulder_spots(int(420 * thick), 10.6, 13.0, 0.7, 1.05)
	blooms.append_array(land_spots(int(700 * thick), 16.0, 38.0, 0.8, 1.3, 0.05, 0.3, dry))
	var petals := PackedColorArray()
	for i in blooms.size():
		petals.append(pick([Color("ffffff"), Color("ffe26a"), Color("ff9ec4"), Color("c9b2ff")] as Array[Color]))
	scatter_along(PropKit.flowers(Color("8ac060")), blooms, "Flowers", petals, 90.0)


func _build_rocks() -> void:
	var taken := func(p: Vector3) -> bool: return p.y < 2.0 or _from_lighthouse(p.x, p.z) < 13.0
	scatter(PropKit.rock(Color("a89c8c"), Color("95897b")), land_spots(90, 18.0, 80.0, 0.7, 2.1, 0.3, 0.28, taken), "Rocks")

	# 바다 위로 솟은 뾰족 바위
	var stack := MeshKit.new()
	PropKit.boulder(stack, Vector3(0, 2, 0), Vector3(5.6, 14, 5.0), Color("b39d7d"), 9, Color("7fa548"), Surfaces.Kind.ROCK, 12, 16, 24)
	PropKit.boulder(stack, Vector3(5.0, 0, 2.2), Vector3(3.6, 6.6, 3.4), Color("a18c6f"), 10, Color("7fa548"), Surfaces.Kind.ROCK, 10, 14, 20)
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
	PropKit.boulder(k, Vector3.ZERO, Vector3(130, 40, 66), Color("8d9a80"), 21, Color("86a878"), Surfaces.Kind.PAINT, 14, 26, 34)
	PropKit.boulder(k, Vector3(95, 0, 20), Vector3(88, 26, 50), Color("98a589"), 22, Color("90b080"), Surfaces.Kind.PAINT, 12, 22, 28)
	build_far_mountains(k.commit(), 7, 850.0, 1050.0, 0.7, 1.4, -2.0)


func _lighthouse_mesh() -> ArrayMesh:
	var k := SoftKit.new()
	var white := Color("f3efe6")
	var red := Color("cf3b2b")
	var iron := Color("454a55")
	var up := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO) # lathe 의 축(x)을 위로 세운다
	k.kind = Surfaces.Kind.CONCRETE
	k.lathe(up, PackedVector2Array([Vector2(-2, 0.01), Vector2(-2, 7.6), Vector2(0.8, 7.2), Vector2(1.0, 7.0), Vector2(1.0, 0.01)]), Color("9d968a"), 32)
	var bands: Array = [[1.0, 7.0, 3.6, 3.25, white], [7.0, 12.0, 3.25, 2.95, red], [12.0, 17.5, 2.95, 2.6, white], [17.5, 21.5, 2.6, 2.4, red], [21.5, 24.0, 2.4, 2.25, white]]
	for b: Array in bands:
		k.lathe(up, PackedVector2Array([Vector2(b[0], b[2]), Vector2(b[1], b[3])]), b[4], 40)
	k.kind = Surfaces.Kind.METAL
	k.lathe(up, PackedVector2Array([Vector2(23.6, 2.3), Vector2(24.1, 3.4), Vector2(24.5, 3.5), Vector2(24.6, 0.01)]), iron, 40)
	for i in 24:
		var a := TAU * i / 24.0
		k.box_at(Vector3(cos(a) * 3.3, 25.2, sin(a) * 3.3), Vector3(0.07, 1.2, 0.07), iron)
	for y: float in [25.0, 25.4, 25.8]:
		k.ring(Transform3D(Basis(), Vector3(0, y, 0)), 3.3, 0.05, iron, 40, 6)
	for i in 10: # 등실의 창살
		var a := TAU * i / 10.0
		k.box_at(Vector3(cos(a) * 1.72, 26.0, sin(a) * 1.72), Vector3(0.09, 2.8, 0.09), iron)
	k.kind = Surfaces.Kind.GLASS
	k.lathe(up, PackedVector2Array([Vector2(24.6, 1.68), Vector2(27.4, 1.68)]), Color("ffe9a0"), 30)
	k.kind = Surfaces.Kind.METAL
	k.lathe(up, PackedVector2Array([Vector2(27.3, 0.01), Vector2(27.3, 2.5), Vector2(27.6, 2.45), Vector2(29.0, 1.3), Vector2(30.2, 0.12)]), red, 32)
	k.ball(Vector3(0, 30.4, 0), Vector3.ONE * 0.36, iron)
	k.box_at(Vector3(0, 31.4, 0), Vector3(0.07, 1.8, 0.07), iron)
	# 도로 쪽으로 난 작은 창
	for w: Array in [[4.2, 3.42], [9.4, 3.1], [14.6, 2.78], [19.4, 2.5]]:
		for turn in 4:
			var spin := Transform3D(Basis(Vector3.UP, turn * PI * 0.5 + w[0] * 0.13), Vector3.ZERO)
			PropKit._window(k, spin * Transform3D(Basis(), Vector3(0, w[0], -w[1])), Color("4d6f88"), Color("d9d2c4"))
	k.kind = Surfaces.Kind.PAINT
	PropKit.add_house(k, Transform3D(Basis(), Vector3(6.4, 0.8, 0)), Vector3(6, 3.6, 5), white, Color("b5402f"), Color("8a5a34"), Color("8fc6e8"))
	return k.commit()
