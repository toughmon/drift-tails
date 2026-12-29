@tool
class_name MachineKit
extends RefCounted
## 설화 레이서들이 타는 머신. 뼈대와 바퀴만 같은 틀을 쓰고 차체는 여덟 대가 모두 다르다.
## 앞 = -Z, 바닥 = y 0. 배기구 끝은 z 1.7 근처 (부스트 불꽃이 나오는 자리).

const EDGE := 0.017 ## 모서리를 둥글리는 폭 (m)
const FRONT_WHEEL := Vector3(0.86, 0.33, -0.96)
const REAR_WHEEL := Vector3(0.9, 0.42, 0.88)
const FRONT_SIZE := Vector2(0.33, 0.3) ## 반지름, 폭
const REAR_SIZE := Vector2(0.42, 0.42)
const TIRE := Color("1b1c22")
const FRAME := Color("22242d")
const STEEL := Color("9aa0ae")
const IVORY := Color("f0e6cf")


static func body(racer: RacerData) -> ArrayMesh:
	var k := ForgeKit.new()
	_frame(k, racer)
	match racer.id:
		&"gumiho":
			_gumiho(k, racer)
		&"reaper":
			_reaper(k, racer)
		&"haetae":
			_haetae(k, racer)
		&"imugi":
			_imugi(k, racer)
		&"crow":
			_crow(k, racer)
		&"bulgasari":
			_bulgasari(k, racer)
		&"tiger":
			_tiger(k, racer)
		_:
			_dokkaebi(k, racer)
	return k.soften(EDGE).commit()


# --- 바퀴 ------------------------------------------------------------------

## 두꺼운 타이어, 날개 달린 휠, 빛나는 테
static func wheel(racer: RacerData, size: Vector2) -> ArrayMesh:
	var k := ForgeKit.new()
	var r := size.x
	var h := size.y * 0.5
	k.use(ForgeKit.MATTE)
	for band: Array in [[-1.0, -0.36], [-0.3, 0.3], [0.36, 1.0]]: # 홈이 파인 접지면
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(h * band[0], r * 0.7), Vector2(h * band[0], r * (0.94 if band[0] < -0.9 else 0.99)), Vector2(h * lerpf(band[0], band[1], 0.12), r), Vector2(h * lerpf(band[0], band[1], 0.88), r), Vector2(h * band[1], r * (0.94 if band[1] > 0.9 else 0.99)), Vector2(h * band[1], r * 0.7)]), TIRE, 28)
	k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(-h * 0.98, r * 0.93), Vector2(h * 0.98, r * 0.93)]), TIRE.darkened(0.3), 28)
	var blades := 5 if racer.id in [&"dokkaebi", &"bulgasari", &"haetae"] else 7
	for s: float in [-1.0, 1.0]:
		k.use(ForgeKit.MATTE).lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(s * h * 0.62, 0.0), Vector2(s * h * 0.62, r * 0.7)]), Color("0e0f13"), 24)
		k.use(ForgeKit.STEEL).ring(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * h * 0.96, 0, 0)), r * 0.69, r * 0.045, racer.kart_color, 28, 6)
		k.use(ForgeKit.GLOW).ring(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * h * 0.99, 0, 0)), r * 0.6, r * 0.026, racer.glow_color, 28, 5)
		for i in blades:
			var turn := Transform3D(Basis(Vector3.RIGHT, TAU * i / blades), Vector3(s * h * 0.84, 0, 0)) * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
			k.use(ForgeKit.STEEL).slab(turn, [Vector2(-r * 0.07, r * 0.1), Vector2(r * 0.1, r * 0.1), Vector2(r * 0.2, r * 0.58), Vector2(r * 0.02, r * 0.6)], 0.05, 0.014, STEEL if racer.id != &"crow" else racer.trim_color)
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(s * h * 1.08, 0.0), Vector2(s * h * 1.02, r * 0.16), Vector2(s * h * 0.8, r * 0.2)]) if s > 0.0 else PackedVector2Array([Vector2(s * h * 0.8, r * 0.2), Vector2(s * h * 1.02, r * 0.16), Vector2(s * h * 1.08, 0.0)]), racer.trim_color, 12)
	return k.soften(EDGE).commit()


# --- 뼈대 ------------------------------------------------------------------

static func _frame(k: ForgeKit, r: RacerData) -> void:
	var flat := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.2, 0)) # 외곽선의 y 가 앞뒤(z)
	var half := [Vector2(0.3, -1.6), Vector2(0.46, -1.35), Vector2(0.42, -0.55), Vector2(0.74, -0.42), Vector2(0.78, 0.36), Vector2(0.52, 0.56), Vector2(0.5, 1.42), Vector2(0.36, 1.5)]
	var outline: Array[Vector2] = []
	outline.assign(half)
	for i in range(half.size() - 1, -1, -1):
		outline.append(half[i] * Vector2(-1, 1))
	k.use(ForgeKit.MATTE).slab(flat, outline, 0.12, 0.03, FRAME)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		# 차체 밑으로 흘러나오는 빛
		k.use(ForgeKit.GLOW).plate(m * ForgeKit.at(Vector3(0.79, 0.19, -0.03)), Vector3(0.025, 0.035, 0.66), 0.008, r.glow_color)
		# 앞바퀴를 잡는 팔
		for z: float in [-0.12, 0.12]:
			k.use(ForgeKit.STEEL).rod(Vector3(0.3, 0.36, -0.96 + z * 1.6), Vector3(0.74, 0.34, -0.96 + z * 0.4), 0.03, 0.026, STEEL.darkened(0.35), 6, m)
		k.rod(Vector3(0.36, 0.54, -0.86), Vector3(0.68, 0.38, -0.94), 0.05, 0.042, r.trim_color, 8, m) # 완충기
		k.rod(Vector3(0.3, 0.42, 0.88), Vector3(0.72, 0.42, 0.88), 0.07, 0.06, FRAME.lightened(0.1), 8, m)
	# 뒤 디퓨저
	for i in 5:
		k.use(ForgeKit.MATTE).plate(ForgeKit.at(Vector3((i - 2) * 0.17, 0.2, 1.48), Vector3(-24, 0, 0)), Vector3(0.025, 0.16, 0.3), 0.008, FRAME.lightened(0.05))
	# 등받이가 얇은 경주용 의자
	k.use(ForgeKit.MATTE).slab(ForgeKit.at(Vector3(0, 0.78, 0.47), Vector3(12, 0, 0)), [Vector2(-0.27, -0.38), Vector2(0.27, -0.38), Vector2(0.33, 0.02), Vector2(0.2, 0.34), Vector2(-0.2, 0.34), Vector2(-0.33, 0.02)], 0.13, 0.04, FRAME, r.trim_color.darkened(0.3))
	k.plate(ForgeKit.at(Vector3(0, 0.38, 0.12)), Vector3(0.6, 0.18, 0.66), 0.05, FRAME)
	# 요크 핸들
	k.rod(Vector3(0, 0.6, -0.56), Vector3(0, 0.92, -0.33), 0.04, 0.032, FRAME.lightened(0.15), 6)
	k.slab(ForgeKit.at(Vector3(0, 0.95, -0.33), Vector3(-32, 0, 0)), [Vector2(-0.2, -0.09), Vector2(-0.1, -0.045), Vector2(0.1, -0.045), Vector2(0.2, -0.09), Vector2(0.24, -0.04), Vector2(0.22, 0.1), Vector2(0.15, 0.1), Vector2(0.12, 0.045), Vector2(-0.12, 0.045), Vector2(-0.15, 0.1), Vector2(-0.22, 0.1), Vector2(-0.24, -0.04)], 0.045, 0.012, FRAME.lightened(0.1))
	k.use(ForgeKit.GLOW).plate(ForgeKit.at(Vector3(0, 0.955, -0.312), Vector3(-32, 0, 0)), Vector3(0.12, 0.05, 0.05), 0.01, r.glow_color)


