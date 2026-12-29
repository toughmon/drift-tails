class_name MenuStage
extends Node3D
## 메뉴 뒤에 보이는 3D 무대: 달밤, 궁궐 문 앞 출발선. 레이서 8명이 진을 짜고 서 있고,
## 레이서를 고를 때는 한 명만 앞으로 나와 천천히 몸을 돌린다.

## 앞에서부터 서는 자리. 맨 앞은 지금 고른 레이서. (카메라가 +Z 를 보므로 +X 가 화면 왼쪽)
const PLACES: Array[Vector3] = [
	Vector3(0, 0, -1.6), Vector3(2.75, 0, 1.0), Vector3(-2.75, 0, 1.0), Vector3(5.3, 0, 4.4),
	Vector3(-5.3, 0, 4.4), Vector3(0, 0, 4.6), Vector3(2.9, 0, 8.4), Vector3(-2.9, 0, 8.4),
]
const SHOW_AT := Vector3(0, 0, -1.6)
const WISPS := 9
const ROAD := 8.4 ## 도로 반폭

var _spots: Array[Node3D] = []
var _goal := Transform3D.IDENTITY
var _focus := -1
var _time := 0.0
var _ring: MeshInstance3D
var _wisps: Array[MeshInstance3D] = []

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	Quality.apply(self)
	_build_ground()
	_build_night()
	for racer in Game.RACERS:
		var spot := Node3D.new()
		add_child(spot)
		var model := KartModel.new()
		model.racer = racer
		spot.add_child(model)
		_spots.append(spot)
	_ring = _add(ArrayMesh.new(), "Ring", false)
	_ring.position = SHOW_AT
	show_all()
	camera.transform = _goal


## 다 같이 보이는 자리. 왼쪽은 제목과 버튼이 쓴다.
func show_all() -> void:
	_focus = -1
	var leader := maxi(Game.RACERS.find_custom(func(r: RacerData) -> bool: return r.id == Game.racer_id), 0)
	for i in _spots.size():
		var place := PLACES[posmod(i - leader, _spots.size())]
		_spots[i].position = place
		_spots[i].rotation.y = -0.05 * signf(place.x)
		_spots[i].visible = true
	_light_ring(Game.RACERS[leader].glow_color)
	_goal = _look(Vector3(4.9, 3.2, -11.6), Vector3(4.55, 2.35, 2.0))


## 카드가 화면을 채우는 동안에는 빈 출발선만
func show_none() -> void:
	show_all()
	_ring.visible = false
	for spot in _spots:
		spot.visible = false


## 한 명에게 다가가기. 왼쪽 판을 피해 화면 오른쪽에 크게 보인다.
func show_racer(index: int) -> void:
	_focus = index
	for i in _spots.size():
		_spots[i].visible = i == index
	_spots[index].position = SHOW_AT
	_light_ring(Game.RACERS[index].glow_color)
	_goal = _look(Vector3(2.0, 1.95, -8.0), Vector3(2.35, 1.12, 0))
	_drop(_spots[index])


func _look(eye: Vector3, target: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(target - eye), eye)


## 위에서 쿵 내려앉는다
func _drop(spot: Node3D) -> void:
	spot.position.y = 0.7
	create_tween().tween_property(spot, "position:y", 0.0, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	camera.transform = camera.transform.interpolate_with(_goal, 1.0 - exp(-5.0 * delta))
	for i in _spots.size():
		if not _spots[i].visible:
			continue
		var model: KartModel = _spots[i].get_child(0)
		var chosen := i == _focus
		if chosen:
			_spots[i].rotation.y = -0.5 + sin(_time * 0.55) * 0.42
		model.animate(delta, 9.0 if chosen else 0.0, sin(_time * 1.3 + i * 0.9) * (0.6 if chosen else 0.25), false)
	_ring.rotation.y = _time * 0.5
	for i in _wisps.size():
		var home: Vector3 = _wisps[i].get_meta(&"home")
		_wisps[i].position = home + Vector3(sin(_time * 0.5 + i) * 0.7, sin(_time * 1.1 + i * 1.7) * 0.35, cos(_time * 0.4 + i * 2.0) * 0.5)
		_wisps[i].rotation.y = sin(_time * 0.9 + i) * 0.6


func _add(mesh: Mesh, node_name: String, shadow := true) -> MeshInstance3D:
	var mi := RoadBuilder.add_mesh(self, mesh, node_name, shadow)
	mi.material_override = KartModel.material()
	return mi


## 레이서 발밑의 빛나는 고리
func _light_ring(color: Color) -> void:
	_ring.visible = true
	var k := ForgeKit.new()
	k.use(ForgeKit.GLOW).ring(Transform3D(Basis(), Vector3(0, 0.03, 0)), 2.55, 0.035, color, 56, 4)
	for i in 24:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / 24.0), Vector3.ZERO)
		k.plate(turn * ForgeKit.at(Vector3(0, 0.025, 2.78)), Vector3(0.34 if i % 6 else 0.62, 0.02, 0.06 if i % 6 else 0.16), 0.004, color)
	_ring.mesh = k.commit()


# --- 달밤의 무대 --------------------------------------------------------------

