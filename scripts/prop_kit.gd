@tool
class_name PropKit
extends RefCounted
## 여러 트랙이 함께 쓰는 배경 소품 메시: 나무·덤불·바위·풀·집.

## 침엽수. greens 는 아래에서 위 순서. snow 를 주면 층마다 눈이 쌓인다.
static func pine(greens: Array[Color], trunk: Color, snow := Color.TRANSPARENT) -> ArrayMesh:
	var k := MeshKit.new()
	k.cone(Vector3.ZERO, Vector3(0, 2.0, 0), 0.38, 0.28, 6, trunk)
	for i in greens.size():
		var y := 1.4 + i * 1.55
		var r := 2.3 - i * 0.5
		var last := i == greens.size() - 1
		k.cone(Vector3(0, y, 0), Vector3(0, y + 2.5, 0), r, 0.0 if last else r * 0.22, 7, greens[i], i * 0.5)
		if snow.a > 0.0:
			# 가지 위에 얹힌 눈: 같은 원뿔을 조금 작고 높게 겹친다
			k.cone(Vector3(0, y + 0.55, 0), Vector3(0, y + 2.75, 0), r * 0.86, 0.0 if last else r * 0.16, 7, snow, i * 0.5 + 0.25)
	return k.commit()


## 잎이 풍성한 단풍나무
static func maple(leaves: Color, trunk: Color, seed_value: int) -> ArrayMesh:
	var k := MeshKit.new()
	k.cone(Vector3(0, -0.6, 0), Vector3(0.1, 3.6, 0), 0.48, 0.3, 6, trunk)
	k.cone(Vector3(0.05, 2.4, 0), Vector3(1.3, 4.0, 0.5), 0.2, 0.1, 5, trunk)
	k.cone(Vector3(0.05, 2.7, 0), Vector3(-1.2, 4.2, -0.5), 0.2, 0.1, 5, trunk)
	var tops: Array = [[0.0, 5.3, 0.0, 2.7, 2.1], [1.7, 4.3, 0.7, 1.8, 1.5], [-1.6, 4.5, -0.7, 1.9, 1.5], [0.2, 7.0, -0.1, 1.8, 1.5], [-0.3, 4.4, 1.6, 1.5, 1.2]]
	for i in tops.size():
		var t: Array = tops[i]
		var tone := leaves.darkened(0.06 * (i % 3)) if i % 2 else leaves.lightened(0.05)
		k.blob(Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[3]), tone, 4, 7, 0.17, seed_value + i, -1.0, Basis(), 0.13)
	return k.commit()


static func bush(a: Color, b: Color) -> ArrayMesh:
	var k := MeshKit.new()
	k.blob(Vector3(0, 0.5, 0), Vector3(1.2, 0.85, 1.1), a, 4, 7, 0.12, 2, -1.0, Basis(), 0.08)
	k.blob(Vector3(0.95, 0.35, 0.3), Vector3(0.8, 0.6, 0.8), b, 4, 7, 0.12, 3, -1.0, Basis(), 0.08)
	return k.commit()


## cap 을 주면 바위 위에 눈·이끼를 얹는다
static func rock(a: Color, b: Color, cap := Color.TRANSPARENT) -> ArrayMesh:
	var k := MeshKit.new()
	k.blob(Vector3(0, 0.6, 0), Vector3(1.7, 1.3, 1.4), a, 5, 7, 0.16, 5, -1.0, Basis(), 0.07)
	k.blob(Vector3(1.5, 0.3, 0.5), Vector3(0.9, 0.7, 0.8), b, 4, 6, 0.16, 6, -1.0, Basis(), 0.07)
	if cap.a > 0.0:
		k.blob(Vector3(-0.05, 1.35, 0), Vector3(1.4, 0.62, 1.15), cap, 4, 7, 0.1, 7, -0.25)
		k.blob(Vector3(1.5, 0.72, 0.5), Vector3(0.72, 0.36, 0.64), cap, 4, 6, 0.1, 8, -0.25)
	return k.commit()


static func grass_tuft(a: Color, b: Color) -> ArrayMesh:
	var k := MeshKit.new()
	for i in 5:
		var angle := TAU * i / 5.0
		var root := Vector3(cos(angle), 0, sin(angle)) * 0.14
		var tip := Vector3(cos(angle) * 0.34, 0.5 + 0.12 * (i % 2), sin(angle) * 0.34)
		var side := Vector3(-sin(angle), 0, cos(angle)) * 0.07
		k.tri(root - side, tip, root + side, a)
		k.tri(root + side, tip, root - side, b)
	return k.commit()


## 맞배지붕 집. xf 의 원점 = 바닥 가운데, 문은 -Z 쪽.
static func add_house(k: MeshKit, xf: Transform3D, size: Vector3, wall: Color, roof: Color, door: Color, window: Color, snow := Color.TRANSPARENT) -> void:
	var h := size * 0.5
	k.box(xf.translated_local(Vector3(0, h.y, 0)), size, wall)
	k.box(xf.translated_local(Vector3(0, 1.2, -h.z - 0.04)), Vector3(1.2, 2.4, 0.15), door)
	for x: float in [-h.x * 0.6, h.x * 0.6]:
		k.box(xf.translated_local(Vector3(x, h.y * 1.15, -h.z - 0.04)), Vector3(0.95, 0.95, 0.12), window)
	var eave := size.y
	var ridge := size.y + h.z * 0.95
	var inside := xf * Vector3(0, h.y, 0)
	for s: float in [-1.0, 1.0]:
		k.quad_out(xf * Vector3(-h.x - 0.5, eave - 0.2, s * (h.z + 0.5)), xf * Vector3(h.x + 0.5, eave - 0.2, s * (h.z + 0.5)),
			xf * Vector3(h.x + 0.5, ridge, 0), xf * Vector3(-h.x - 0.5, ridge, 0), inside, roof)
		if snow.a > 0.0:
			var slope := atan2(ridge - eave, h.z + 0.5)
			var tilt := Transform3D(Basis(Vector3.RIGHT, s * slope), Vector3(0, (eave + ridge) * 0.5 + 0.12, s * (h.z + 0.5) * 0.5))
			k.box(xf * tilt, Vector3(size.x + 1.3, 0.36, Vector2(ridge - eave, h.z + 0.5).length() + 0.3), snow)
		k.tri_out(xf * Vector3(s * h.x, eave, -h.z), xf * Vector3(s * h.x, eave, h.z), xf * Vector3(s * h.x, ridge - 0.2, 0), inside, wall.darkened(0.05))
