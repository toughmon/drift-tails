@tool
class_name RacerKit
extends RefCounted
## 설화 레이서 여덟 명. 우리 옛이야기 속 존재를 각진 갑옷과 빛나는 눈으로 새로 그렸다.
## 좌표 기준: 카트 바닥 y = 0, 앞 = -Z, 머리 중심 = HEAD. 달릴 때는 뒷모습이 보이므로 뒤에도 저마다 표식이 있다.

const HEAD := Vector3(0, 1.46, 0.02)
const BLACK := Color("17181f")
const COAL := Color("2a2c37")
const IVORY := Color("f0e6cf")
const GOLD := Color("e9b23c")

## 눈: [가로, 세로, 앞뒤, 폭, 높이, 치켜뜬 각도, 옆으로 돌아간 각도]
const EYES := {
	&"dokkaebi": [0.125, 0.035, -0.262, 0.085, 0.036, 20.0, 16.0],
	&"gumiho": [0.105, 0.03, -0.262, 0.08, 0.03, 26.0, 30.0],
	&"reaper": [0.088, 0.018, -0.2, 0.062, 0.021, 16.0, 16.0],
	&"haetae": [0.14, 0.085, -0.28, 0.078, 0.046, 16.0, 20.0],
	&"imugi": [0.128, 0.075, -0.26, 0.085, 0.034, 22.0, 52.0],
	&"crow": [0.128, 0.05, -0.2, 0.062, 0.04, 16.0, 42.0],
	&"bulgasari": [0.16, 0.07, -0.292, 0.06, 0.04, -14.0, 10.0],
	&"tiger": [0.128, 0.045, -0.272, 0.078, 0.04, 20.0, 20.0],
}


static func driver(racer: RacerData) -> ArrayMesh:
	var k := ForgeKit.new()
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
	return k.soften(MachineKit.EDGE * 0.7).commit()


# --- 눈 --------------------------------------------------------------------

static func _eye_spot(racer: RacerData, s: float) -> Transform3D:
	var e: Array = EYES.get(racer.id, EYES[&"dokkaebi"])
	return ForgeKit.at(HEAD + Vector3(s * e[0], e[1], e[2]), Vector3(0, -s * e[6], 0))


## 날카롭게 빛나는 눈
static func eyes(racer: RacerData) -> ArrayMesh:
	var k := ForgeKit.new()
	var e: Array = EYES.get(racer.id, EYES[&"dokkaebi"])
	var w: float = e[3]
	var h: float = e[4]
	for s: float in [-1.0, 1.0]:
		var spot := _eye_spot(racer, s) * Transform3D(Basis(Vector3.BACK, s * deg_to_rad(e[5])), Vector3.ZERO)
		var line := [Vector2(-w * s, -h * 0.3), Vector2(-w * 0.35 * s, -h), Vector2(w * 0.55 * s, -h * 0.75), Vector2(w * s, h * 0.55), Vector2(w * 0.35 * s, h * 0.85), Vector2(-w * 0.6 * s, h * 0.35)]
		var rim: Array[Vector2] = []
		for p: Vector2 in line:
			rim.append(p * 1.32 + Vector2(0, h * 0.06))
		k.use(ForgeKit.MATTE).slab(spot, rim, 0.05, 0.01, BLACK)
		k.use(ForgeKit.GLOW).slab(spot * Transform3D(Basis(), Vector3(0, 0, -0.016)), line, 0.05, 0.012, racer.glow_color)
	return k.soften(MachineKit.EDGE * 0.7).commit()


## 어지러울 때: 눈 자리에 빛나는 고리가 돈다
static func dizzy_eyes(racer: RacerData) -> ArrayMesh:
	var k := ForgeKit.new()
	for s: float in [-1.0, 1.0]:
		var spot := _eye_spot(racer, s)
		var face := spot * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -0.03))
		k.use(ForgeKit.MATTE).lathe(spot * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO), PackedVector2Array([Vector2(-0.02, 0.0), Vector2(-0.02, 0.1), Vector2(0.02, 0.1), Vector2(0.02, 0.0)]), BLACK, 16)
		k.use(ForgeKit.GLOW).ring(face, 0.078, 0.012, racer.glow_color, 18, 6)
		k.ring(face, 0.036, 0.012, racer.glow_color, 12, 6)
	return k.soften(MachineKit.EDGE * 0.7).commit()


# --- 갑옷 입은 몸 --------------------------------------------------------------

## wide = 어깨 넓이. 반환값 없이 허리부터 손끝까지 만든다.
static func _body(k: ForgeKit, armor: Color, under: Color, trim: Color, wide := 1.0) -> void:
	k.use(ForgeKit.MATTE).tower([[0.42, 0.24 * wide, 0.2, 0.22], [0.62, 0.2 * wide, 0.16, 0.22], [0.84, 0.25 * wide, 0.18, 0.2]], under)
	# 가슴과 등: 아래가 좁고 어깨에서 벌어진 흉갑
	k.use(ForgeKit.PAINT).tower([[0.74, 0.23 * wide, 0.19, 0.2], [0.98, 0.35 * wide, 0.235, 0.17], [1.12, 0.33 * wide, 0.21, 0.16], [1.2, 0.17 * wide, 0.13, 0.13]], armor)
	k.use(ForgeKit.GOLD).tower([[0.66, 0.225 * wide, 0.19, 0.215], [0.74, 0.24 * wide, 0.2, 0.21]], trim) # 허리띠
	k.use(ForgeKit.MATTE).tower([[1.16, 0.12, 0.11, 0.1], [1.3, 0.105, 0.1, 0.06]], under) # 목
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		k.use(ForgeKit.MATTE).horn([Vector3(0.3 * wide, 1.06, 0.14), Vector3(0.45 * wide, 0.86, -0.02)], [0.095, 0.085], under, 6, 1, m)
		k.use(ForgeKit.PAINT).horn([Vector3(0.45 * wide, 0.87, -0.0), Vector3(0.36 * wide, 0.9, -0.16), Vector3(0.24, 0.94, -0.27)], [0.115, 0.105, 0.075], armor, 6, 1, m) # 팔 보호대
		k.use(ForgeKit.GOLD).horn([Vector3(0.265, 0.93, -0.25), Vector3(0.235, 0.94, -0.275)], [0.092, 0.092], trim, 6, 1, m)
		k.use(ForgeKit.MATTE).plate(m * ForgeKit.at(Vector3(0.185, 0.955, -0.3), Vector3(20, 25, 0)), Vector3(0.12, 0.13, 0.12), 0.03, BLACK) # 장갑
		# 다리
		k.horn([Vector3(0.13, 0.5, 0.08), Vector3(0.22, 0.6, -0.22), Vector3(0.21, 0.42, -0.5)], [0.13, 0.115, 0.09], under, 6, 1, m)
		k.use(ForgeKit.PAINT).slab(m * ForgeKit.at(Vector3(0.22, 0.6, -0.27), Vector3(-30, 0, 0)), [Vector2(-0.1, -0.12), Vector2(0.1, -0.12), Vector2(0.12, 0.05), Vector2(0, 0.14), Vector2(-0.12, 0.05)], 0.07, 0.025, armor) # 무릎


## 어깨 갑옷: 휜 판이 위에서부터 겹겹이 덮여 내려온다
static func _shoulders(k: ForgeKit, x: float, layers: int, size: float, color: Color, trim: Color, step := 0.46) -> void:
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s) * ForgeKit.at(Vector3(x - 0.07, 1.04, 0.13), Vector3(0, 90, -6))
		k.use(ForgeKit.PAINT).arch(Vector3.ZERO, 0.03, size - 0.03, -0.7, 1.9, size * 0.8, color.darkened(0.25), 4, 0.0, m)
		for i in range(layers - 1, -1, -1):
			var from := -0.5 + i * step
			var to := from + step + 0.24
			var r := size + (layers - 1 - i) * 0.018
			var half := size * (1.0 - i * 0.1)
			k.use(ForgeKit.PAINT).arch(Vector3.ZERO, r, 0.045, from, to, half, color, 3, 0.035, m)
			k.use(ForgeKit.GOLD).arch(Vector3.ZERO, r + 0.028, 0.034, to - 0.1, to + 0.03, half + 0.008, trim, 1, 0.008, m)