func _build_ground() -> void:
	var stone := MeshKit.new().use_kind(Surfaces.Kind.CONCRETE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	# 박석을 깐 마당: 줄마다 어긋난 넓은 돌
	for row in 36:
		var z := -16.0 + row * 2.4
		for c in 26:
			var x := -39.0 + c * 3.0 + (1.5 if row % 2 else 0.0)
			if absf(x + 1.5) < ROAD:
				continue
			var h := rng.randf_range(0.0, 0.03)
			stone.box(Transform3D(Basis(), Vector3(x + 1.5, h - 0.1, z + 1.2)), Vector3(2.92, 0.2, 2.32), Color("3a4068").lerp(Color("4b5282"), rng.randf()))
	stone.box(Transform3D(Basis(), Vector3(0, -0.56, 60)), Vector3(320, 1.0, 180), Color("232746"))
	stone.kind = Surfaces.Kind.PAINT
	for i in 28: # 연석
		for s: float in [-1.0, 1.0]:
			stone.box(Transform3D(Basis(), Vector3(s * ROAD, 0.04, -14.4 + i * 3.2)), Vector3(0.62, 0.12, 3.18), Color("c9302f") if i % 2 else Color("e9e6f2"))
	RoadBuilder.add_mesh(self, stone.commit(), "Yard")
	# 성문까지 뻗은 젖은 도로. 하늘과 등불이 비친다.
	var tar := MeshKit.new()
	_tar(tar, Rect2(-ROAD, -16.0, ROAD * 2.0, 90.0), 0.0, Color("3a3d58"))
	tar.kind = Surfaces.Kind.LINE
	for row in 3:
		for c in 28:
			_tar(tar, Rect2(-ROAD + c * 0.6, -5.6 + row * 0.6, 0.6, 0.6), 0.006, Color("e9e6f2") if (row + c) % 2 else Color("191a28"))
	var look := TrackTheme.new()
	look.asphalt = Color("3a3d58")
	look.skirt = Color("4b5282")
	look.wet = true
	var wet := Surfaces.road(look, ROAD)
	wet.set_shader_parameter(&"strength", 0.1)
	RoadBuilder.add_mesh(self, tar.commit(wet), "Road", false)
	var k := ForgeKit.new().use(ForgeKit.GLOW)
	for s: float in [-1.0, 1.0]: # 길을 따라 흐르는 빛줄기
		k.plate(ForgeKit.at(Vector3(s * (ROAD - 0.6), 0.015, 20.0)), Vector3(0.09, 0.02, 72.0), 0.004, Color("35c8ff"))
	_add(k.commit(), "Lines", false)


static func _tar(k: MeshKit, r: Rect2, y: float, color: Color) -> void:
	var p := r.position
	var q := r.end
	k.quad_uv(Vector3(p.x, y, q.y), Vector3(p.x, y, p.y), Vector3(q.x, y, p.y), Vector3(q.x, y, q.y), color,
		Vector2(p.x, q.y), Vector2(p.x, p.y), Vector2(q.x, p.y), Vector2(q.x, q.y))


func _build_night() -> void:
	var k := ForgeKit.new()
	HanokKit.gate(k, ForgeKit.at(Vector3(0, 0, 50)))
	for s: float in [-1.0, 1.0]:
		for i in 8:
			HanokKit.lantern(k, ForgeKit.at(Vector3(s * (ROAD + 1.9), 0, -3.0 + i * 5.8), Vector3(0, 0.0 if s < 0.0 else 180.0, 0)), 4.3)
		# 성문에서 양옆으로 이어지는 담
		k.use(ForgeKit.MATTE).plate(ForgeKit.at(Vector3(s * 32.0, 2.0, 51)), Vector3(36, 4.0, 1.4), 0.1, HanokKit.STONE.darkened(0.4))
		HanokKit.roof(k, ForgeKit.at(Vector3(s * 32.0, 4.0, 51)), 18.4, 1.7, 1.2, 0.35)
	_add(k.soften(0.02).commit(), "Palace")
	var far := ForgeKit.new()
	HanokKit.moon(far, Vector3(-138, 92, 380), 42.0)
	HanokKit.ridge(far, 330, 420, 34, 92, Color("5a4c96"), 3)
	HanokKit.ridge(far, 260, 340, 18, 62, Color("44407f"), 8)
	HanokKit.ridge(far, 180, 260, 6, 36, Color("302f63"), 15)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 170: # 별
		var p := Vector3(rng.randf_range(-1.0, 1.0) * 420.0, rng.randf_range(80.0, 330.0), 400.0)
		if p.distance_to(Vector3(-138, 92, 400)) > 60.0:
			far.use(ForgeKit.GLOW).ball(p, Vector3.ONE * rng.randf_range(0.35, 1.1), Color("dfe6ff"), Basis(), 2, 4)
	_add(far.commit(), "Sky", false)
	var greens: Array[Color] = [Color("1c3a4a"), Color("204453"), Color("26505c"), Color("2c5b63")]
	var pines: Array[Transform3D] = []
	for i in 52:
		var side := 1.0 if i % 2 else -1.0
		var p := Vector3(side * rng.randf_range(17.0, 46.0), 0, rng.randf_range(4.0, 46.0) if i < 30 else rng.randf_range(56.0, 80.0))
		pines.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.9)), p))
	var node := MultiMeshInstance3D.new()
	node.multimesh = MeshKit.multimesh(PropKit.pine(greens, Color("3b2a35")), pines)
	add_child(node)
	for i in WISPS:
		var wisp := _add(HanokKit.wisp(Color("35c8ff")), "Wisp%d" % i, false)
		var side := 1.0 if i % 2 else -1.0
		wisp.set_meta(&"home", Vector3(side * rng.randf_range(5.5, 13.0), rng.randf_range(2.2, 5.2), rng.randf_range(3.0, 19.0)))
		wisp.scale = Vector3.ONE * rng.randf_range(0.45, 0.85)
		_wisps.append(wisp)