## 나란히 놓인 배기구
static func _pipes(k: ForgeKit, spots: Array, radius: float, glow: Color, metal := STEEL) -> void:
	for p: Vector3 in spots:
		var xf := Transform3D(Basis(Vector3.UP, -PI / 2) * Basis(Vector3.BACK, 0.1), p)
		k.use(ForgeKit.STEEL).lathe(xf, PackedVector2Array([Vector2(-0.34, radius * 0.7), Vector2(-0.02, radius * 0.86), Vector2(0.06, radius * 1.12), Vector2(0.14, radius * 1.12), Vector2(0.14, radius * 0.84), Vector2(0.04, radius * 0.7)]), metal, 14)
		k.use(ForgeKit.GLOW).lathe(xf, PackedVector2Array([Vector2(0.045, radius * 0.78), Vector2(0.05, 0.0)]), glow, 14)


## 뒷날개. outline 은 오른쪽 절반의 [바깥, 앞뒤] 점들
static func _wing(k: ForgeKit, center: Vector3, half: Array, pitch: float, color: Color, edge: Color) -> void:
	var outline: Array[Vector2] = []
	outline.assign(half)
	for i in range(half.size() - 1, -1, -1):
		outline.append(half[i] * Vector2(-1, 1))
	k.use(ForgeKit.PAINT).slab(Transform3D(Basis(Vector3.RIGHT, PI / 2 + deg_to_rad(pitch)), center), outline, 0.06, 0.02, color, edge)