# --- 여덟 레이서 ---------------------------------------------------------------

## 도깨비: 붉은 귀면에 외뿔, 산발한 검은 머리, 푸른 도깨비불
static func _dokkaebi(k: ForgeKit, r: RacerData) -> void:
	_body(k, r.armor_color, COAL, r.trim_color, 1.12)
	_shoulders(k, 0.37, 3, 0.19, r.armor_color, r.trim_color)
	for s: float in [-1.0, 1.0]: # 어깨 가시
		for i in 2:
			k.use(ForgeKit.STEEL).rod(Vector3(0.38 + i * 0.09, 1.23 - i * 0.06, 0.13), Vector3(0.47 + i * 0.17, 1.46 - i * 0.12, 0.16), 0.05, 0.0, IVORY, 5, ForgeKit.side(s))
	var h := ForgeKit.at(HEAD)
	var skin := r.kart_color
	k.use(ForgeKit.PAINT).tower([[-0.27, 0.13, 0.13, -0.06], [-0.13, 0.235, 0.235, -0.02], [0.06, 0.27, 0.255, 0.0], [0.2, 0.235, 0.22, 0.02], [0.29, 0.13, 0.13, 0.04]], skin, h)
	# 부릅뜬 눈썹과 콧등
	for s: float in [-1.0, 1.0]:
		var m := h * ForgeKit.side(s)
		k.use(ForgeKit.GOLD).slab(m * ForgeKit.at(Vector3(0.135, 0.105, -0.262), Vector3(12, -14, 0)), [Vector2(-0.135, -0.055), Vector2(0.03, -0.015), Vector2(0.15, 0.07), Vector2(0.12, 0.13), Vector2(-0.02, 0.055), Vector2(-0.12, 0.02)], 0.08, 0.025, r.trim_color)
		k.use(ForgeKit.PAINT).tower([[-0.05, 0.065, 0.06], [0.05, 0.03, 0.03]], skin.darkened(0.15), m * ForgeKit.at(Vector3(0.045, -0.035, -0.275)))
		# 광대뼈
		k.slab(m * ForgeKit.at(Vector3(0.19, -0.07, -0.215), Vector3(0, -38, 0)), [Vector2(-0.1, -0.03), Vector2(0.02, -0.075), Vector2(0.1, 0.01), Vector2(0.05, 0.05), Vector2(-0.06, 0.04)], 0.08, 0.025, skin.lightened(0.12))
	# 이를 드러낸 입
	k.use(ForgeKit.MATTE).slab(h * ForgeKit.at(Vector3(0, -0.15, -0.225)), [Vector2(-0.17, 0.035), Vector2(-0.12, -0.05), Vector2(0.12, -0.05), Vector2(0.17, 0.035), Vector2(0.08, 0.02), Vector2(-0.08, 0.02)], 0.09, 0.012, Color("3a0d12"))
	for i in 6:
		var x := (i - 2.5) * 0.045
		k.use(ForgeKit.STEEL).rod(HEAD + Vector3(x, -0.125, -0.272), HEAD + Vector3(x, -0.172, -0.278), 0.02, 0.006, IVORY, 4)
	for s: float in [-1.0, 1.0]:
		k.horn([Vector3(0.12, -0.2, -0.25), Vector3(0.15, -0.12, -0.3), Vector3(0.14, -0.01, -0.315)], [0.038, 0.03, 0.0], IVORY, 5, 2, h * ForgeKit.side(s)) # 엄니
		k.horn([Vector3(0.2, 0.18, -0.06), Vector3(0.29, 0.3, -0.06), Vector3(0.3, 0.42, -0.02)], [0.05, 0.036, 0.0], IVORY.darkened(0.15), 6, 2, h * ForgeKit.side(s))
	# 이마의 외뿔
	k.horn([Vector3(0, 0.2, -0.16), Vector3(0, 0.38, -0.25), Vector3(0, 0.56, -0.21), Vector3(0, 0.7, -0.08)], [0.095, 0.074, 0.046, 0.0], IVORY, 7, 2, h)
	k.use(ForgeKit.GOLD).horn([Vector3(0, 0.235, -0.18), Vector3(0, 0.275, -0.202)], [0.1, 0.096], r.trim_color, 7, 1, h)
	# 뒤로 뻗친 머리카락
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 22:
		var row := i % 3
		var a := lerpf(-1.25, 1.25, (i / 3) / 7.0) + rng.randf_range(-0.08, 0.08)
		var from := Vector3(sin(a) * 0.2, 0.2 - row * 0.13, 0.08 + cos(a) * 0.13)
		var out := Vector3(sin(a) * 0.9, 0.42 - row * 0.4, 0.55 + cos(a) * 0.45).normalized() * rng.randf_range(0.3, 0.44)
		k.use(ForgeKit.MATTE).horn([from, from + out * 0.5 + Vector3(0, 0.03, 0), from + out + Vector3(0, -0.05 - row * 0.03, 0)], [0.1, 0.068, 0.0], BLACK if i % 4 else COAL, 5, 1, h)


## 구미호: 흰 여우 탈에 붉은 무늬, 긴 검은 머리. 아홉 꼬리는 tail() 에 있다.
static func _gumiho(k: ForgeKit, r: RacerData) -> void:
	_body(k, r.armor_color, Color("5b1230"), r.trim_color, 0.9)
	_shoulders(k, 0.31, 2, 0.15, Color("f7f1ee"), r.trim_color, 0.5)
	for s: float in [-1.0, 1.0]: # 여민 깃
		k.use(ForgeKit.CLOTH).slab(ForgeKit.side(s) * ForgeKit.at(Vector3(0.075, 1.06, -0.05), Vector3(-14, 0, 24)), [Vector2(-0.035, -0.2), Vector2(0.035, -0.2), Vector2(0.035, 0.14), Vector2(-0.035, 0.14)], 0.04, 0.01, Color("fff4f0"))
	var h := ForgeKit.at(HEAD)
	var mask := Color("f7f1ee")
	# 머리카락
	k.use(ForgeKit.MATTE).tower([[-0.2, 0.19, 0.13, 0.1], [0.05, 0.255, 0.2, 0.06], [0.2, 0.22, 0.2, 0.04], [0.29, 0.11, 0.11, 0.04]], BLACK, h)
	k.horn([Vector3(0, 0.02, 0.2), Vector3(0, -0.22, 0.27), Vector3(0, -0.5, 0.22)], [0.19, 0.16, 0.05], BLACK, 6, 2, h, 0.5, Vector3.RIGHT)
	k.use(ForgeKit.GOLD).horn([Vector3(0, -0.2, 0.265), Vector3(0, -0.25, 0.268)], [0.175, 0.17], r.trim_color, 6, 1, h, 0.55, Vector3.RIGHT)
	# 날렵한 여우 탈
	k.use(ForgeKit.PAINT).cowl([
		[0.04, 0.15, -0.2, 0.262, -0.02, 0.2, 0.17],
		[-0.16, 0.13, -0.2, 0.235, 0.0, 0.16, 0.2],
		[-0.26, 0.09, -0.19, 0.16, -0.04, 0.075, 0.09],
		[-0.4, 0.045, -0.17, 0.066, -0.115, 0.03, -0.05],
		[-0.47, 0.018, -0.145, 0.028, -0.115, 0.014, -0.085],
	], mask, h)
	k.use(ForgeKit.MATTE).tower([[-0.02, 0.026, 0.02], [0.02, 0.02, 0.018]], BLACK, h * ForgeKit.at(Vector3(0, -0.09, -0.465)))
	for s: float in [-1.0, 1.0]:
		var m := h * ForgeKit.side(s)
		# 큰 귀
		k.use(ForgeKit.PAINT).slab(m * ForgeKit.at(Vector3(0.17, 0.33, 0.02), Vector3(-8, -16, -16)), [Vector2(-0.1, -0.16), Vector2(0.1, -0.16), Vector2(0.085, 0.04), Vector2(0.0, 0.31), Vector2(-0.07, 0.06)], 0.08, 0.03, mask)
		k.use(ForgeKit.MATTE).slab(m * ForgeKit.at(Vector3(0.17, 0.33, -0.012), Vector3(-8, -16, -16)), [Vector2(-0.05, -0.12), Vector2(0.06, -0.12), Vector2(0.045, 0.03), Vector2(0.0, 0.2), Vector2(-0.035, 0.04)], 0.06, 0.015, Color("c22350"))
		# 볼과 눈꼬리의 붉은 무늬
		for i in 2:
			k.slab(m * ForgeKit.at(Vector3(0.196, -0.075 - i * 0.05, -0.165 + i * 0.012), Vector3(0, -58, 0)) * ForgeKit.at(Vector3.ZERO, Vector3(0, 0, 14)), [Vector2(-0.075, 0.0), Vector2(0.07, -0.02), Vector2(0.09, 0.012), Vector2(0.02, 0.014)], 0.03, 0.005, Color("d32a4e"))
	k.slab(h * ForgeKit.at(Vector3(0, 0.145, -0.222), Vector3(-42, 0, 0)), [Vector2(0, -0.075), Vector2(0.032, 0.0), Vector2(0.014, 0.02), Vector2(0, 0.075), Vector2(-0.014, 0.02), Vector2(-0.032, 0.0)], 0.03, 0.006, Color("d32a4e"))
	# 귀 옆에 늘어뜨린 방울 끈
	for s: float in [-1.0, 1.0]:
		k.use(ForgeKit.CLOTH).rod(HEAD + Vector3(s * 0.26, 0.02, -0.04), HEAD + Vector3(s * 0.3, -0.24, -0.02), 0.014, 0.014, Color("d32a4e"), 4)
		k.use(ForgeKit.GLOW).ball(HEAD + Vector3(s * 0.302, -0.27, -0.02), Vector3.ONE * 0.034, r.glow_color, Basis(), 6, 8)


