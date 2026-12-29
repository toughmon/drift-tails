class_name ItemKit
extends RefCounted
## 옛이야기 아이템의 모양: 도깨비방망이, 징, 부적, 박, 까치, 먹구름, 엽전. 게임 속 소품과 아이콘이 같은 모델을 쓴다.
## 앞 = +Z. 달릴 때 카메라가 카트 뒤에서 보기 때문이다.

const SHINE := Vector3(0.22, 0.34, 0.0) ## 그늘에서도 탁해지지 않는 금빛
const WOOD := Color("a85a2a")
const DARK_WOOD := Color("6e3519")
const RED := Color("d8352f")
const GOLD := Color("ffc23a")
const BRONZE := Color("eda238")
const PAPER := Color("ffd24a")
const RIND := Color("b9d46a")
const RIND_DARK := Color("7fae3c")
const PULP := Color("fff0c4")
const FEATHER := Color("20222e")
const WHITE := Color("f6f4ee")
const STORM := Color("6d7aa8")

static var _cache: Dictionary[StringName, ArrayMesh] = {}


static func _made(id: StringName, build: Callable) -> ArrayMesh:
	if not _cache.has(id):
		var k := ForgeKit.new()
		build.call(k)
		_cache[id] = k.soften(0.014).commit(KartModel.material())
	return _cache[id]


## 손잡이 끝이 원점, 위로 1.7m
static func club() -> ArrayMesh:
	return _made(&"club", func(k: ForgeKit) -> void:
		k.use(ForgeKit.MATTE).tower([[0.0, 0.09, 0.09], [0.55, 0.1, 0.1]], RED)
		for i in 4: # 손잡이에 감은 끈
			k.use(ForgeKit.CLOTH).tower([[0.08 + i * 0.12, 0.115, 0.115], [0.12 + i * 0.12, 0.115, 0.115]], RED.darkened(0.35))
		k.use(SHINE).tower([[-0.07, 0.09, 0.09], [-0.02, 0.15, 0.15], [0.03, 0.1, 0.1]], GOLD)
		k.tower([[0.54, 0.15, 0.15], [0.6, 0.2, 0.2], [0.68, 0.18, 0.18]], GOLD)
		k.use(ForgeKit.PAINT).tower([[0.62, 0.15, 0.15], [0.95, 0.25, 0.25], [1.42, 0.34, 0.34], [1.62, 0.31, 0.31], [1.72, 0.2, 0.2]], WOOD, Transform3D.IDENTITY, 0.5)
		for row in 3: # 쇠징
			var y := 0.92 + row * 0.27
			var r := 0.215 + row * 0.05
			for i in 6:
				var a := TAU * (i + 0.5 * (row % 2)) / 6.0
				var out := Vector3(sin(a), 0.0, cos(a))
				k.use(SHINE).rod(Vector3(0, y, 0) + out * r, Vector3(0, y, 0) + out * (r + 0.17), 0.075, 0.0, GOLD, 5)
		k.use(SHINE).rod(Vector3(0, 1.7, 0), Vector3(0, 1.88, 0), 0.085, 0.0, GOLD, 5))


## 붉은 틀에 매단 징. 바닥이 원점, 높이 1.7m
static func gong() -> ArrayMesh:
	return _made(&"gong", func(k: ForgeKit) -> void:
		var face := Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0, 0.86, 0))
		k.use(SHINE).lathe(face, PackedVector2Array([Vector2(-0.09, 0.0), Vector2(-0.09, 0.5), Vector2(-0.07, 0.62), Vector2(0.05, 0.64), Vector2(0.09, 0.57), Vector2(0.06, 0.5), Vector2(0.055, 0.24), Vector2(0.1, 0.16), Vector2(0.115, 0.0)]), BRONZE, 28)
		k.ring(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.86, 0.062)), 0.4, 0.018, GOLD.lightened(0.25), 28, 6)
		k.ring(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.86, 0.062)), 0.3, 0.012, BRONZE.darkened(0.35), 24, 6)
		for s: float in [-1.0, 1.0]:
			k.use(ForgeKit.PAINT).tower([[0.0, 0.07, 0.07], [1.62, 0.055, 0.055]], RED, ForgeKit.at(Vector3(s * 0.82, 0, 0)))
			k.plate(ForgeKit.at(Vector3(s * 0.82, 0.04, 0)), Vector3(0.24, 0.1, 0.5), 0.03, RED.darkened(0.3))
			k.use(ForgeKit.CLOTH).rod(Vector3(s * 0.34, 1.38, 0), Vector3(s * 0.42, 1.6, 0), 0.022, 0.022, WHITE, 5)
			k.use(SHINE).plate(ForgeKit.at(Vector3(s * 1.02, 1.66, 0), Vector3(0, 0, s * 24)), Vector3(0.12, 0.17, 0.15), 0.03, GOLD)
		k.use(ForgeKit.PAINT).plate(ForgeKit.at(Vector3(0, 1.62, 0)), Vector3(1.96, 0.13, 0.13), 0.035, RED))