## 앞으로 쏘아보는 전조등
static func _lamp(k: ForgeKit, position: Vector3, degrees: Vector3, outline: Array, glow: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var xf := ForgeKit.side(s) * ForgeKit.at(position, degrees)
		var rim: Array[Vector2] = []
		for p: Vector2 in outline:
			rim.append(p * 1.25)
		k.use(ForgeKit.MATTE).slab(xf, rim, 0.05, 0.012, Color("0e0f13"))
		k.use(ForgeKit.GLOW).slab(xf * ForgeKit.at(Vector3(0, 0, -0.014)), outline, 0.05, 0.01, glow)


# --- 여덟 머신 ---------------------------------------------------------------

## 도깨비: 귀면 그릴이 이를 드러낸 묵직한 핫로드
static func _dokkaebi(k: ForgeKit, r: RacerData) -> void:
	var c := r.kart_color
	k.use(ForgeKit.PAINT).cowl([
		[-0.42, 0.34, 0.24, 0.42, 0.5, 0.26, 0.72], [-0.9, 0.36, 0.22, 0.44, 0.48, 0.27, 0.7],
		[-1.42, 0.36, 0.2, 0.44, 0.44, 0.26, 0.62], [-1.62, 0.32, 0.22, 0.4, 0.42, 0.24, 0.55],
	], c)
	# 보닛의 흡기구와 줄
	k.use(ForgeKit.STEEL).cowl([[-0.62, 0.13, 0.66, 0.15, 0.78, 0.1, 0.84], [-1.02, 0.13, 0.66, 0.16, 0.8, 0.11, 0.87], [-1.1, 0.12, 0.68, 0.14, 0.78, 0.1, 0.83]], FRAME.lightened(0.1))
	k.use(ForgeKit.GLOW).plate(ForgeKit.at(Vector3(0, 0.77, -1.1)), Vector3(0.2, 0.08, 0.03), 0.01, r.glow_color)
	# 이빨 그릴
	k.use(ForgeKit.MATTE).slab(ForgeKit.at(Vector3(0, 0.36, -1.63)), [Vector2(-0.34, 0.1), Vector2(-0.3, -0.13), Vector2(0.3, -0.13), Vector2(0.34, 0.1), Vector2(0.16, 0.15), Vector2(-0.16, 0.15)], 0.08, 0.015, Color("120a0c"))
	for i in 7:
		var x := (i - 3) * 0.088
		k.use(ForgeKit.STEEL).rod(Vector3(x, 0.48 - absf(i - 3) * 0.012, -1.69), Vector3(x, 0.34, -1.71), 0.042, 0.0, IVORY, 4)
		if i < 6:
			k.rod(Vector3(x + 0.044, 0.23, -1.69), Vector3(x + 0.044, 0.35, -1.71), 0.036, 0.0, IVORY, 4)
	_lamp(k, Vector3(0.27, 0.56, -1.61), Vector3(24, -12, 0), [Vector2(-0.1, -0.03), Vector2(0.06, -0.035), Vector2(0.12, 0.055), Vector2(-0.02, 0.025)], r.glow_color)
	k.use(ForgeKit.GOLD)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		k.use(ForgeKit.GOLD).slab(m * ForgeKit.at(Vector3(0.26, 0.655, -1.59), Vector3(30, -10, 0)), [Vector2(-0.2, -0.045), Vector2(0.06, 0.0), Vector2(0.2, 0.12), Vector2(0.14, 0.14), Vector2(-0.02, 0.06), Vector2(-0.2, 0.02)], 0.09, 0.025, r.trim_color) # 눈썹
		k.use(ForgeKit.STEEL).horn([Vector3(0.4, 0.38, -1.5), Vector3(0.64, 0.4, -1.72), Vector3(0.66, 0.62, -1.9)], [0.075, 0.06, 0.0], IVORY, 6, 3, m) # 범퍼 뿔
		# 앞바퀴 덮개와 못
		k.use(ForgeKit.PAINT).arch(FRONT_WHEEL * Vector3(s, 1, 1), 0.39, 0.075, -1.0, 1.0, 0.18, c, 4)
		k.arch(REAR_WHEEL * Vector3(s, 1, 1), 0.5, 0.1, -1.2, 1.0, 0.25, c, 5)
		for i in 3:
			var a := -0.55 + i * 0.5
			var out := Vector3(0, cos(a), sin(a))
			k.use(ForgeKit.STEEL).rod(REAR_WHEEL * Vector3(s, 1, 1) + out * 0.58, REAR_WHEEL * Vector3(s, 1, 1) + out * 0.8, 0.06, 0.0, IVORY, 5)
		# 옆구리와 옆으로 뿜는 배기관
		k.use(ForgeKit.PAINT).cowl([[-0.44, 0.13, 0.22, 0.17, 0.42, 0.1, 0.56], [0.2, 0.17, 0.22, 0.22, 0.46, 0.13, 0.62], [0.5, 0.12, 0.26, 0.15, 0.46, 0.1, 0.6]], c.darkened(0.12), m * ForgeKit.at(Vector3(0.58, 0, 0)))
		for i in 3:
			var z := -0.26 + i * 0.2
			k.use(ForgeKit.STEEL).horn([Vector3(0.68, 0.46, z), Vector3(0.88, 0.5, z + 0.08), Vector3(0.98, 0.66, z + 0.24)], [0.05, 0.055, 0.062], STEEL, 8, 2, m)
			k.use(ForgeKit.GLOW).horn([Vector3(0.978, 0.655, z + 0.235), Vector3(0.988, 0.68, z + 0.262)], [0.046, 0.04], r.glow_color, 8, 1, m)
	# 뒤 엔진 덩어리
	k.use(ForgeKit.PAINT).cowl([[0.6, 0.4, 0.26, 0.48, 0.5, 0.3, 0.72], [1.1, 0.42, 0.26, 0.5, 0.5, 0.3, 0.76], [1.44, 0.34, 0.3, 0.42, 0.48, 0.26, 0.62]], c)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var foot := Vector3(0.2, 0.66 - i * 0.02, 0.84 + i * 0.2)
			var top := foot + Vector3(0.14, 0.17, 0.02)
			k.use(ForgeKit.STEEL).rod(foot, top, 0.085, 0.078, STEEL.darkened(0.25), 8, ForgeKit.side(s))
			for j in 3:
				k.rod(foot.lerp(top, 0.25 + j * 0.25), foot.lerp(top, 0.34 + j * 0.25), 0.1, 0.1, STEEL, 8, ForgeKit.side(s))
			k.use(ForgeKit.GLOW).rod(foot.lerp(top, 0.98), foot.lerp(top, 1.05), 0.055, 0.05, r.glow_color, 8, ForgeKit.side(s))
	k.use(ForgeKit.GOLD).slab(ForgeKit.at(Vector3(0, 0.51, 1.46), Vector3(18, 0, 0)), [Vector2(-0.24, 0.1), Vector2(-0.2, -0.02), Vector2(-0.06, -0.03), Vector2(0, -0.1), Vector2(0.06, -0.03), Vector2(0.2, -0.02), Vector2(0.24, 0.1), Vector2(0.09, 0.035), Vector2(0, 0.09), Vector2(-0.09, 0.035)], 0.06, 0.016, r.trim_color)
	_pipes(k, [Vector3(-0.26, 0.4, 1.5), Vector3(0.26, 0.4, 1.5)], 0.1, r.glow_color)


## 구미호: 여우 주둥이처럼 길고 뾰족한 쾌속선
static func _gumiho(k: ForgeKit, r: RacerData) -> void:
	var c := r.kart_color
	var white := Color("f7f1ee")
	k.use(ForgeKit.PAINT).cowl([
		[-0.4, 0.3, 0.24, 0.4, 0.48, 0.22, 0.7], [-0.95, 0.24, 0.22, 0.34, 0.42, 0.17, 0.6],
		[-1.5, 0.12, 0.2, 0.19, 0.33, 0.08, 0.42], [-1.96, 0.02, 0.21, 0.035, 0.25, 0.015, 0.285],
	], c, Transform3D.IDENTITY, {1: white})
	# 콧등을 타고 흐르는 빛줄기
	k.use(ForgeKit.GLOW).slab(Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.27), Vector3(0, 0.592, -1.05)), [Vector2(-0.035, 0.5), Vector2(0.035, 0.5), Vector2(0.012, -0.72), Vector2(-0.012, -0.72)], 0.03, 0.006, r.glow_color)
	_lamp(k, Vector3(0.2, 0.41, -1.32), Vector3(38, -52, 14), [Vector2(-0.16, -0.012), Vector2(0.08, -0.03), Vector2(0.15, 0.03), Vector2(0.0, 0.03)], r.glow_color)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		# 앞날개: 수염처럼 뒤로 젖힌 두 장
		for i in 2:
			k.use(ForgeKit.PAINT).slab(m * Transform3D(Basis(Vector3.BACK, 0.12 + i * 0.2) * Basis(Vector3.RIGHT, PI / 2), Vector3(0.1, 0.24 + i * 0.1, -1.62 + i * 0.12)), [Vector2(0.0, -0.12), Vector2(0.36, 0.1), Vector2(0.78 - i * 0.12, 0.42), Vector2(0.6 - i * 0.1, 0.34), Vector2(0.0, 0.12)], 0.045, 0.014, white if i == 0 else c, r.trim_color)
		k.use(ForgeKit.PAINT).arch(FRONT_WHEEL * Vector3(s, 1, 1), 0.38, 0.05, -0.5, 1.25, 0.16, white, 5, 0.1)
		k.arch(REAR_WHEEL * Vector3(s, 1, 1), 0.48, 0.07, -1.25, 0.75, 0.24, c, 6, 0.16)
		# 뒤로 뻗은 지느러미
		k.slab(m * ForgeKit.at(Vector3(0.9, 0.9, 1.1), Vector3(0, 90, 0)), [Vector2(0.55, -0.1), Vector2(-0.2, -0.06), Vector2(-0.72, 0.3), Vector2(-0.4, 0.06), Vector2(0.1, 0.08)], 0.06, 0.02, white, r.trim_color)
		# 물 흐르듯 파인 옆구리
		k.cowl([[-0.5, 0.04, 0.22, 0.06, 0.34, 0.03, 0.42], [-0.05, 0.16, 0.22, 0.24, 0.4, 0.12, 0.56], [0.42, 0.12, 0.26, 0.16, 0.46, 0.08, 0.6]], c, m * ForgeKit.at(Vector3(0.56, 0, 0)), {1: white})
		k.use(ForgeKit.GLOW).slab(m * ForgeKit.at(Vector3(0.795, 0.4, -0.05), Vector3(0, 84, 4)), [Vector2(-0.38, 0.0), Vector2(0.3, -0.02), Vector2(0.42, 0.02), Vector2(-0.2, 0.022)], 0.03, 0.006, r.glow_color)
	k.use(ForgeKit.PAINT).cowl([[0.6, 0.36, 0.26, 0.44, 0.5, 0.2, 0.72], [1.05, 0.34, 0.28, 0.42, 0.5, 0.18, 0.7], [1.52, 0.16, 0.36, 0.22, 0.46, 0.1, 0.54]], c, Transform3D.IDENTITY, {1: white})
	k.use(ForgeKit.GLOW).slab(Transform3D(Basis(Vector3.RIGHT, PI / 2 + 0.34), Vector3(0, 0.625, 1.29)), [Vector2(-0.05, -0.22), Vector2(0.05, -0.22), Vector2(0.015, 0.24), Vector2(-0.015, 0.24)], 0.04, 0.008, r.glow_color)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			k.use(ForgeKit.GOLD).slab(ForgeKit.side(s) * ForgeKit.at(Vector3(0.29, 0.62 - i * 0.045, 0.92 + i * 0.17), Vector3(10, 0, -40)) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), [Vector2(-0.1, -0.02), Vector2(0.12, 0.03), Vector2(0.1, 0.055), Vector2(-0.1, 0.01)], 0.03, 0.006, r.trim_color)
	_pipes(k, [Vector3(-0.3, 0.38, 1.44), Vector3(0.3, 0.38, 1.44)], 0.085, r.glow_color, Color("d8c7cf"))