## 저승사자: 넓은 갓과 창백한 얼굴, 검은 도포
static func _reaper(k: ForgeKit, r: RacerData) -> void:
	_body(k, BLACK, COAL, Color("5a6270"), 1.0)
	# 도포: 떨어지는 어깨와 넓은 소매
	k.use(ForgeKit.CLOTH).tower([[0.46, 0.36, 0.28, 0.24], [0.8, 0.32, 0.25, 0.2], [1.08, 0.4, 0.24, 0.16], [1.2, 0.24, 0.17, 0.13]], r.armor_color)
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		k.horn([Vector3(0.32, 1.09, 0.14), Vector3(0.5, 0.9, -0.0), Vector3(0.33, 0.86, -0.22)], [0.13, 0.17, 0.2], r.armor_color, 6, 1, m)
		k.horn([Vector3(0.33, 0.865, -0.2), Vector3(0.315, 0.862, -0.235)], [0.205, 0.205], Color("e8eaf0"), 6, 1, m)
		k.slab(m * ForgeKit.at(Vector3(0.085, 1.08, -0.085), Vector3(-10, 0, 27)), [Vector2(-0.028, -0.26), Vector2(0.028, -0.26), Vector2(0.028, 0.13), Vector2(-0.028, 0.13)], 0.05, 0.01, Color("eef0f5"))
	var h := ForgeKit.at(HEAD)
	# 창백하고 각진 얼굴
	var pale := Color("e3e6ee")
	k.use(ForgeKit.PAINT).tower([[-0.285, 0.05, 0.055, -0.11], [-0.2, 0.115, 0.14, -0.05], [-0.06, 0.172, 0.185, -0.01], [0.05, 0.178, 0.195, 0.0], [0.2, 0.17, 0.185, 0.01]], pale, h, 0.55)
	k.tower([[-0.11, 0.03, 0.045], [-0.085, 0.034, 0.05], [0.05, 0.016, 0.02]], pale.lightened(0.3), h * ForgeKit.at(Vector3(0, 0, -0.195)), 0.6) # 콧날
	k.use(ForgeKit.MATTE).slab(h * ForgeKit.at(Vector3(0, -0.17, -0.186), Vector3(14, 0, 0)), [Vector2(-0.062, 0.012), Vector2(0, -0.012), Vector2(0.062, 0.012), Vector2(0, 0.007)], 0.03, 0.002, Color("4a1f33"))
	k.slab(h * ForgeKit.at(Vector3(0, -0.225, -0.172), Vector3(30, 0, 0)), [Vector2(-0.011, 0.035), Vector2(0.011, 0.035), Vector2(0, -0.04)], 0.03, 0.002, BLACK)
	for s: float in [-1.0, 1.0]:
		var m := h * ForgeKit.side(s)
		# 눈가의 먹빛과 볼로 흘러내린 한 줄
		k.slab(m * ForgeKit.at(Vector3(0.082, 0.012, -0.19), Vector3(0, -16, 0)), [Vector2(-0.075, -0.012), Vector2(-0.02, -0.04), Vector2(0.004, -0.13), Vector2(0.026, -0.042), Vector2(0.1, 0.02), Vector2(0.09, 0.055), Vector2(-0.03, 0.035)], 0.03, 0.004, BLACK)
		# 곧게 떨어지는 옆머리
		k.horn([Vector3(0.175, 0.12, 0.0), Vector3(0.21, -0.14, -0.02), Vector3(0.235, -0.42, -0.06)], [0.05, 0.05, 0.012], BLACK, 5, 2, m)
	k.tower([[-0.2, 0.17, 0.12, 0.1], [0.06, 0.2, 0.15, 0.07], [0.17, 0.19, 0.17, 0.04]], BLACK, h) # 뒷머리
	k.horn([Vector3(0, 0.02, 0.17), Vector3(0, -0.25, 0.25), Vector3(0, -0.6, 0.3)], [0.17, 0.15, 0.03], BLACK, 6, 2, h, 0.5, Vector3.RIGHT)
	# 갓: 앞을 살짝 들어 눈이 보인다
	var hat := h * ForgeKit.at(Vector3(0, 0.155, 0.02), Vector3(7, 0, 0)) * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO)
	k.use(Vector3(0.1, 0.42, 0.0)).lathe(hat, PackedVector2Array([Vector2(-0.03, 0.0), Vector2(-0.03, 0.54), Vector2(-0.014, 0.57), Vector2(0.01, 0.54), Vector2(0.03, 0.2), Vector2(0.03, 0.0)]), BLACK, 36)
	k.lathe(hat, PackedVector2Array([Vector2(0.0, 0.225), Vector2(0.33, 0.18), Vector2(0.35, 0.165), Vector2(0.355, 0.0)]), BLACK, 28)
	k.use(ForgeKit.GLOW).lathe(hat, PackedVector2Array([Vector2(0.05, 0.2), Vector2(0.05, 0.229), Vector2(0.076, 0.226), Vector2(0.076, 0.2)]), r.glow_color, 28)
	k.lathe(hat, PackedVector2Array([Vector2(-0.02, 0.562), Vector2(-0.014, 0.578), Vector2(-0.006, 0.562)]), r.glow_color, 36)
	# 가슴까지 늘어진 갓끈
	var cord: Array[Vector3] = [Vector3(0.19, 0.12, -0.06), Vector3(0.2, -0.1, -0.13), Vector3(0.13, -0.33, -0.19), Vector3(0, -0.45, -0.21)]
	for s: float in [-1.0, 1.0]:
		var m := h * ForgeKit.side(s)
		k.use(ForgeKit.MATTE).horn(cord, [0.008, 0.008, 0.008, 0.008], COAL, 4, 3, m)
		for i in 9:
			var t := i / 3.0
			var n := mini(int(t), 2)
			var p := cord[n].cubic_interpolate(cord[n + 1], cord[maxi(n - 1, 0)], cord[mini(n + 2, 3)], t - n)
			k.use(ForgeKit.STEEL).ball(m * p, Vector3.ONE * 0.021, Color("8d97ad"), Basis(), 5, 8)
	k.use(ForgeKit.GLOW).tower([[-0.075, 0.004, 0.004], [-0.02, 0.034, 0.034], [0.03, 0.004, 0.004]], r.glow_color, h * ForgeKit.at(Vector3(0, -0.47, -0.22)))