## 징채: 손잡이 끝이 원점, 위로 0.9m
static func mallet() -> ArrayMesh:
	return _made(&"mallet", func(k: ForgeKit) -> void:
		k.use(ForgeKit.MATTE).rod(Vector3.ZERO, Vector3(0, 0.7, 0), 0.045, 0.045, DARK_WOOD, 6)
		k.use(ForgeKit.CLOTH).tower([[0.62, 0.1, 0.1], [0.68, 0.17, 0.17], [0.9, 0.17, 0.17], [0.96, 0.1, 0.1]], WHITE)
		k.tower([[0.72, 0.182, 0.182], [0.79, 0.182, 0.182]], RED))


## 노란 종이에 붉은 무늬를 그린 부적. 가운데가 원점, 높이 1.3m
static func talisman() -> ArrayMesh:
	return _made(&"talisman", func(k: ForgeKit) -> void:
		var flat := Transform3D.IDENTITY
		k.use(ForgeKit.MATTE).slab(flat, [Vector2(-0.34, -0.66), Vector2(0.34, -0.66), Vector2(0.34, 0.66), Vector2(-0.34, 0.66)], 0.035, 0.01, PAPER)
		for z: float in [-0.022, 0.022]:
			for bar: Array in [
				[0.0, 0.0, 0.055, 1.06], [0.0, 0.42, 0.42, 0.06], [-0.18, 0.33, 0.055, 0.22], [0.18, 0.33, 0.055, 0.22],
				[0.0, 0.2, 0.32, 0.055], [0.0, 0.06, 0.46, 0.06], [0.0, -0.24, 0.4, 0.055], [-0.2, -0.32, 0.055, 0.2], [0.2, -0.32, 0.055, 0.2],
			]:
				k.use(ForgeKit.MATTE).plate(ForgeKit.at(Vector3(bar[0], bar[1], z)), Vector3(bar[2], bar[3], 0.02), 0.004, RED)
			for s: float in [-1.0, 1.0]: # 비스듬히 뻗은 획
				k.plate(ForgeKit.at(Vector3(s * 0.13, -0.09, z), Vector3(0, 0, s * 40)), Vector3(0.24, 0.055, 0.02), 0.004, RED)
			for i in 3: # 맨 위 세 점
				k.ball(Vector3((i - 1) * 0.15, 0.56, z), Vector3(0.042, 0.042, 0.014), RED, Basis(), 6, 8))


## 골이 진 둥근 박. 반지름 1, 가운데가 원점, 꼭지가 +X (옆으로 누워 구른다)
static func gourd() -> ArrayMesh:
	return _made(&"gourd", func(k: ForgeKit) -> void:
		_rind(k, -1.0, 1.0)
		_stalk(k))


static func _stalk(k: ForgeKit) -> void:
	k.use(ForgeKit.MATTE).horn([Vector3(0.86, 0, 0), Vector3(1.12, 0.03, 0), Vector3(1.3, 0.16, 0.05)], [0.13, 0.075, 0.09], RIND_DARK.darkened(0.35), 6, 2)
	k.slab(ForgeKit.at(Vector3(1.0, 0.24, 0.1), Vector3(-20, 60, 20)), [Vector2(-0.05, -0.22), Vector2(0.2, -0.12), Vector2(0.26, 0.14), Vector2(0.0, 0.34), Vector2(-0.24, 0.12), Vector2(-0.18, -0.12)], 0.05, 0.015, RIND_DARK)