## 저승사자: 검은 상여를 닮은 긴 칼날. 네 귀에 저승길 등불
static func _reaper(k: ForgeKit, r: RacerData) -> void:
	var c := Color("1a1b24")
	var line := r.glow_color
	k.use(ForgeKit.PAINT).cowl([
		[-0.4, 0.38, 0.22, 0.4, 0.5, 0.36, 0.68], [-1.0, 0.33, 0.2, 0.35, 0.46, 0.3, 0.6],
		[-1.7, 0.2, 0.18, 0.22, 0.34, 0.16, 0.42], [-1.98, 0.02, 0.2, 0.025, 0.26, 0.015, 0.31],
	], c)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		# 모서리를 따라 가늘게 새는 빛
		k.use(ForgeKit.GLOW).rod(Vector3(0.385, 0.605, -0.42), Vector3(0.325, 0.54, -1.0), 0.013, 0.013, line, 4, m)
		k.rod(Vector3(0.325, 0.54, -1.0), Vector3(0.19, 0.385, -1.7), 0.013, 0.01, line, 4, m)
		# 칼날 같은 앞덮개
		k.use(ForgeKit.PAINT).slab(m * ForgeKit.at(Vector3(0.86, 0.66, -0.94), Vector3(0, 90, 0)), [Vector2(0.62, -0.34), Vector2(0.3, 0.02), Vector2(-0.2, 0.09), Vector2(-0.62, 0.02), Vector2(-0.22, -0.02), Vector2(0.24, -0.08)], 0.34, 0.05, c)
		k.slab(m * ForgeKit.at(Vector3(0.9, 0.86, 0.9), Vector3(0, 90, 0)), [Vector2(0.72, -0.42), Vector2(0.4, 0.04), Vector2(-0.24, 0.13), Vector2(-0.9, 0.2), Vector2(-0.4, -0.0), Vector2(0.28, -0.06)], 0.46, 0.06, c)
		k.use(ForgeKit.GLOW).slab(m * ForgeKit.at(Vector3(1.135, 0.9, 0.86), Vector3(0, 90, 0)), [Vector2(0.4, -0.04), Vector2(0.36, 0.0), Vector2(-0.24, 0.07), Vector2(-0.7, 0.115), Vector2(-0.26, 0.045)], 0.02, 0.004, line)
		k.use(ForgeKit.PAINT).cowl([[-0.46, 0.12, 0.22, 0.14, 0.44, 0.12, 0.56], [0.5, 0.16, 0.22, 0.18, 0.46, 0.15, 0.6]], c, m * ForgeKit.at(Vector3(0.58, 0, 0)))
		# 문살 무늬
		for i in 4:
			k.use(ForgeKit.GLOW).plate(m * ForgeKit.at(Vector3(0.752 + i * 0.008, 0.42, -0.32 + i * 0.2)), Vector3(0.02, 0.17, 0.02), 0.004, line)
		k.plate(m * ForgeKit.at(Vector3(0.765, 0.42, -0.02), Vector3(0, -2.4, 0)), Vector3(0.018, 0.02, 0.68), 0.004, line)
		# 뒤에 높이 건 등불
		k.use(ForgeKit.STEEL).horn([Vector3(0.44, 0.66, 1.2), Vector3(0.52, 1.18, 1.4), Vector3(0.56, 1.38, 1.62), Vector3(0.56, 1.33, 1.76)], [0.034, 0.028, 0.024, 0.02], Color("4a4d5c"), 6, 3, m)
		var lamp := m * ForgeKit.at(Vector3(0.56, 1.08, 1.76))
		k.use(ForgeKit.GLOW).tower([[-0.12, 0.075, 0.075], [0.1, 0.095, 0.095]], line, lamp, 0.25)
		k.use(ForgeKit.STEEL).tower([[-0.16, 0.05, 0.05], [-0.115, 0.095, 0.095]], c, lamp, 0.25)
		k.tower([[0.095, 0.135, 0.135], [0.13, 0.12, 0.12], [0.2, 0.03, 0.03], [0.26, 0.018, 0.018]], c, lamp, 0.25)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				k.rod(Vector3(x * 0.072, -0.12, z * 0.072), Vector3(x * 0.09, 0.1, z * 0.09), 0.011, 0.011, c, 4, lamp)
	k.use(ForgeKit.PAINT).cowl([[0.58, 0.44, 0.24, 0.46, 0.5, 0.42, 0.7], [1.3, 0.4, 0.26, 0.42, 0.5, 0.38, 0.68], [1.56, 0.3, 0.32, 0.32, 0.46, 0.28, 0.56]], c)
	var lid := ForgeKit.at(Vector3(0, 0.692, 1.0), Vector3(1.6, 0, 0))
	k.use(ForgeKit.GLOW).plate(lid, Vector3(0.5, 0.02, 0.5), 0.004, line)
	k.use(ForgeKit.MATTE)
	for i in 5:
		k.plate(lid * ForgeKit.at(Vector3((i - 2) * 0.125, 0.008, 0)), Vector3(0.04 if i in [0, 4] else 0.022, 0.03, 0.54), 0.004, c)
		k.plate(lid * ForgeKit.at(Vector3(0, 0.008, (i - 2) * 0.125)), Vector3(0.54, 0.03, 0.04 if i in [0, 4] else 0.022), 0.004, c)
	k.use(ForgeKit.GLOW).plate(ForgeKit.at(Vector3(0, 0.6, 1.47), Vector3(-26, 0, 0)), Vector3(0.62, 0.025, 0.05), 0.006, line)
	_pipes(k, [Vector3(-0.17, 0.37, 1.52), Vector3(0.17, 0.37, 1.52)], 0.08, line, Color("4a4d5c"))