## 해태: 옥빛 수호 짐승. 금빛 소용돌이 갈기와 외뿔, 목의 방울
static func _haetae(k: ForgeKit, r: RacerData) -> void:
	_body(k, r.armor_color, Color("0f4a45"), r.trim_color, 1.14)
	_shoulders(k, 0.4, 2, 0.2, r.armor_color, r.trim_color, 0.6)
	for s: float in [-1.0, 1.0]:
		var out := Vector3(s * 0.75, 0.66, 0.0)
		_curl(k, Transform3D(Basis.looking_at(-out), Vector3(s * 0.33, 1.04, 0.13) + out * 0.25), 0.115, r.trim_color)
	var h := ForgeKit.at(HEAD)
	k.use(ForgeKit.PAINT).tower([[-0.24, 0.17, 0.15, -0.05], [-0.1, 0.265, 0.24, 0.0], [0.1, 0.29, 0.26, 0.0], [0.23, 0.22, 0.2, 0.02], [0.29, 0.1, 0.1, 0.03]], r.armor_color, h)
	# 넓은 주둥이
	k.cowl([[-0.18, 0.19, -0.19, 0.22, -0.08, 0.12, 0.05], [-0.32, 0.17, -0.18, 0.2, -0.09, 0.09, 0.0], [-0.39, 0.12, -0.16, 0.15, -0.1, 0.06, -0.03]], r.armor_color.lightened(0.22), h)
	k.cowl([[-0.14, 0.13, -0.3, 0.17, -0.25, 0.13, -0.235], [-0.37, 0.1, -0.295, 0.135, -0.255, 0.1, -0.235]], r.armor_color.lightened(0.1), h) # 아래턱
	k.use(ForgeKit.GOLD).cowl([[-0.3, 0.07, -0.045, 0.11, 0.0, 0.05, 0.055], [-0.43, 0.055, -0.065, 0.095, -0.03, 0.035, 0.01]], r.trim_color, h)
	k.use(ForgeKit.MATTE).cowl([[-0.2, 0.15, -0.235, 0.18, -0.19, 0.14, -0.17], [-0.35, 0.09, -0.225, 0.12, -0.19, 0.09, -0.165]], Color("0c2b2a"), h)
	for s: float in [-1.0, 1.0]:
		var m := h * ForgeKit.side(s)
		k.use(ForgeKit.STEEL).rod(Vector3(0.115, -0.15, -0.37), Vector3(0.12, -0.27, -0.36), 0.032, 0.0, IVORY, 5, m)
		for i in 2:
			k.rod(Vector3(0.028 + i * 0.05, -0.16, -0.388), Vector3(0.028 + i * 0.05, -0.205, -0.388), 0.024, 0.012, IVORY, 4, m)
		for i in 3: # 아랫니
			k.rod(Vector3(0.03 + i * 0.045, -0.25, -0.355 + i * 0.012), Vector3(0.03 + i * 0.045, -0.2, -0.36 + i * 0.012), 0.022, 0.008, IVORY, 4, m)
		_curl(k, m * Transform3D(Basis(Vector3.UP, 0.9), Vector3(0.19, -0.235, -0.19)), 0.075, r.trim_color)
		# 불꽃 눈썹
		for i in 3:
			k.use(ForgeKit.GOLD).horn([Vector3(0.05 + i * 0.075, 0.125, -0.27 + i * 0.02), Vector3(0.085 + i * 0.09, 0.2 + i * 0.012, -0.29 + i * 0.03), Vector3(0.14 + i * 0.1, 0.255 - i * 0.02, -0.24 + i * 0.045)], [0.04, 0.034, 0.0], r.trim_color, 5, 2, m)
		# 귀
		k.use(ForgeKit.PAINT).slab(m * ForgeKit.at(Vector3(0.31, 0.13, 0.03), Vector3(0, -30, -62)), [Vector2(-0.07, -0.08), Vector2(0.07, -0.08), Vector2(0.06, 0.06), Vector2(0.0, 0.17), Vector2(-0.06, 0.06)], 0.07, 0.025, r.armor_color)
	k.use(ForgeKit.STEEL).horn([Vector3(0, 0.25, -0.13), Vector3(0, 0.42, -0.16), Vector3(0, 0.55, -0.06)], [0.075, 0.055, 0.0], IVORY, 6, 2, h)
	# 머리를 두른 소용돌이 갈기: 뒤통수까지 덮는다
	for ring_row: Array in [[0.31, 0.02, 9, 0.105, 2.05], [0.27, -0.17, 8, 0.1, 1.9], [0.22, 0.2, 6, 0.095, 1.6]]:
		for i: int in ring_row[2]:
			var a := lerpf(-ring_row[4], ring_row[4], i / float(ring_row[2] - 1))
			var out := Vector3(sin(a), 0.08, cos(a)).normalized()
			_curl(k, Transform3D(Basis.looking_at(-out), HEAD + Vector3(sin(a) * ring_row[0], ring_row[1], cos(a) * ring_row[0] * 0.9 + 0.02)), ring_row[3], r.trim_color if (i + int(ring_row[1] * 100)) % 2 == 0 else r.trim_color.lerp(r.armor_color, 0.75))
	# 방울
	k.use(ForgeKit.GOLD).ball(Vector3(0, 1.06, -0.13), Vector3.ONE * 0.085, r.trim_color, Basis(), 8, 12)
	k.use(ForgeKit.GLOW).slab(ForgeKit.at(Vector3(0, 1.035, -0.212)), [Vector2(-0.045, -0.009), Vector2(0.045, -0.009), Vector2(0.045, 0.009), Vector2(-0.045, 0.009)], 0.02, 0.003, r.glow_color)


## 돌에 새긴 듯한 소용돌이 한 송이 (xf 의 +z 쪽이 겉)
static func _curl(k: ForgeKit, xf: Transform3D, size: float, color: Color) -> void:
	k.use(ForgeKit.PAINT).ball(xf.origin, Vector3(size, size, size * 0.62), color, xf.basis, 6, 12)
	k.ring(xf * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, size * 0.42)), size * 0.6, size * 0.17, color.lightened(0.2), 12, 5)
	k.ball(xf * Vector3(0, 0, size * 0.62), Vector3.ONE * size * 0.24, color.lightened(0.3), Basis(), 4, 8)