## 박을 반으로 가른 조각. side = 1 이면 꼭지 쪽
static func gourd_half(side: float) -> ArrayMesh:
	return _made(&"gourd_half%d" % int(side), func(k: ForgeKit) -> void:
		_rind(k, 0.0, side)
		if side > 0.0:
			_stalk(k)
		# 속살: 가장자리는 도톰하고 가운데가 움푹하다
		var turn := Transform3D(Basis.from_scale(Vector3(side, 1, 1)), Vector3.ZERO)
		k.use(ForgeKit.MATTE).lathe(turn, PackedVector2Array([Vector2(0.6, 0.0), Vector2(0.5, 0.45), Vector2(0.2, 0.76), Vector2(0.0, 0.84), Vector2(-0.01, 0.99)]), PULP, 16))


static func _rind(k: ForgeKit, from: float, to: float) -> void:
	var steps := 5 if from == 0.0 else 10
	var sides := 16
	k.use(ForgeKit.PAINT)
	for i in steps:
		var a0 := asin(lerpf(from, to, float(i) / steps))
		var a1 := asin(lerpf(from, to, float(i + 1) / steps))
		for s in sides:
			var color := RIND if s % 2 else RIND_DARK.lerp(RIND, 0.35)
			var p: Array[Vector3] = []
			for c: Vector2 in [Vector2(a0, s), Vector2(a0, s + 1), Vector2(a1, s + 1), Vector2(a1, s)]:
				var th := TAU * c.y / sides
				var rib := 1.0 if int(c.y) % 2 else 0.95
				p.append(Vector3(sin(c.x) * 0.9, cos(c.x) * cos(th) * rib, cos(c.x) * sin(th) * rib))
			k.quad_out(p[0], p[1], p[2], p[3], Vector3.ZERO, color)


## 네모 구멍이 뚫린 엽전. 반지름 0.3
static func coin() -> ArrayMesh:
	return _made(&"coin", func(k: ForgeKit) -> void:
		k.use(SHINE).lathe(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO), PackedVector2Array([Vector2(-0.03, 0.0), Vector2(-0.03, 0.24), Vector2(-0.045, 0.27), Vector2(-0.03, 0.3), Vector2(0.03, 0.3), Vector2(0.045, 0.27), Vector2(0.03, 0.24), Vector2(0.03, 0.0)]), GOLD, 18)
		k.use(ForgeKit.MATTE).plate(Transform3D.IDENTITY, Vector3(0.17, 0.17, 0.075), 0.005, DARK_WOOD))


## 까치. 앞 = -Z (날아가는 쪽). 날개 끝으로 갈수록 색의 투명도에 펄럭임을 담아 bird.gdshader 가 움직인다.
## still 이면 날개를 치켜든 채 멈춘 모습 (아이콘용)
static func magpie(still := false) -> ArrayMesh:
	var id := &"magpie_still" if still else &"magpie"
	if _cache.has(id):
		return _cache[id]
	var k := ForgeKit.new()
	k.use(ForgeKit.MATTE).horn([Vector3(0, 0.02, 0.42), Vector3(0, 0.0, 0.1), Vector3(0, 0.05, -0.28), Vector3(0, 0.14, -0.46)], [0.05, 0.19, 0.17, 0.1], FEATHER, 7, 2)
	k.ball(Vector3(0, 0.17, -0.5), Vector3(0.14, 0.13, 0.15), FEATHER, Basis(), 8, 12)
	k.ball(Vector3(0, -0.07, -0.08), Vector3(0.15, 0.14, 0.27), WHITE, Basis(), 8, 12) # 흰 배
	k.rod(Vector3(0, 0.155, -0.62), Vector3(0, 0.13, -0.82), 0.045, 0.0, Color("3a3d4c"), 5)
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.105, 0.2, -0.57), Vector3(0.034, 0.034, 0.034), WHITE, Basis(), 6, 8)
		k.ball(Vector3(s * 0.12, 0.203, -0.59), Vector3(0.02, 0.02, 0.02), Color.BLACK, Basis(), 4, 8)
	k.use(ForgeKit.PAINT).slab(ForgeKit.at(Vector3(0, 0.02, 0.78), Vector3(-90, 0, 0)), [Vector2(-0.06, 0.42), Vector2(0.06, 0.42), Vector2(0.13, -0.3), Vector2(0.0, -0.46), Vector2(-0.13, -0.3)], 0.035, 0.01, Color("4a9cec")) # 푸른 꼬리
	var wings := k.verts.size()
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s) * ForgeKit.at(Vector3(0.1, 0.07, -0.08), Vector3(-90, 0, 0))
		k.use(ForgeKit.MATTE).slab(m, [Vector2(0.0, 0.2), Vector2(0.42, 0.24), Vector2(0.46, -0.24), Vector2(0.0, -0.22)], 0.05, 0.015, WHITE)
		k.use(ForgeKit.PAINT).slab(m, [Vector2(0.4, 0.25), Vector2(0.72, 0.18), Vector2(1.02, -0.12), Vector2(0.92, -0.32), Vector2(0.44, -0.3)], 0.045, 0.012, Color("3a83d6"))
	for i in range(wings, k.verts.size()):
		var reach := clampf((absf(k.verts[i].x) - 0.1) / 0.95, 0.0, 1.0)
		if still:
			k.verts[i].y += pow(reach, 1.2) * 0.62
		else:
			k.colors[i].a = 1.0 - reach
	var mat := KartModel.material()
	if not still:
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/bird.gdshader")
	_cache[id] = k.commit(mat)
	return _cache[id]