## 해태: 기와 처마를 뒷날개로 올린 옥빛 수호차
static func _haetae(k: ForgeKit, r: RacerData) -> void:
	var c := r.kart_color
	var red := Color("c6402e")
	k.use(ForgeKit.PAINT).cowl([
		[-0.4, 0.36, 0.22, 0.46, 0.46, 0.28, 0.72], [-0.95, 0.4, 0.2, 0.5, 0.44, 0.3, 0.72],
		[-1.4, 0.38, 0.2, 0.46, 0.4, 0.26, 0.62], [-1.68, 0.28, 0.22, 0.34, 0.36, 0.18, 0.48],
	], c, Transform3D.IDENTITY, {2: c.lightened(0.14)})
	# 단청 띠
	for d: Array in [[0.725, -0.62, red], [0.725, -0.72, r.trim_color]]:
		k.use(ForgeKit.PAINT).plate(ForgeKit.at(Vector3(0, d[0], d[1])), Vector3(0.6, 0.03, 0.07), 0.01, d[2])
	RacerKit._curl(k, Transform3D(Basis(Vector3.RIGHT, -1.25), Vector3(0, 0.71, -1.08)), 0.19, r.trim_color)
	_lamp(k, Vector3(0.2, 0.5, -1.585), Vector3(34, -20, 0), [Vector2(-0.12, -0.04), Vector2(0.03, -0.045), Vector2(0.13, 0.045), Vector2(0.05, 0.05), Vector2(-0.08, 0.005)], r.glow_color)
	# 코와 불꽃 눈썹, 송곳니
	k.use(ForgeKit.GOLD).cowl([[-1.5, 0.1, 0.38, 0.14, 0.46, 0.07, 0.56], [-1.8, 0.08, 0.34, 0.12, 0.4, 0.05, 0.46]], r.trim_color)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			k.use(ForgeKit.GOLD).horn([Vector3(0.1 + i * 0.12, 0.6 + i * 0.01, -1.5 + i * 0.03), Vector3(0.17 + i * 0.13, 0.7 + i * 0.015, -1.46 + i * 0.05), Vector3(0.27 + i * 0.14, 0.76 + i * 0.02, -1.32 + i * 0.07)], [0.055, 0.045, 0.0], r.trim_color, 5, 2, ForgeKit.side(s))
		k.use(ForgeKit.STEEL).horn([Vector3(0.2, 0.3, -1.68), Vector3(0.24, 0.36, -1.84), Vector3(0.23, 0.5, -1.88)], [0.05, 0.042, 0.0], IVORY, 6, 2, ForgeKit.side(s))
	k.use(ForgeKit.GOLD).cowl([[-1.6, 0.42, 0.14, 0.46, 0.2, 0.42, 0.27], [-1.78, 0.36, 0.14, 0.4, 0.2, 0.36, 0.26]], r.trim_color)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		# 발톱을 세운 앞발
		k.use(ForgeKit.PAINT).arch(FRONT_WHEEL * Vector3(s, 1, 1), 0.39, 0.12, -1.35, 0.95, 0.2, c, 5)
		for i in 3:
			var x := s * (0.75 + i * 0.11)
			k.use(ForgeKit.GOLD).horn([Vector3(x, 0.42, -1.4), Vector3(x, 0.36, -1.56), Vector3(x, 0.22, -1.62)], [0.055, 0.045, 0.0], r.trim_color, 5, 2)
		RacerKit._curl(k, Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(s * 1.07, 0.72, -0.95)), 0.13, r.trim_color)
		k.use(ForgeKit.PAINT).arch(REAR_WHEEL * Vector3(s, 1, 1), 0.49, 0.12, -1.25, 1.0, 0.26, c, 5)
		RacerKit._curl(k, Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(s * 1.17, 0.88, 0.88)), 0.17, r.trim_color)
		k.use(ForgeKit.PAINT).cowl([[-0.46, 0.14, 0.22, 0.2, 0.4, 0.12, 0.56], [0.44, 0.16, 0.22, 0.22, 0.42, 0.13, 0.6]], c.darkened(0.1), m * ForgeKit.at(Vector3(0.56, 0, 0)), {1: red})
		k.use(ForgeKit.GLOW).plate(m * ForgeKit.at(Vector3(0.755, 0.53, 0.0), Vector3(0, -1.2, 24)), Vector3(0.02, 0.03, 0.72), 0.006, r.glow_color)
		# 처마를 받치는 붉은 기둥
		k.use(ForgeKit.PAINT).rod(Vector3(0.42, 0.62, 1.12), Vector3(0.42, 1.12, 1.3), 0.06, 0.06, red, 8, m)
		k.use(ForgeKit.GOLD).rod(Vector3(0.42, 1.04, 1.27), Vector3(0.42, 1.1, 1.29), 0.08, 0.08, r.trim_color, 8, m)
	k.use(ForgeKit.PAINT).cowl([[0.6, 0.42, 0.24, 0.52, 0.48, 0.32, 0.74], [1.4, 0.38, 0.28, 0.48, 0.48, 0.28, 0.66]], c)
	for d: Array in [[0.0, 1.41, 0.17], [-0.23, 1.4, 0.11], [0.23, 1.4, 0.11]]:
		RacerKit._curl(k, ForgeKit.at(Vector3(d[0], 0.5, d[1])), d[2], r.trim_color)
	# 기와지붕: 가운데가 낮고 추녀 끝이 들린다
	var eave := func(x: float) -> float: return 1.16 + 0.24 * pow(absf(x), 2.4)
	for i in 13:
		var x := (i - 6) * 0.155
		var lift: float = eave.call(x)
		var roof := Vector3(x, lift, 1.38)
		k.use(ForgeKit.PAINT).horn([roof + Vector3(0, 0.12, -0.24), roof + Vector3(0, 0.06, 0.02), roof + Vector3(0, 0.0, 0.3)], [0.05, 0.05, 0.055], Color("2c3a44"), 8, 2)
		k.use(ForgeKit.GOLD).horn([roof + Vector3(0, 0.0, 0.295), roof + Vector3(0, -0.004, 0.32)], [0.062, 0.058], r.trim_color, 8, 1)
		if i < 12:
			var x1 := x + 0.155
			var a := Vector3(x, lift, 1.38)
			var b := Vector3(x1, eave.call(x1), 1.38)
			for q: Array in [[Vector3(0, 0.1, -0.26), Vector3(0, -0.03, 0.29), Vector3.UP, Color("22303a")], [Vector3(0, 0.05, -0.26), Vector3(0, -0.075, 0.29), Vector3.DOWN, red]]:
				k.use(ForgeKit.MATTE)._quad_to(a + q[0], b + q[0], b + q[1], a + q[1], q[2], q[3])
			k._quad_to(a + Vector3(0, -0.03, 0.29), b + Vector3(0, -0.03, 0.29), b + Vector3(0, -0.075, 0.29), a + Vector3(0, -0.075, 0.29), Vector3.BACK, Color("2f8f76"))
	_pipes(k, [Vector3(-0.28, 0.4, 1.46), Vector3(0.28, 0.4, 1.46)], 0.095, r.glow_color, r.trim_color)