## 이무기: 긴 주둥이와 사슴뿔, 등지느러미가 빛나는 용이 되려는 뱀
static func _imugi(k: ForgeKit, r: RacerData) -> void:
	_body(k, r.armor_color, Color("0c2350"), r.trim_color, 0.96)
	var scale := r.armor_color.lightened(0.12)
	var belly := Color("bfe6ea")
	# 겹친 비늘 어깨
	_shoulders(k, 0.32, 4, 0.16, scale, Color("7fd6e0"), 0.36)
	# 굵은 목
	k.use(ForgeKit.PAINT).horn([Vector3(0, 1.05, 0.16), Vector3(0, 1.26, 0.2), Vector3(0, 1.44, 0.1)], [0.2, 0.185, 0.17], r.armor_color, 8, 3)
	var h := ForgeKit.at(HEAD, Vector3(-4, 0, 0))
	k.cowl([
		[0.2, 0.09, -0.1, 0.16, 0.02, 0.09, 0.15],
		[0.02, 0.15, -0.12, 0.225, 0.02, 0.13, 0.2],
		[-0.16, 0.14, -0.09, 0.21, 0.02, 0.12, 0.19],
		[-0.28, 0.1, -0.08, 0.145, -0.02, 0.07, 0.1],
		[-0.52, 0.075, -0.09, 0.105, -0.05, 0.05, 0.03],
		[-0.62, 0.035, -0.09, 0.055, -0.065, 0.03, -0.01],
	], r.armor_color, h, {2: r.armor_color.lightened(0.18)})
	# 벌린 아래턱
	k.use(ForgeKit.MATTE).cowl([[0.02, 0.12, -0.24, 0.17, -0.16, 0.12, -0.12], [-0.26, 0.09, -0.27, 0.12, -0.22, 0.09, -0.19], [-0.5, 0.035, -0.27, 0.06, -0.24, 0.04, -0.215]], belly, h)
	k.use(ForgeKit.GLOW).cowl([[-0.02, 0.08, -0.18, 0.1, -0.15, 0.08, -0.11], [-0.34, 0.045, -0.2, 0.06, -0.16, 0.04, -0.1]], r.glow_color, h) # 목구멍의 빛
	for s: float in [-1.0, 1.0]:
		var m := h * ForgeKit.side(s)
		for i in 3:
			k.use(ForgeKit.STEEL).rod(Vector3(0.085 - i * 0.012, -0.08, -0.32 - i * 0.1), Vector3(0.085 - i * 0.012, -0.15 + i * 0.01, -0.325 - i * 0.1), 0.02, 0.0, IVORY, 4, m)
		# 뿔
		k.horn([Vector3(0.1, 0.17, 0.02), Vector3(0.19, 0.3, 0.2), Vector3(0.22, 0.42, 0.42)], [0.045, 0.034, 0.0], IVORY, 6, 2, m)
		k.horn([Vector3(0.185, 0.28, 0.17), Vector3(0.27, 0.4, 0.17)], [0.028, 0.0], IVORY, 5, 1, m)
		# 볼 지느러미
		for i in 3:
			k.use(ForgeKit.PAINT).slab(m * ForgeKit.at(Vector3(0.21, 0.02 - i * 0.07, 0.06), Vector3(0, 62, -8 - i * 16)), [Vector2(-0.02, -0.035), Vector2(0.24 - i * 0.03, -0.01), Vector2(0.05, 0.05), Vector2(-0.02, 0.035)], 0.03, 0.01, r.glow_color.darkened(0.2))
		# 수염
		k.use(ForgeKit.GLOW).horn([Vector3(0.05, -0.05, -0.58), Vector3(0.2, 0.02, -0.55), Vector3(0.34, -0.04, -0.3), Vector3(0.42, 0.06, -0.06)], [0.013, 0.012, 0.009, 0.0], r.glow_color, 4, 3, m)
	# 정수리에서 등까지 이어지는 빛나는 지느러미
	for i in 6:
		var t := i / 5.0
		var p := Vector3(0, 1.66, 0.02).lerp(Vector3(0, 1.0, 0.42), t) + Vector3(0, sin(t * PI) * 0.03, sin(t * PI) * 0.12)
		var size := 0.2 - absf(t - 0.35) * 0.13
		k.use(ForgeKit.GLOW).slab(ForgeKit.at(p, Vector3(-28 - t * 62, 0, 0)) * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO), [Vector2(-0.06, -0.03), Vector2(0.07, -0.03), Vector2(0.12, size)], 0.025, 0.008, r.glow_color)


## 삼족오: 해를 등에 진 검은 까마귀
static func _crow(k: ForgeKit, r: RacerData) -> void:
	_body(k, r.armor_color, BLACK, r.trim_color, 0.98)
	var h := ForgeKit.at(HEAD)
	var feather := Color("23202e")
	k.use(ForgeKit.PAINT).cowl([
		[0.22, 0.08, -0.12, 0.15, 0.03, 0.08, 0.16],
		[0.02, 0.15, -0.18, 0.225, 0.02, 0.14, 0.22],
		[-0.16, 0.13, -0.17, 0.19, 0.02, 0.11, 0.19],
		[-0.25, 0.08, -0.13, 0.11, 0.0, 0.06, 0.1],
	], feather, h)
	# 부리
	k.use(ForgeKit.GOLD).cowl([[-0.2, 0.09, -0.06, 0.115, 0.0, 0.05, 0.085], [-0.36, 0.05, -0.07, 0.07, -0.03, 0.03, 0.035], [-0.52, 0.012, -0.12, 0.016, -0.1, 0.008, -0.075]], r.trim_color, h)
	k.cowl([[-0.19, 0.07, -0.13, 0.09, -0.1, 0.07, -0.07], [-0.4, 0.015, -0.125, 0.03, -0.11, 0.02, -0.09]], r.trim_color.darkened(0.25), h)
	# 세 갈래 볏
	for i in 3:
		var a := (i - 1) * 0.42
		k.use(ForgeKit.PAINT).slab(h * Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a) * 0.1, 0.17, -0.02)) * ForgeKit.at(Vector3.ZERO, Vector3(-38, 90, 0)), [Vector2(-0.05, -0.05), Vector2(0.07, -0.04), Vector2(0.12, 0.16), Vector2(0.04, 0.36 - absf(i - 1) * 0.08), Vector2(0.0, 0.14)], 0.045, 0.015, feather if i != 1 else r.trim_color)
	# 목둘레 깃털
	for i in 11:
		var a := TAU * i / 11.0
		k.use(ForgeKit.PAINT).slab(Transform3D(Basis(Vector3.UP, a), Vector3(0, 1.2, 0.1)) * ForgeKit.at(Vector3(0, -0.02, 0.17), Vector3(-42, 0, 0)), [Vector2(-0.07, 0.09), Vector2(0.07, 0.09), Vector2(0.06, -0.05), Vector2(0, -0.17), Vector2(-0.06, -0.05)], 0.035, 0.012, feather.lightened(0.05 * (i % 2)))
	# 어깨에서 뒤로 접은 날개
	for s: float in [-1.0, 1.0]:
		var m := ForgeKit.side(s)
		for i in 5:
			var len := 0.95 - i * 0.12
			var xf := m * ForgeKit.at(Vector3(0.34 + i * 0.05, 1.2 - i * 0.075, 0.16), Vector3(0, -16 - i * 5.0, 0)) * ForgeKit.at(Vector3.ZERO, Vector3(38 + i * 9, 0, -26 - i * 9))
			k.use(ForgeKit.PAINT).slab(xf, [Vector2(-0.07, -0.04), Vector2(0.07, -0.04), Vector2(0.085, len * 0.62), Vector2(0.02, len), Vector2(-0.06, len * 0.72)], 0.035, 0.012, feather.lightened(0.03 * i))
			k.use(ForgeKit.GLOW).slab(xf * ForgeKit.at(Vector3(0, 0, 0.004)), [Vector2(0.062, len * 0.66), Vector2(0.085, len * 0.64), Vector2(0.022, len * 1.02), Vector2(0.0, len * 0.93)], 0.036, 0.004, r.glow_color)
	# 등 뒤의 해
	var sun := ForgeKit.at(Vector3(0, 1.42, 0.44), Vector3(-8, 0, 0))
	var flat := sun * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	k.use(ForgeKit.GLOW).ring(flat, 0.4, 0.022, r.glow_color, 32, 6)
	k.use(ForgeKit.GOLD).ring(flat, 0.46, 0.03, r.trim_color, 32, 6)
	for i in 12:
		var len := 0.17 if i % 2 == 0 else 0.1
		k.use(ForgeKit.GOLD if i % 2 else ForgeKit.GLOW).slab(sun * Transform3D(Basis(Vector3.BACK, TAU * i / 12.0), Vector3.ZERO) * ForgeKit.at(Vector3(0, 0.485, 0)), [Vector2(-0.045, 0.0), Vector2(0.045, 0.0), Vector2(0, len)], 0.035, 0.01, r.glow_color if i % 2 == 0 else r.trim_color)


