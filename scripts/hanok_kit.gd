@tool
class_name HanokKit
extends RefCounted
## 달밤 무대를 꾸미는 우리 건축: 추녀가 들린 기와지붕, 궁궐 문, 청사초롱, 보름달과 겹겹의 산.
## ForgeKit 메시라서 KartModel.material() 로 그린다.

const TILE := Color("2b3350")
const TILE_LIGHT := Color("3f4a70")
const RED := Color("a3282a")
const JADE := Color("1f7f70")
const STONE := Color("6b7090")
const WARM := Color("ffb347")
const BONE := Color("d9dcea")


## 우진각 기와지붕. 가운데 아래가 xf 의 원점, 정면은 -Z. 추녀 끝이 lift 만큼 들린다.
static func roof(k: ForgeKit, xf: Transform3D, half_w: float, half_d: float, height: float, lift: float) -> void:
	var steps := 5
	var columns := maxi(int(half_w * 2.0 / 0.42), 8)
	var spot := func(u: float, t: float, s: float) -> Vector3:
		var curl := pow(absf(u), 3.0) * lift
		return xf * Vector3(u * half_w * lerpf(0.66, 1.0 + 0.03 * absf(u), t), height * pow(1.0 - t, 1.55) + curl * lerpf(0.25, 1.0, t * t), s * half_d * t * (1.0 + 0.06 * absf(u) * t))
	k.use(ForgeKit.MATTE)
	for s: float in [-1.0, 1.0]:
		for c in columns:
			var u0 := -1.0 + 2.0 * c / columns
			var u1 := -1.0 + 2.0 * (c + 1) / columns
			for i in steps:
				var t0 := float(i) / steps
				var t1 := float(i + 1) / steps
				k._quad_to(spot.call(u0, t0, s), spot.call(u1, t0, s), spot.call(u1, t1, s), spot.call(u0, t1, s), xf.basis * Vector3(0, 1, s * 0.4), TILE_LIGHT if c % 2 else TILE)
			# 처마 끝 막새와 단청
			var a: Vector3 = spot.call(u0, 1.0, s)
			var b: Vector3 = spot.call(u1, 1.0, s)
			var down := xf.basis * Vector3(0, -0.14, 0)
			k._quad_to(a, b, b + down, a + down, xf.basis * Vector3(0, 0, s), BONE if c % 2 else TILE)
			var inward := xf.basis * Vector3(0, -0.34, -s * half_d * 0.24)
			k._quad_to(a + down, b + down, b + down + inward, a + down + inward, xf.basis * Vector3(0, -1, s * 0.5), JADE if c % 2 else RED)
	for side: float in [-1.0, 1.0]: # 옆 지붕면
		for i in steps:
			var t0 := float(i) / steps
			var t1 := float(i + 1) / steps
			k._quad_to(spot.call(side, t0, -1.0), spot.call(side, t0, 1.0), spot.call(side, t1, 1.0), spot.call(side, t1, -1.0), xf.basis * Vector3(side, 1, 0), TILE)
	# 용마루와 추녀마루
	var ridge: Array[Vector3] = []
	var thick: Array[float] = []
	for i in 9:
		ridge.append(spot.call(-1.0 + i * 0.25, 0.0, 1.0) + xf.basis * Vector3(0, 0.12, 0))
		thick.append(height * 0.075)
	k.use(ForgeKit.MATTE).horn(ridge, thick, BONE, 6, 1, Transform3D.IDENTITY, 0.6, Vector3.UP)
	for side: float in [-1.0, 1.0]:
		var tip: Vector3 = ridge[8 if side > 0.0 else 0]
		k.use(ForgeKit.GOLD).horn([tip, tip + xf.basis * Vector3(side * height * 0.1, height * 0.2, 0), tip + xf.basis * Vector3(-side * height * 0.06, height * 0.36, 0)], [height * 0.085, height * 0.06, 0.0], WARM, 6, 2)
		for s: float in [-1.0, 1.0]:
			var hip: Array[Vector3] = []
			var wide: Array[float] = []
			for i in 6:
				hip.append(spot.call(side, i / 5.0, s) + xf.basis * Vector3(0, 0.08, 0))
				wide.append(height * 0.05)
			hip.append(hip[5] + xf.basis * Vector3(side * 0.12, 0.12, s * 0.12) * lift)
			wide.append(0.0)
			k.use(ForgeKit.MATTE).horn(hip, wide, BONE, 5, 1)