## 이무기: 비늘이 겹겹이 덮인, 입을 벌린 물뱀
static func _imugi(k: ForgeKit, r: RacerData) -> void:
	var c := r.kart_color
	# 위턱과 아래턱
	k.use(ForgeKit.PAINT).cowl([
		[-0.4, 0.34, 0.36, 0.42, 0.5, 0.2, 0.72], [-1.05, 0.3, 0.36, 0.38, 0.47, 0.17, 0.64],
		[-1.6, 0.22, 0.38, 0.28, 0.44, 0.12, 0.53], [-1.92, 0.08, 0.38, 0.11, 0.41, 0.05, 0.45],
	], c)
	k.cowl([[-0.5, 0.42, 0.13, 0.47, 0.22, 0.42, 0.29], [-1.4, 0.32, 0.1, 0.38, 0.17, 0.32, 0.235], [-2.0, 0.1, 0.1, 0.15, 0.155, 0.1, 0.2]], Color("bfe6ea"))
	for s: float in [-1.0, 1.0]:
		for i in 3:
			k.use(ForgeKit.STEEL).rod(Vector3(0.31 - i * 0.075, 0.2 - i * 0.012, -1.46 - i * 0.2), Vector3(0.31 - i * 0.078, 0.33 - i * 0.015, -1.48 - i * 0.2), 0.032, 0.0, IVORY, 4, ForgeKit.side(s))
	k.use(ForgeKit.GLOW).cowl([[-0.6, 0.28, 0.24, 0.3, 0.32, 0.28, 0.4], [-1.55, 0.13, 0.22, 0.16, 0.3, 0.13, 0.39]], r.glow_color)
	_lamp(k, Vector3(0.27, 0.535, -1.42), Vector3(32, -58, 10), [Vector2(-0.12, -0.02), Vector2(0.06, -0.035), Vector2(0.12, 0.03), Vector2(-0.02, 0.03)], r.glow_color)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		for i in 5: # 이빨
			k.use(ForgeKit.STEEL).rod(Vector3(0.26 - i * 0.034, 0.39, -1.3 - i * 0.12), Vector3(0.265 - i * 0.034, 0.28 + i * 0.012, -1.32 - i * 0.12), 0.026, 0.0, IVORY, 4, m)
		# 겹친 비늘판
		for i in 5:
			var z := -0.5 - i * 0.24
			var x := 0.34 - i * 0.025
			k.use(ForgeKit.PAINT).slab(m * ForgeKit.at(Vector3(x - 0.02, 0.625 - i * 0.03, z), Vector3(-6, 0, -46)) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), [Vector2(-0.12, -0.16), Vector2(0.0, -0.24), Vector2(0.12, -0.16), Vector2(0.12, 0.1), Vector2(-0.12, 0.1)], 0.035, 0.012, c.lightened(0.1 if i % 2 else 0.2))
		# 물갈퀴처럼 펼친 앞지느러미
		k.arch(FRONT_WHEEL * Vector3(s, 1, 1), 0.38, 0.05, -0.8, 0.9, 0.16, c, 5)
		k.arch(REAR_WHEEL * Vector3(s, 1, 1), 0.48, 0.07, -1.2, 0.9, 0.24, c, 6)
		for i in 3:
			k.use(ForgeKit.GLOW).slab(m * ForgeKit.at(Vector3(0.98, 0.92 - i * 0.03, 0.62 + i * 0.24), Vector3(0, 90, 0)) * ForgeKit.at(Vector3.ZERO, Vector3(0, 0, 0)), [Vector2(0.1, 0.0), Vector2(-0.12, 0.0), Vector2(-0.3, 0.3 - i * 0.05)], 0.03, 0.01, r.glow_color)
			k.use(ForgeKit.PAINT).slab(m * Transform3D(Basis(Vector3.UP, -0.5 - i * 0.24) * Basis(Vector3.BACK, 0.22) * Basis(Vector3.RIGHT, PI / 2), Vector3(0.68, 0.34, -0.24 + i * 0.1)), [Vector2(0.0, -0.09), Vector2(0.42 - i * 0.05, -0.02), Vector2(0.0, 0.09)], 0.035, 0.012, c.lightened(0.15), r.glow_color.darkened(0.2))
		k.use(ForgeKit.PAINT).cowl([[-0.48, 0.1, 0.22, 0.15, 0.36, 0.08, 0.5], [0.0, 0.16, 0.22, 0.22, 0.4, 0.1, 0.57], [0.5, 0.1, 0.26, 0.15, 0.44, 0.08, 0.58]], c.darkened(0.08), m * ForgeKit.at(Vector3(0.55, 0, 0)))
	# 등뼈를 닮은 뒤 덮개
	k.use(ForgeKit.PAINT).cowl([[0.6, 0.38, 0.26, 0.48, 0.48, 0.2, 0.74], [1.1, 0.34, 0.28, 0.44, 0.48, 0.17, 0.7], [1.55, 0.2, 0.34, 0.28, 0.44, 0.1, 0.56]], c)
	for row in 4:
		for n in 3 - row % 2:
			var x := (n - (1.0 if row % 2 == 0 else 0.5)) * 0.25
			var z := 0.8 + row * 0.2
			var top := 0.755 - (z - 0.6) * 0.08 - maxf(z - 1.1, 0.0) * 0.24
			var lie := ForgeKit.at(Vector3(x, top - maxf(absf(x) - 0.14, 0.0) * 0.85, z), Vector3(9.0 if z < 1.1 else 22.0, 0, -signf(x) * (42.0 if absf(x) > 0.2 else 12.0))) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
			k.use(ForgeKit.PAINT).slab(lie, [Vector2(-0.14, -0.12), Vector2(0.14, -0.12), Vector2(0.13, 0.06), Vector2(0, 0.2), Vector2(-0.13, 0.06)], 0.045, 0.014, c.lightened(0.06 + 0.12 * ((row + n) % 2)), Color("7fd6e0"))
	_pipes(k, [Vector3(-0.3, 0.38, 1.44), Vector3(0.3, 0.38, 1.44)], 0.08, r.glow_color)


## 삼족오: 활짝 편 날개를 단 황금빛 활강기
static func _crow(k: ForgeKit, r: RacerData) -> void:
	var c := r.kart_color
	var black := Color("1d1b26")
	k.use(ForgeKit.PAINT).cowl([
		[-0.4, 0.34, 0.22, 0.42, 0.46, 0.22, 0.72], [-1.0, 0.27, 0.2, 0.35, 0.42, 0.17, 0.62],
		[-1.5, 0.16, 0.2, 0.22, 0.36, 0.1, 0.5],
	], black, Transform3D.IDENTITY, {2: c})
	k.use(ForgeKit.GOLD).cowl([[-1.42, 0.17, 0.25, 0.235, 0.37, 0.11, 0.52], [-1.75, 0.09, 0.2, 0.13, 0.3, 0.06, 0.4], [-2.02, 0.015, 0.1, 0.022, 0.13, 0.012, 0.165]], c) # 부리
	_lamp(k, Vector3(0.255, 0.47, -1.28), Vector3(22, -62, 6), [Vector2(-0.1, -0.02), Vector2(0.03, -0.045), Vector2(0.09, 0.0), Vector2(0.02, 0.04)], r.glow_color)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		# 앞바퀴 위로 스치는 깃
		for i in 3:
			k.use(ForgeKit.PAINT).slab(m * Transform3D(Basis(Vector3.BACK, 0.18 + i * 0.1) * Basis(Vector3.UP, -0.62 - i * 0.16) * Basis(Vector3.RIGHT, PI / 2), Vector3(0.24, 0.5 + i * 0.06, -1.22 + i * 0.14)), [Vector2(0.0, -0.08), Vector2(0.6, -0.08), Vector2(0.98 - i * 0.1, 0.03), Vector2(0.55, 0.08), Vector2(0.0, 0.08)], 0.04, 0.013, black if i % 2 == 0 else c, c)
		# 뒤에서 솟는 큰 날개
		for i in 5:
			var len := 1.22 - i * 0.16
			var xf := m * Transform3D(Basis(Vector3.BACK, deg_to_rad(-38 - i * 11)) * Basis(Vector3.RIGHT, deg_to_rad(18 + i * 5)), Vector3(0.62 + i * 0.03, 0.72 - i * 0.02, 1.02 + i * 0.09))
			k.use(ForgeKit.PAINT).slab(xf, [Vector2(-0.09, -0.05), Vector2(0.09, -0.05), Vector2(0.12, len * 0.66), Vector2(0.03, len), Vector2(-0.08, len * 0.76)], 0.045, 0.016, black, c)
			k.use(ForgeKit.GLOW).slab(xf, [Vector2(-0.008, len * 0.2), Vector2(0.012, len * 0.2), Vector2(0.03, len * 0.8), Vector2(0.0, len * 0.86)], 0.055, 0.004, r.glow_color)
		k.use(ForgeKit.PAINT).arch(REAR_WHEEL * Vector3(s, 1, 1), 0.49, 0.06, -1.25, 0.3, 0.23, black, 5)
		k.cowl([[-0.48, 0.08, 0.22, 0.12, 0.36, 0.06, 0.48], [0.05, 0.15, 0.22, 0.22, 0.42, 0.1, 0.58], [0.5, 0.12, 0.26, 0.16, 0.46, 0.08, 0.6]], black, m * ForgeKit.at(Vector3(0.56, 0, 0)), {1: c})
		# 땅을 움켜쥔 발톱
		for i in 3:
			k.use(ForgeKit.GOLD).horn([Vector3(0.34 + i * 0.1, 0.24, -1.5 + i * 0.06), Vector3(0.38 + i * 0.12, 0.22, -1.72 + i * 0.08), Vector3(0.39 + i * 0.12, 0.1, -1.82 + i * 0.09)], [0.045, 0.036, 0.0], c.darkened(0.1), 5, 2, m)
	k.use(ForgeKit.PAINT).cowl([[0.6, 0.38, 0.26, 0.46, 0.48, 0.24, 0.74], [1.1, 0.34, 0.28, 0.42, 0.48, 0.2, 0.72], [1.5, 0.22, 0.34, 0.28, 0.44, 0.13, 0.58]], black, Transform3D.IDENTITY, {2: c})
	_pipes(k, [Vector3(-0.26, 0.36, 1.44), Vector3(0, 0.44, 1.52), Vector3(0.26, 0.36, 1.44)], 0.08, r.glow_color, c) # 세 발 = 세 배기구