## 불가사리: 쇠를 먹고 자란 무쇠 짐승. 배 속 화로와 등의 굴뚝
static func _bulgasari(k: ForgeKit, r: RacerData) -> void:
	_body(k, r.armor_color, Color("3a3230"), r.trim_color, 1.34)
	_shoulders(k, 0.46, 2, 0.24, r.kart_color, r.trim_color, 0.62)
	var iron := r.armor_color
	var h := ForgeKit.at(HEAD + Vector3(0, 0.0, -0.02))
	k.use(ForgeKit.STEEL).tower([[-0.25, 0.2, 0.18, -0.02], [-0.12, 0.31, 0.27, 0.0], [0.13, 0.31, 0.28, 0.0], [0.26, 0.22, 0.2, 0.02]], iron, h, 0.3)
	# 이마 덧판과 못
	k.use(ForgeKit.PAINT).slab(h * ForgeKit.at(Vector3(0, 0.165, -0.262), Vector3(18, 0, 0)), [Vector2(-0.2, -0.05), Vector2(-0.06, -0.09), Vector2(0.06, -0.09), Vector2(0.2, -0.05), Vector2(0.17, 0.1), Vector2(-0.17, 0.1)], 0.07, 0.022, r.kart_color)
	for x: float in [-0.13, 0.0, 0.13]:
		k.use(ForgeKit.STEEL).ball(h * Vector3(x, 0.19, -0.312), Vector3.ONE * 0.022, IVORY, Basis(), 4, 6)
	# 정수리에서 뒤통수로 넘어가는 볏
	k.use(ForgeKit.PAINT).arch(Vector3.ZERO, 0.255, 0.075, -0.55, 1.75, 0.055, r.kart_color, 6, 0.03, h)
	for i in 4:
		var a := -0.2 + i * 0.5
		k.use(ForgeKit.STEEL).rod(HEAD + Vector3(0, cos(a), sin(a)) * 0.31, HEAD + Vector3(0, cos(a + 0.12), sin(a + 0.12)) * 0.46, 0.045, 0.0, r.trim_color, 5)
	k.use(ForgeKit.STEEL).tower([[-0.09, 0.325, 0.285], [-0.05, 0.325, 0.285]], r.trim_color, h, 0.3)
	# 마디진 코
	var trunk: Array[Vector3] = [Vector3(0, -0.02, -0.26), Vector3(0, -0.1, -0.41), Vector3(0, -0.25, -0.47), Vector3(0, -0.36, -0.4)]
	k.horn(trunk, [0.105, 0.088, 0.07, 0.055], iron.darkened(0.12), 8, 2, h)
	for i in 5:
		var t := (i + 0.6) / 5.4
		var a := trunk[0].lerp(trunk[1], t).lerp(trunk[1].lerp(trunk[2], t), t).lerp(trunk[1].lerp(trunk[2], t).lerp(trunk[2].lerp(trunk[3], t), t), t)
		var t2 := t + 0.07
		var b := trunk[0].lerp(trunk[1], t2).lerp(trunk[1].lerp(trunk[2], t2), t2).lerp(trunk[1].lerp(trunk[2], t2).lerp(trunk[2].lerp(trunk[3], t2), t2), t2)
		k.horn([a, b], [0.118 - t * 0.045, 0.116 - t * 0.045], r.trim_color, 8, 1, h)
	for s: float in [-1.0, 1.0]:
		var m := h * ForgeKit.side(s)
		k.use(ForgeKit.STEEL).horn([Vector3(0.15, -0.13, -0.25), Vector3(0.21, -0.2, -0.4), Vector3(0.2, -0.13, -0.56), Vector3(0.16, -0.0, -0.62)], [0.05, 0.045, 0.03, 0.0], IVORY, 6, 2, m) # 엄니
		# 철판 귀
		k.use(ForgeKit.PAINT).slab(m * ForgeKit.at(Vector3(0.37, 0.07, 0.1), Vector3(0, -34, 0)), [Vector2(-0.08, -0.12), Vector2(0.08, -0.25), Vector2(0.21, -0.1), Vector2(0.24, 0.1), Vector2(0.12, 0.2), Vector2(-0.08, 0.13)], 0.06, 0.022, r.kart_color, r.trim_color)
		k.use(ForgeKit.STEEL).slab(m * ForgeKit.at(Vector3(0.375, 0.06, 0.07), Vector3(0, -34, 0)), [Vector2(-0.04, -0.07), Vector2(0.07, -0.16), Vector2(0.14, -0.06), Vector2(0.15, 0.06), Vector2(0.08, 0.12), Vector2(-0.04, 0.07)], 0.05, 0.012, iron.darkened(0.2))
		for i in 3: # 볼에서 새는 불빛
			k.use(ForgeKit.GLOW).slab(m * ForgeKit.at(Vector3(0.313, -0.03 - i * 0.045, -0.08), Vector3(0, 90, 0)), [Vector2(-0.07, -0.01), Vector2(0.05, -0.01), Vector2(0.07, 0.01), Vector2(-0.05, 0.01)], 0.02, 0.003, r.glow_color)
		k.use(ForgeKit.STEEL).ball(m * Vector3(0.335, 0.03, 0.03), Vector3.ONE * 0.035, IVORY.darkened(0.2), Basis(), 4, 8)
		# 등의 굴뚝
		k.use(ForgeKit.STEEL).lathe(ForgeKit.at(Vector3(s * 0.26, 1.2, 0.36)) * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis(Vector3.UP, 0.2), Vector3.ZERO), PackedVector2Array([Vector2(-0.18, 0.1), Vector2(0.22, 0.085), Vector2(0.23, 0.11), Vector2(0.31, 0.12), Vector2(0.31, 0.08), Vector2(0.28, 0.0)]), iron.darkened(0.2), 14)
		k.use(ForgeKit.GLOW).lathe(ForgeKit.at(Vector3(s * 0.26, 1.2, 0.36)) * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis(Vector3.UP, 0.2), Vector3.ZERO), PackedVector2Array([Vector2(0.292, 0.078), Vector2(0.294, 0.0)]), r.glow_color, 14)
	# 가슴의 화로
	var fire := ForgeKit.at(Vector3(0, 0.98, -0.07))
	k.use(ForgeKit.GLOW).slab(fire, [Vector2(-0.15, -0.09), Vector2(0.15, -0.09), Vector2(0.15, 0.06), Vector2(0.08, 0.11), Vector2(-0.08, 0.11), Vector2(-0.15, 0.06)], 0.05, 0.01, r.glow_color)
	for i in 5:
		k.use(ForgeKit.STEEL).plate(fire * ForgeKit.at(Vector3((i - 2) * 0.062, 0.01, -0.03)), Vector3(0.022, 0.22, 0.03), 0.006, BLACK)
	# 등판의 화로 틈
	for i in 3:
		k.use(ForgeKit.GLOW).plate(ForgeKit.at(Vector3(0, 0.88 + i * 0.085, 0.395)), Vector3(0.26 - i * 0.03, 0.03, 0.05), 0.008, r.glow_color)