## 이층 궁궐 문. 가운데 홍예문으로 도로가 지나간다.
static func gate(k: ForgeKit, xf: Transform3D) -> void:
	# 돌로 쌓은 아래층
	var face: Array[Vector2] = [Vector2(-15, 0), Vector2(-14.2, 7.4), Vector2(14.2, 7.4), Vector2(15, 0), Vector2(5.4, 0)]
	for i in 9:
		var a := PI * i / 8.0
		face.append(Vector2(cos(a) * 5.4, 1.6 + sin(a) * 4.4))
	face.append(Vector2(-5.4, 0))
	k.use(ForgeKit.MATTE).slab(xf * Transform3D(Basis(), Vector3(0, 0, 0)), face, 7.0, 0.3, STONE.darkened(0.35), STONE.darkened(0.1))
	for row in 5: # 돌 사이 줄눈
		for s: float in [-1.0, 1.0]:
			k.plate(xf * ForgeKit.at(Vector3(s * 10.3, 1.2 + row * 1.3, -3.52)), Vector3(8.2 - row * 0.12, 0.07, 0.06), 0.01, STONE.darkened(0.62))
	k.use(ForgeKit.GLOW)
	var rim: Array[Vector3] = [Vector3(5.5, 0.0, -3.56)]
	var size: Array[float] = [0.09]
	for i in 13:
		var a := PI * i / 12.0
		rim.append(Vector3(cos(a) * 5.5, 1.6 + sin(a) * 4.5, -3.56))
		size.append(0.09)
	rim.append(Vector3(-5.5, 0.0, -3.56))
	size.append(0.09)
	k.horn(rim, size, WARM, 5, 1, xf)
	# 두 층의 누각
	for story: Array in [[7.4, 12.4, 3.4, 4.2, 14.8, 6.0, 3.6, 8], [14.4, 8.6, 2.5, 3.4, 11.2, 4.9, 4.4, 6]]:
		var y: float = story[0]
		var w: float = story[1]
		var d: float = story[2]
		var h: float = story[3]
		var bays: int = story[7]
		k.use(ForgeKit.MATTE).plate(xf * ForgeKit.at(Vector3(0, y + 0.2, 0)), Vector3(w * 2.0 + 1.4, 0.4, d * 2.0 + 1.4), 0.08, STONE.darkened(0.45))
		k.plate(xf * ForgeKit.at(Vector3(0, y + h * 0.5, 0)), Vector3(w * 2.0, h, d * 2.0 - 0.8), 0.05, Color("2a1520"))
		for i in bays + 1:
			var x := lerpf(-w, w, float(i) / bays)
			k.use(ForgeKit.PAINT).rod(Vector3(x, y, -d), Vector3(x, y + h, -d), 0.24, 0.22, RED, 8, xf)
			if i < bays: # 불 켜진 창
				var pane := xf * ForgeKit.at(Vector3(x + w / bays, y + h * 0.46, -d + 0.36))
				var pw := w * 2.0 / bays - 0.9
				k.use(ForgeKit.GLOW).plate(pane, Vector3(pw, h * 0.56, 0.08), 0.01, WARM.darkened(0.12))
				k.use(ForgeKit.MATTE)
				for n in 3:
					k.plate(pane * ForgeKit.at(Vector3((n - 1) * pw * 0.3, 0, -0.06)), Vector3(0.07, h * 0.56, 0.05), 0.005, Color("2a1520"))
				k.plate(pane * ForgeKit.at(Vector3(0, 0, -0.06)), Vector3(pw, 0.07, 0.05), 0.005, Color("2a1520"))
		k.use(ForgeKit.PAINT).plate(xf * ForgeKit.at(Vector3(0, y + h - 0.2, -d - 0.05)), Vector3(w * 2.0 + 0.5, 0.5, 0.4), 0.05, JADE)
		roof(k, xf * ForgeKit.at(Vector3(0, y + h + 0.1, 0)), story[4], story[5], story[6], 1.9)