## 불가사리: 쇳덩이를 두른 증기 전차
static func _bulgasari(k: ForgeKit, r: RacerData) -> void:
	var iron := r.armor_color
	var c := r.kart_color
	k.use(ForgeKit.STEEL).cowl([[-0.4, 0.42, 0.22, 0.48, 0.54, 0.38, 0.74], [-1.36, 0.42, 0.2, 0.48, 0.5, 0.38, 0.68], [-1.5, 0.36, 0.24, 0.42, 0.48, 0.34, 0.62]], iron)
	# 배장기: 부채꼴로 벌린 앞 쟁기
	for i in 7:
		var x := (i - 3) * 0.19
		var back := absf(i - 3) * 0.09
		k.use(ForgeKit.STEEL).slab(ForgeKit.at(Vector3(x, 0.3, -1.76 + back), Vector3(20, 0, -(i - 3) * 5.0)), [Vector2(-0.05, -0.21), Vector2(0.05, -0.21), Vector2(0.036, 0.2), Vector2(-0.036, 0.2)], 0.08, 0.02, c if i % 2 == 0 else iron.lightened(0.1))
	k.plate(ForgeKit.at(Vector3(0, 0.12, -1.8)), Vector3(1.1, 0.07, 0.1), 0.02, iron.darkened(0.2))
	k.plate(ForgeKit.at(Vector3(0, 0.51, -1.58)), Vector3(1.24, 0.09, 0.12), 0.025, c)
	# 보일러 문
	var door := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.62, -1.46))
	k.use(ForgeKit.STEEL).lathe(door, PackedVector2Array([Vector2(-0.5, 0.0), Vector2(-0.5, 0.25), Vector2(0.06, 0.25), Vector2(0.09, 0.22), Vector2(0.09, 0.17)]), iron.darkened(0.15), 20)
	k.use(ForgeKit.GLOW).lathe(door, PackedVector2Array([Vector2(0.075, 0.175), Vector2(0.075, 0.0)]), r.glow_color, 20)
	for i in 4:
		k.use(ForgeKit.STEEL).plate(ForgeKit.at(Vector3((i - 1.5) * 0.085, 0.62, -1.56)), Vector3(0.028, 0.34, 0.03), 0.008, Color("1b1c22"))
	for i in 10:
		var a := TAU * i / 10.0
		k.ball(Vector3(cos(a) * 0.215, 0.62 + sin(a) * 0.215, -1.555), Vector3.ONE * 0.017, IVORY.darkened(0.1), Basis(), 4, 6)
	_lamp(k, Vector3(0.36, 0.63, -1.5), Vector3(0, 0, 0), [Vector2(-0.05, -0.05), Vector2(0.05, -0.05), Vector2(0.05, 0.05), Vector2(-0.05, 0.05)], r.glow_color)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		# 리벳 박힌 네모난 덮개
		for d: Array in [[FRONT_WHEEL, 0.4, 0.21, 0.13], [REAR_WHEEL, 0.5, 0.27, 0.15]]:
			var w: Vector3 = d[0] * Vector3(s, 1, 1)
			k.use(ForgeKit.PAINT).arch(w, d[1], d[3], -1.15, 1.15, d[2], c, 3)
			for i in 4:
				var a := -0.78 + i * 0.52
				var out := Vector3(0, cos(a), sin(a))
				for x: float in [-0.7, 0.7]:
					k.use(ForgeKit.STEEL).ball(w + out * (d[1] + d[3] - 0.02) * (1.0 if i in [0, 3] else 0.96) + Vector3(x * d[2] * 0.8, 0, 0), Vector3.ONE * 0.026, IVORY.darkened(0.25), Basis(), 4, 6)
		k.use(ForgeKit.STEEL).cowl([[-0.44, 0.17, 0.2, 0.22, 0.5, 0.17, 0.62], [0.46, 0.17, 0.2, 0.22, 0.52, 0.17, 0.66]], iron, m * ForgeKit.at(Vector3(0.6, 0, 0)))
		for i in 3: # 옆구리의 화로 틈
			k.use(ForgeKit.GLOW).slab(m * ForgeKit.at(Vector3(0.815, 0.4, -0.24 + i * 0.24), Vector3(0, 90, 0)), [Vector2(-0.075, -0.05), Vector2(0.045, -0.05), Vector2(0.075, 0.05), Vector2(-0.045, 0.05)], 0.03, 0.006, r.glow_color)
		# 쌍굴뚝
		var stack := ForgeKit.at(Vector3(s * 0.34, 0.86, 1.18)) * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO)
		k.use(ForgeKit.STEEL).lathe(stack, PackedVector2Array([Vector2(-0.24, 0.13), Vector2(0.3, 0.11), Vector2(0.31, 0.15), Vector2(0.42, 0.17), Vector2(0.42, 0.12), Vector2(0.38, 0.1)]), iron.darkened(0.12), 14)
		k.use(ForgeKit.PAINT).lathe(stack, PackedVector2Array([Vector2(0.02, 0.125), Vector2(0.02, 0.135), Vector2(0.14, 0.13), Vector2(0.14, 0.12)]), c, 14)
		k.use(ForgeKit.GLOW).lathe(stack, PackedVector2Array([Vector2(0.385, 0.115), Vector2(0.385, 0.0)]), r.glow_color, 14)
	k.use(ForgeKit.STEEL).cowl([[0.6, 0.46, 0.24, 0.52, 0.52, 0.42, 0.76], [1.42, 0.44, 0.26, 0.5, 0.5, 0.4, 0.7]], iron)
	k.use(ForgeKit.PAINT).plate(ForgeKit.at(Vector3(0, 0.52, 1.44)), Vector3(0.7, 0.24, 0.05), 0.025, c)
	for i in 4:
		k.use(ForgeKit.GLOW).plate(ForgeKit.at(Vector3((i - 1.5) * 0.15, 0.53, 1.465)), Vector3(0.09, 0.13, 0.03), 0.012, r.glow_color)
	_pipes(k, [Vector3(-0.42, 0.34, 1.48), Vector3(0.42, 0.34, 1.48)], 0.11, r.glow_color, iron.lightened(0.1))