## 심술 난 먹구름. 가운데가 원점, 폭 2.4m
static func cloud() -> ArrayMesh:
	return _made(&"cloud", func(k: ForgeKit) -> void:
		k.use(ForgeKit.CLOTH)
		for b: Array in [[-0.78, -0.1, 0.0, 0.42], [-0.32, 0.12, 0.0, 0.56], [0.28, 0.2, -0.02, 0.62], [0.8, -0.06, 0.0, 0.44], [0.0, -0.14, 0.12, 0.52], [-0.45, -0.18, 0.14, 0.4], [0.5, -0.16, 0.14, 0.42]]:
			var at := Vector3(b[0], b[1], b[2])
			k.blob(at, Vector3(b[3], b[3] * 0.86, b[3] * 0.8), STORM.lerp(Color("aab6dc"), clampf(at.y * 1.6 + 0.3, 0.0, 0.75)), 6, 10, 0.03, 5)
		for s: float in [-1.0, 1.0]: # 치켜뜬 눈과 눈썹
			var m := ForgeKit.at(Vector3(0.02, -0.02, 0.6)) * ForgeKit.side(s)
			k.use(ForgeKit.GLOW).slab(m * ForgeKit.at(Vector3(0.23, 0.02, 0.0), Vector3(0, 0, 14)), [Vector2(-0.12, -0.07), Vector2(0.0, -0.12), Vector2(0.13, -0.05), Vector2(0.13, 0.07), Vector2(-0.12, 0.03)], 0.06, 0.012, Color("ffe36a"))
			k.use(ForgeKit.MATTE).ball(m * Vector3(0.2, -0.02, 0.035), Vector3(0.042, 0.052, 0.02), Color("1b2036"), Basis(), 6, 8)
			k.slab(m * ForgeKit.at(Vector3(0.24, 0.14, 0.02), Vector3(0, 0, 22)), [Vector2(-0.18, -0.03), Vector2(0.18, -0.035), Vector2(0.18, 0.035), Vector2(-0.18, 0.02)], 0.08, 0.015, Color("2a3152"))
		k.horn([Vector3(-0.12, -0.27, 0.62), Vector3(0.02, -0.21, 0.65), Vector3(0.16, -0.27, 0.62)], [0.03, 0.035, 0.03], Color("2a3152"), 5, 3))


## 빗방울
static func drop() -> ArrayMesh:
	return _made(&"drop", func(k: ForgeKit) -> void:
		k.use(ForgeKit.GLOW).horn([Vector3(0, -0.12, 0), Vector3(0, -0.04, 0), Vector3(0, 0.2, 0)], [0.04, 0.085, 0.0], Color("6cc4ff"), 7, 2))