## 길가에 걸린 청사초롱. 위는 붉고 아래는 푸르다.
static func lantern(k: ForgeKit, xf: Transform3D, tall := 4.2) -> void:
	k.use(ForgeKit.MATTE).horn([Vector3.ZERO, Vector3(0, tall * 0.8, 0), Vector3(0.25, tall, 0), Vector3(0.9, tall + 0.05, 0), Vector3(1.15, tall - 0.1, 0)], [0.1, 0.075, 0.06, 0.05, 0.04], Color("2a2233"), 6, 3, xf)
	k.tower([[0.0, 0.32, 0.32], [0.22, 0.24, 0.24]], STONE.darkened(0.3), xf)
	var body := xf * ForgeKit.at(Vector3(1.15, tall - 0.95, 0))
	k.use(ForgeKit.GLOW).tower([[0.02, 0.36, 0.36], [0.62, 0.36, 0.36]], Color("ff4338"), body, 0.42)
	k.tower([[-0.5, 0.34, 0.34], [0.02, 0.36, 0.36]], Color("2f6bff"), body, 0.42)
	k.use(ForgeKit.GOLD).tower([[0.6, 0.4, 0.4], [0.72, 0.3, 0.3]], WARM, body, 0.42)
	k.tower([[-0.6, 0.28, 0.28], [-0.48, 0.37, 0.37]], WARM, body, 0.42)
	k.use(ForgeKit.CLOTH).rod(Vector3(0, -0.6, 0), Vector3(0, -1.0, 0), 0.05, 0.08, RED, 5, body)


## 보름달. 정면은 -Z.
static func moon(k: ForgeKit, center: Vector3, radius: float) -> void:
	k.use(ForgeKit.GLOW).ball(center, Vector3(radius, radius, radius * 0.2), Color("fff0c4"), Basis(), 10, 40)
	for d: Array in [[-0.32, 0.28, 0.24], [0.12, 0.42, 0.13], [0.34, -0.05, 0.2], [-0.12, -0.34, 0.28], [-0.55, -0.12, 0.12], [0.3, -0.5, 0.1]]:
		k.ball(center + Vector3(d[0], d[1], -0.17) * radius, Vector3(d[2], d[2] * 0.85, 0.05) * radius, Color("eed79a"), Basis(), 6, 18)


## 멀리 겹겹이 선 산등성이
static func ridge(k: ForgeKit, z: float, half_w: float, low: float, high: float, color: Color, seed_value: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 1.0
	var last := Vector3.ZERO
	k.use(ForgeKit.GLOW)
	for i in 49:
		var t := i / 48.0
		var y := lerpf(low, high, clampf(noise.get_noise_1d(t * 7.0) * 0.9 + noise.get_noise_1d(t * 19.0 + 40.0) * 0.35 + 0.5, 0.0, 1.0))
		var p := Vector3(lerpf(half_w, -half_w, t), y, z)
		if i > 0:
			k._quad_to(last, p, Vector3(p.x, -40, z), Vector3(last.x, -40, z), Vector3.FORWARD, color)
		last = p


## 떠다니는 도깨비불 하나 (높이 1 남짓)
static func wisp(color: Color) -> ArrayMesh:
	var k := ForgeKit.new()
	k.use(ForgeKit.GLOW).horn([Vector3(0, -0.4, 0), Vector3(0, -0.18, 0), Vector3(0.03, 0.22, 0), Vector3(-0.05, 0.75, 0)], [0.12, 0.3, 0.2, 0.0], color, 7, 2)
	k.horn([Vector3(0.12, -0.1, 0), Vector3(0.3, 0.15, 0), Vector3(0.26, 0.42, 0)], [0.16, 0.1, 0.0], color.lightened(0.3), 6, 2)
	k.horn([Vector3(-0.12, -0.12, 0), Vector3(-0.28, 0.08, 0), Vector3(-0.3, 0.32, 0)], [0.15, 0.09, 0.0], color.lightened(0.3), 6, 2)
	return k.commit()