## 백호: 흰 갑주에 검은 줄무늬, 얼음빛 눈
static func _tiger(k: ForgeKit, r: RacerData) -> void:
	_body(k, r.armor_color, Color("232a3d"), r.trim_color, 1.08)
	_shoulders(k, 0.38, 3, 0.185, r.armor_color, Color("232a3d"))
	var h := ForgeKit.at(HEAD)
	var fur := Color("f4f6fa")
	k.use(ForgeKit.PAINT).tower([[-0.24, 0.14, 0.13, -0.05], [-0.1, 0.255, 0.235, 0.0], [0.08, 0.275, 0.25, 0.0], [0.2, 0.22, 0.21, 0.02], [0.28, 0.11, 0.11, 0.04]], fur, h)
	var ink := Color("20263a")
	# 콧등과 주둥이
	k.cowl([[-0.1, 0.12, -0.18, 0.16, -0.08, 0.075, 0.12], [-0.3, 0.115, -0.175, 0.14, -0.1, 0.055, 0.035], [-0.42, 0.075, -0.15, 0.1, -0.105, 0.045, -0.03]], Color.WHITE, h)
	k.use(ForgeKit.MATTE).cowl([[-0.37, 0.03, -0.075, 0.06, -0.03, 0.05, 0.002], [-0.44, 0.018, -0.085, 0.045, -0.05, 0.036, -0.025]], Color("3a4668"), h)
	k.cowl([[-0.2, 0.09, -0.235, 0.115, -0.19, 0.09, -0.16], [-0.37, 0.055, -0.225, 0.075, -0.185, 0.05, -0.155]], Color("2a1a22"), h)
	k.use(ForgeKit.PAINT).cowl([[-0.14, 0.11, -0.275, 0.13, -0.235, 0.1, -0.215], [-0.35, 0.05, -0.265, 0.07, -0.235, 0.055, -0.215]], fur.darkened(0.06), h) # 아래턱
	for s: float in [-1.0, 1.0]:
		var m := h * ForgeKit.side(s)
		k.use(ForgeKit.STEEL).rod(Vector3(0.075, -0.15, -0.385), Vector3(0.08, -0.265, -0.38), 0.025, 0.0, IVORY, 5, m)
		k.rod(Vector3(0.055, -0.22, -0.34), Vector3(0.057, -0.16, -0.35), 0.016, 0.0, IVORY, 4, m)
		# 눈을 덮는 묵직한 눈두덩
		k.use(ForgeKit.PAINT).slab(m * ForgeKit.at(Vector3(0.13, 0.115, -0.25), Vector3(16, -16, 0)), [Vector2(-0.11, -0.045), Vector2(0.03, -0.012), Vector2(0.15, 0.05), Vector2(0.11, 0.09), Vector2(-0.08, 0.035)], 0.07, 0.025, fur)
		# 볼 갈기
		for i in 4:
			k.slab(m * ForgeKit.at(Vector3(0.235, 0.015 - i * 0.075, 0.02), Vector3(0, -30, -6 - i * 19)), [Vector2(-0.06, -0.055), Vector2(0.05, -0.065), Vector2(0.23 - i * 0.02, -0.035), Vector2(0.05, 0.05), Vector2(-0.06, 0.05)], 0.09, 0.03, fur if i % 2 == 0 else ink)
		# 작고 단단한 귀
		k.slab(m * ForgeKit.at(Vector3(0.205, 0.255, 0.05), Vector3(0, -18, -30)), [Vector2(-0.085, -0.09), Vector2(0.085, -0.09), Vector2(0.085, 0.02), Vector2(0.035, 0.09), Vector2(-0.04, 0.09), Vector2(-0.085, 0.02)], 0.08, 0.028, fur, ink)
		k.use(ForgeKit.MATTE).slab(m * ForgeKit.at(Vector3(0.205, 0.25, 0.02), Vector3(0, -18, -30)), [Vector2(-0.045, -0.06), Vector2(0.045, -0.06), Vector2(0.045, 0.01), Vector2(0.018, 0.05), Vector2(-0.02, 0.05), Vector2(-0.045, 0.01)], 0.06, 0.012, ink)
		# 줄무늬: 볼·옆머리·뒤통수
		for d: Array in [
			[Vector3(0.262, 0.1, -0.05), Vector3(0, -84, 10), 0.1, 0.022], [Vector3(0.268, 0.03, -0.02), Vector3(0, -88, -4), 0.09, 0.02],
			[Vector3(0.252, 0.12, 0.1), Vector3(0, -112, 4), 0.09, 0.022], [Vector3(0.255, 0.02, 0.11), Vector3(0, -114, 0), 0.09, 0.022],
			[Vector3(0.12, 0.11, 0.238), Vector3(6, 180, -12), 0.1, 0.022], [Vector3(0.12, 0.01, 0.246), Vector3(0, 180, -8), 0.1, 0.022], [Vector3(0.11, -0.08, 0.232), Vector3(-8, 180, -4), 0.085, 0.02],
		]:
			k.slab(m * ForgeKit.at(d[0], d[1]), [Vector2(-d[2], -d[3] * 0.4), Vector2(0, -d[3]), Vector2(d[2], 0), Vector2(0, d[3])], 0.035, 0.006, ink)
	# 이마의 임금 왕(王) 무늬
	var brow := h * ForgeKit.at(Vector3(0, 0.205, -0.212), Vector3(-28, 0, 0))
	for d: Array in [[0.075, 0.085], [0.01, 0.062], [-0.055, 0.05]]:
		k.slab(brow * ForgeKit.at(Vector3(0, d[0], 0)), [Vector2(-d[1], 0.018), Vector2(-d[1] * 0.4, -0.012), Vector2(d[1] * 0.4, -0.012), Vector2(d[1], 0.018), Vector2(d[1] * 0.4, 0.013), Vector2(-d[1] * 0.4, 0.013)], 0.035, 0.004, ink)
	k.slab(brow, [Vector2(-0.012, -0.075), Vector2(0.012, -0.075), Vector2(0.012, 0.08), Vector2(-0.012, 0.08)], 0.034, 0.004, ink)
	# 등에 멘 얼음 칼날 두 자루
	for s: float in [-1.0, 1.0]:
		var xf := ForgeKit.at(Vector3(s * 0.12, 1.16, 0.43), Vector3(-6, 0, -s * 34))
		k.use(ForgeKit.GLOW).slab(xf, [Vector2(-0.035, -0.32), Vector2(0.035, -0.32), Vector2(0.045, 0.36), Vector2(0.0, 0.5), Vector2(-0.025, 0.36)], 0.03, 0.01, r.glow_color)
		k.use(ForgeKit.STEEL).plate(xf * ForgeKit.at(Vector3(0, 0.02, 0)), Vector3(0.1, 0.62, 0.05), 0.015, Color("232a3d"))
		k.use(ForgeKit.GOLD).plate(xf * ForgeKit.at(Vector3(0, -0.34, 0)), Vector3(0.17, 0.045, 0.07), 0.012, r.trim_color)


# --- 뒤에서 흔들리는 것 -----------------------------------------------------------