## 백호: 검은 줄무늬를 두른 흰 경주차
static func _tiger(k: ForgeKit, r: RacerData) -> void:
	var c := r.kart_color
	var ink := Color("20263a")
	k.use(ForgeKit.PAINT).cowl([
		[-0.4, 0.36, 0.22, 0.46, 0.44, 0.24, 0.72], [-0.95, 0.32, 0.18, 0.42, 0.38, 0.2, 0.6],
		[-1.5, 0.28, 0.16, 0.36, 0.29, 0.16, 0.42], [-1.78, 0.2, 0.17, 0.26, 0.24, 0.12, 0.31],
	], c)
	# 앞날개 (스플리터)
	k.use(ForgeKit.MATTE).slab(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.13, -1.55)), [Vector2(-1.02, 0.2), Vector2(-0.98, -0.12), Vector2(-0.5, -0.32), Vector2(0.5, -0.32), Vector2(0.98, -0.12), Vector2(1.02, 0.2), Vector2(0.42, 0.12), Vector2(-0.42, 0.12)], 0.05, 0.015, ink)
	_lamp(k, Vector3(0.31, 0.36, -1.5), Vector3(48, -26, 8), [Vector2(-0.12, -0.02), Vector2(0.06, -0.035), Vector2(0.13, 0.035), Vector2(0.09, 0.05), Vector2(-0.03, 0.02)], r.glow_color)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		k.use(ForgeKit.PAINT).plate(m * ForgeKit.at(Vector3(1.02, 0.25, -1.5)), Vector3(0.045, 0.24, 0.4), 0.015, c)
		k.arch(FRONT_WHEEL * Vector3(s, 1, 1), 0.39, 0.06, -1.1, 1.15, 0.18, c, 6)
		k.arch(REAR_WHEEL * Vector3(s, 1, 1), 0.49, 0.08, -1.3, 1.0, 0.25, c, 6)
		k.cowl([[-0.5, 0.1, 0.2, 0.16, 0.34, 0.07, 0.46], [0.0, 0.18, 0.2, 0.25, 0.4, 0.12, 0.56], [0.48, 0.14, 0.24, 0.18, 0.46, 0.1, 0.62]], c, m * ForgeKit.at(Vector3(0.55, 0, 0)))
		k.use(ForgeKit.GLOW).slab(m * ForgeKit.at(Vector3(0.795, 0.38, -0.02), Vector3(0, 87, 6)), [Vector2(-0.4, -0.008), Vector2(0.34, -0.02), Vector2(0.4, 0.012), Vector2(-0.3, 0.016)], 0.03, 0.005, r.glow_color)
		# 발톱 자국 줄무늬: 보닛, 덮개
		for i in 4:
			var z := -0.62 - i * 0.26
			k.use(ForgeKit.MATTE).slab(m * ForgeKit.at(Vector3(0.325 - i * 0.022, 0.585 - i * 0.075, z), Vector3(-13, 0, -49)) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), [Vector2(-0.19, 0.05), Vector2(-0.02, -0.035), Vector2(0.15, -0.01), Vector2(0.0, 0.03)], 0.02, 0.004, ink)
		for i in 4:
			var a := -0.8 + i * 0.48
			var out := Vector3(0, cos(a), sin(a))
			k.slab(Transform3D(Basis(Vector3.RIGHT, a) * Basis(Vector3.RIGHT, PI / 2), REAR_WHEEL * Vector3(s, 1, 1) + out * 0.568) * ForgeKit.at(Vector3(s * 0.08, 0, 0)), [Vector2(-s * 0.17, 0.0), Vector2(0.0, -0.045), Vector2(s * 0.15, -0.03), Vector2(s * 0.15, 0.03), Vector2(0.0, 0.035)], 0.024, 0.005, ink)
		# 뒷날개 받침과 옆판
		k.use(ForgeKit.STEEL).slab(m * ForgeKit.at(Vector3(0.36, 0.92, 1.34), Vector3(0, 90, 0)), [Vector2(0.16, -0.28), Vector2(-0.06, -0.28), Vector2(-0.18, 0.28), Vector2(0.02, 0.28)], 0.05, 0.015, ink)
		k.use(ForgeKit.PAINT).slab(m * ForgeKit.at(Vector3(0.98, 1.2, 1.44), Vector3(0, 90, 0)), [Vector2(0.3, -0.12), Vector2(-0.24, -0.2), Vector2(-0.34, 0.18), Vector2(0.16, 0.12)], 0.05, 0.016, c, r.glow_color.darkened(0.15))
	_wing(k, Vector3(0, 1.21, 1.42), [Vector2(0.0, -0.2), Vector2(0.96, -0.14), Vector2(0.96, 0.2), Vector2(0.0, 0.2)], 9.0, ink, c)
	_wing(k, Vector3(0, 1.3, 1.62), [Vector2(0.0, -0.09), Vector2(0.96, -0.07), Vector2(0.96, 0.1), Vector2(0.0, 0.1)], 24.0, c, r.glow_color.darkened(0.15))
	k.use(ForgeKit.PAINT).cowl([[0.6, 0.4, 0.24, 0.5, 0.46, 0.24, 0.74], [1.1, 0.36, 0.26, 0.46, 0.46, 0.2, 0.68], [1.5, 0.28, 0.32, 0.36, 0.44, 0.15, 0.56]], c)
	for i in 4:
		for s: float in [-1.0, 1.0]:
			k.use(ForgeKit.MATTE).slab(ForgeKit.side(s) * ForgeKit.at(Vector3(0.29, 0.6 - i * 0.022, 0.76 + i * 0.2), Vector3(8, 0, -46)) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), [Vector2(-0.16, -0.03), Vector2(0.0, -0.035), Vector2(0.17, 0.03), Vector2(0.0, 0.03)], 0.02, 0.004, ink)
	k.use(ForgeKit.GLOW).plate(ForgeKit.at(Vector3(0, 0.5, 1.5), Vector3(-20, 0, 0)), Vector3(0.5, 0.03, 0.05), 0.008, r.glow_color)
	_pipes(k, [Vector3(-0.15, 0.36, 1.48), Vector3(0.15, 0.36, 1.48)], 0.085, r.glow_color)