## 등 뒤의 표식. (0, 0.78, 0.62) 에 붙어 속도와 핸들에 따라 흔들린다.
static func tail(racer: RacerData) -> ArrayMesh:
	var k := ForgeKit.new()
	var glow := racer.glow_color
	match racer.id:
		&"gumiho": # 부채처럼 펼친 아홉 꼬리
			for i in 9:
				var a := (i - 4) * 0.29
				var len := 1.0 - absf(i - 4) * 0.05
				var out := Vector3(sin(a), cos(a), 0)
				var back := 0.28 + 0.06 * (i % 2)
				var line: Array[Vector3] = [Vector3(0, -0.12, 0.02), out * 0.3 * len + Vector3(0, -0.08, back), out * 0.68 * len + Vector3(0, -0.05, back + 0.2), out * 0.98 * len + Vector3(0, 0.0, back + 0.12), out * 1.16 * len + Vector3(sin(a) * 0.06, 0.03, back - 0.06)]
				k.use(ForgeKit.PAINT).horn_lit(line, [0.045, 0.1, 0.13, 0.085, 0.0], Color("fbf3f3") if i % 2 == 0 else Color("f0d3de"), glow, 3, 6, 2)
		&"reaper": # 찢긴 도포 자락
			for i in 5:
				var x := (i - 2) * 0.15
				var len := 0.95 - absf(i - 2) * 0.12 + 0.1 * (i % 2)
				k.use(ForgeKit.CLOTH).slab(Transform3D(Basis(Vector3.UP, x * 0.35) * Basis(Vector3.RIGHT, deg_to_rad(100 + 7 * (i % 2))), Vector3(x * 0.9, 0.4 - absf(x) * 0.2, -0.1)), [Vector2(-0.1, -0.06), Vector2(0.1, -0.06), Vector2(0.105, len * 0.7), Vector2(0.03, len), Vector2(-0.02, len * 0.74), Vector2(-0.1, len * 0.86)], 0.028, 0.008, racer.armor_color.lightened(0.05 * (i % 2)))
		&"haetae": # 불꽃처럼 말린 꼬리
			for i in 5:
				var a := (i - 2) * 0.42
				k.use(ForgeKit.GOLD).horn([Vector3(0, -0.1, 0.08), Vector3(sin(a) * 0.2, 0.16, 0.34), Vector3(sin(a) * 0.42, 0.42 + cos(a) * 0.08, 0.36), Vector3(sin(a) * 0.4, 0.62 + cos(a) * 0.12, 0.2)], [0.07, 0.115, 0.085, 0.0], racer.trim_color if i % 2 == 0 else racer.armor_color.lightened(0.15), 6, 2)
		&"imugi": # 카트 뒤로 굽이치는 긴 꼬리
			var line: Array[Vector3] = [Vector3(0, -0.05, -0.1), Vector3(0.0, 0.08, 0.3), Vector3(0.22, 0.16, 0.72), Vector3(0.02, 0.3, 1.1), Vector3(-0.2, 0.52, 1.36), Vector3(-0.04, 0.78, 1.46)]
			k.use(ForgeKit.PAINT).horn(line, [0.17, 0.165, 0.145, 0.115, 0.075, 0.02], racer.armor_color, 7, 3)
			for i in 4:
				var p := line[i + 1]
				var dir := (line[mini(i + 2, 5)] - line[i]).normalized()
				k.use(ForgeKit.GLOW).slab(Transform3D(Basis.looking_at(-dir), p) * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO), [Vector2(-0.12, 0.08), Vector2(0.1, 0.08), Vector2(0.16, 0.34 - i * 0.04)], 0.025, 0.008, glow)
			for s: float in [-1.0, 1.0]:
				k.slab(ForgeKit.at(line[5], Vector3(-20, 0, s * 38)), [Vector2(-0.05, -0.04), Vector2(0.05, -0.04), Vector2(0.03 * s, 0.36)], 0.025, 0.008, glow)
		&"crow": # 세 발을 닮은 세 갈래 꽁지깃
			for i in 3:
				var xf := Transform3D(Basis(Vector3.UP, (i - 1) * 0.36) * Basis(Vector3.RIGHT, deg_to_rad(97)), Vector3((i - 1) * 0.1, 0.04, 0.05))
				k.use(ForgeKit.PAINT).slab(xf, [Vector2(-0.07, 0.0), Vector2(0.07, 0.0), Vector2(0.1, 0.5), Vector2(0.0, 0.8), Vector2(-0.1, 0.5)], 0.035, 0.012, Color("23202e"), racer.trim_color)
				k.use(ForgeKit.GLOW).slab(xf, [Vector2(-0.012, 0.12), Vector2(0.012, 0.12), Vector2(0.03, 0.52), Vector2(0, 0.7), Vector2(-0.03, 0.52)], 0.045, 0.004, glow)
		&"bulgasari": # 쇠사슬에 매단 철퇴
			for i in 5:
				k.use(ForgeKit.STEEL).ring(Transform3D(Basis(Vector3.RIGHT, 1.1) * Basis(Vector3.BACK, PI / 2 * (i % 2)), Vector3(0, -0.02 + i * 0.03, 0.12 + i * 0.12)), 0.075, 0.024, Color("8d8f9a"), 12, 6)
			var ball := Vector3(0, 0.12, 0.84)
			k.ball(ball, Vector3.ONE * 0.17, racer.armor_color, Basis(), 8, 12)
			for i in 12:
				var y := 1.0 - (i + 0.5) / 6.0
				var a := i * 2.4
				var out := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
				k.rod(ball + out * 0.13, ball + out * 0.27, 0.045, 0.0, racer.trim_color, 5)
		&"tiger": # 줄무늬 꼬리와 나부끼는 목도리
			var line: Array[Vector3] = [Vector3(0, -0.12, 0), Vector3(0.1, 0.0, 0.34), Vector3(0.3, 0.24, 0.56), Vector3(0.38, 0.56, 0.5), Vector3(0.3, 0.82, 0.36)]
			for i in 12:
				var t0 := i / 12.0 * 4.0
				var t1 := (i + 1) / 12.0 * 4.0
				var p0 := line[int(t0)].cubic_interpolate(line[int(t0) + 1], line[maxi(int(t0) - 1, 0)], line[mini(int(t0) + 2, 4)], fposmod(t0, 1.0))
				var j := mini(int(t1), 3)
				var p1 := line[j].cubic_interpolate(line[j + 1], line[maxi(j - 1, 0)], line[mini(j + 2, 4)], t1 - j)
				k.use(ForgeKit.PAINT).horn([p0, p1], [0.085, 0.085 if i < 11 else 0.04], Color("20263a") if i % 3 == 2 or i == 11 else Color("f4f6fa"), 7, 1)
			for s: float in [-1.0, 1.0]:
				k.use(ForgeKit.CLOTH).slab(ForgeKit.at(Vector3(-0.1 + s * 0.08, 0.47, -0.2), Vector3(98 + s * 7, s * 9 - 10, 0)), [Vector2(-0.075, 0.0), Vector2(0.075, 0.0), Vector2(0.1, 0.78), Vector2(0.02, 0.7), Vector2(-0.08, 0.86)], 0.025, 0.008, racer.glow_color.darkened(0.18))
		_: # 도깨비: 따라다니는 도깨비불 셋과 가시 방망이
			for d: Array in [[Vector3(-0.42, 0.62, 0.34), 0.13], [Vector3(0.46, 0.8, 0.3), 0.105], [Vector3(0.02, 0.98, 0.52), 0.085]]:
				var p: Vector3 = d[0]
				var r: float = d[1]
				k.use(ForgeKit.GLOW).ball(p, Vector3(r, r * 0.9, r), glow, Basis(), 6, 8)
				for i in 4: # 바람에 갈라지는 불꼬리
					var a := i * TAU / 4.0 + 0.5
					var out := Vector3(cos(a), 0, sin(a) * 0.6) * r
					var tall := r * (2.9 if i == 0 else 1.7 + 0.35 * i)
					k.horn([p + out * 0.35, p + out * 0.85 + Vector3(0, r * 0.7, r * 0.25), p + out * (0.35 if i == 0 else 0.95) + Vector3(0, tall, r * 1.3)], [r * 0.72, r * 0.52, 0.0], glow if i % 2 == 0 else glow.lightened(0.35), 6, 2)
			var from := Vector3(-0.44, -0.22, 0.12)
			var to := Vector3(0.5, 0.34, 0.24)
			k.use(ForgeKit.STEEL).horn([from, from.lerp(to, 0.4), from.lerp(to, 0.9), to], [0.045, 0.07, 0.135, 0.09], Color("4a3a36"), 8, 1)
			for i in 9:
				var c := from.lerp(to, 0.5 + 0.13 * (i / 3))
				var dir := (to - from).normalized()
				var out := dir.cross(Vector3.UP).normalized().rotated(dir, TAU * (i % 3) / 3.0 + (i / 3) * 1.0)
				k.rod(c + out * 0.08, c + out * 0.2, 0.034, 0.0, IVORY, 5)
	return k.soften(MachineKit.EDGE * 0.7).commit()
