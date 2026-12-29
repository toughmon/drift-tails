@tool
class_name ArchBuilder
extends RefCounted
## 출발·결승 아치. 트랙 분위기에 맞춰 네 가지 모양이 있다.

enum Style { COAST, WOOD, NEON, SNOW }

const DARK := Color("2a2b31")
const LIGHT := Color("f4f2ea")
const FLAGS: Array[Color] = [Color("e8574a"), Color("ffd23c"), Color("4fc79a"), Color("3f8fe0"), Color("f06ab0")]


static func build(half: float, style: Style) -> Node3D:
	var root := Node3D.new()
	var k := MeshKit.new()
	var glow := MeshKit.new()
	match style:
		Style.COAST:
			for s: float in [-1.0, 1.0]:
				k.box_at(Vector3(s * half, 3.6, 0), Vector3(1.3, 9.2, 1.3), Color("e8574a") if s < 0 else Color("3f8fe0"))
				k.box_at(Vector3(s * half, 8.4, 0), Vector3(1.7, 0.5, 1.7), LIGHT)
			_checker_banner(k, half, 7.0)
		Style.WOOD:
			_wood_gate(k, glow, half)
		Style.NEON:
			_neon_gate(k, glow, half)
		Style.SNOW:
			_checker_posts(k, half)
			_checker_banner(k, half, 8.2)
			_bunting(k, half, 7.0)
	RoadBuilder.add_mesh(root, k.commit(), "Gate")
	if not glow.verts.is_empty():
		RoadBuilder.add_mesh(root, glow.commit(MeshKit.glow_material()), "Lights", false)
	return root


static func _checker_banner(k: MeshKit, half: float, y: float) -> void:
	k.box_at(Vector3(0, y, 0), Vector3(half * 2.0, 2.1, 0.5), LIGHT)
	var cell := 0.7
	var columns := int(half * 2.0 / cell)
	for face: float in [-1.0, 1.0]:
		for row in 3:
			for c in columns:
				if (row + c) % 2 == 0:
					k.box_at(Vector3(-half + (c + 0.5) * cell, y - 0.7 + row * cell, face * 0.26), Vector3(cell, cell, 0.05), DARK)


static func _checker_posts(k: MeshKit, half: float) -> void:
	for s: float in [-1.0, 1.0]:
		k.use_kind(Surfaces.Kind.CONCRETE).box_at(Vector3(s * half, 0.2, 0), Vector3(2.6, 1.6, 2.6), Color("9aa2b0"))
		k.use_kind(Surfaces.Kind.PAINT)
		for row in 9:
			for c in 2:
				for d in 2:
					var color := Color("d8402f") if (row + c + d) % 2 == 0 else LIGHT
					k.box_at(Vector3(s * half + (c - 0.5) * 0.8, 1.4 + row * 0.9, (d - 0.5) * 0.8), Vector3(0.8, 0.9, 0.8), color)
		k.use_kind(Surfaces.Kind.SNOW).box_at(Vector3(s * half, 9.6, 0), Vector3(2.0, 0.4, 2.0), Color("f4f8fd"))
		k.use_kind(Surfaces.Kind.PAINT)


## 줄에 매단 색색 깃발
static func _bunting(k: MeshKit, half: float, y: float) -> void:
	var count := 22
	for i in count:
		var t := (i + 0.5) / count
		var x := lerpf(-half + 0.8, half - 0.8, t)
		var droop := sin(PI * t) * 1.1
		var top := Vector3(x, y - droop, 0)
		for flip: float in [-1.0, 1.0]:
			var a := top + Vector3(-0.42, 0, flip * 0.01)
			var b := top + Vector3(0.42, 0, flip * 0.01)
			var c := top + Vector3(0, -0.95, flip * 0.01)
			if flip > 0.0:
				k.tri(a, b, c, FLAGS[i % FLAGS.size()])
			else:
				k.tri(b, a, c, FLAGS[i % FLAGS.size()])


static func _wood_gate(k: MeshKit, glow: MeshKit, half: float) -> void:
	var wood := Color("8a5a30")
	k.use_kind(Surfaces.Kind.WOOD)
	for s: float in [-1.0, 1.0]:
		k.box_at(Vector3(s * half, 3.4, 0), Vector3(0.9, 9.4, 0.9), wood)
		k.use_kind(Surfaces.Kind.ROCK).box_at(Vector3(s * half, 0.3, 0), Vector3(1.8, 1.4, 1.8), Color("8d6f5e"))
		k.use_kind(Surfaces.Kind.WOOD)
		k.box(Transform3D(Basis(Vector3.BACK, s * 0.75), Vector3(s * (half - 1.5), 6.5, 0)), Vector3(0.45, 3.8, 0.45), wood.lightened(0.08))
		# 등불
		var lamp := Vector3(s * (half - 2.6), 5.5, 0)
		k.box_at(lamp + Vector3(0, 1.3, 0), Vector3(0.08, 1.2, 0.08), DARK)
		k.cone(lamp + Vector3(0, 0.55, 0), lamp + Vector3(0, 0.95, 0), 0.5, 0.1, 6, DARK)
		glow.box_at(lamp + Vector3(0, 0.15, 0), Vector3(0.5, 0.75, 0.5), Color("ffd27a"))
		k.box_at(lamp - Vector3(0, 0.3, 0), Vector3(0.6, 0.12, 0.6), DARK)
	k.box_at(Vector3(0, 8.0, 0), Vector3(half * 2.0 + 3.0, 0.9, 0.8), wood.lightened(0.05))
	k.use_kind(Surfaces.Kind.PAINT)
	# 늘어뜨린 체크무늬 천 다섯 장
	for i in 5:
		var x := (i - 2) * half * 0.36
		for row in 4:
			for c in 4:
				k.box_at(Vector3(x + (c - 1.5) * 0.52, 7.25 - row * 0.52, 0), Vector3(0.52, 0.52, 0.06), DARK if (row + c) % 2 == 0 else LIGHT)


static func _neon_gate(k: MeshKit, glow: MeshKit, half: float) -> void:
	var frame := Color("3a3560")
	k.use_kind(Surfaces.Kind.METAL)
	for s: float in [-1.0, 1.0]:
		k.box_at(Vector3(s * half, 4.0, 0), Vector3(1.0, 9.0, 1.0), frame)
		for z: float in [-0.52, 0.52]:
			glow.box_at(Vector3(s * half, 4.4, z), Vector3(0.22, 7.6, 0.06), RailBuilder.NEON_LEFT if s < 0 else RailBuilder.NEON_RIGHT)
	k.box_at(Vector3(0, 8.0, 0), Vector3(half * 2.0 + 1.0, 2.6, 0.7), frame)
	var cell := 0.74
	var columns := int(half * 2.0 / cell)
	for face: float in [-1.0, 1.0]:
		for row in 2:
			for c in columns:
				if (row + c) % 2 == 0:
					var t := float(c) / columns
					glow.box_at(Vector3(-half + (c + 0.5) * cell, 7.6 + row * cell, face * 0.37), Vector3(cell * 0.9, cell * 0.9, 0.05), RailBuilder.NEON_LEFT.lerp(RailBuilder.NEON_RIGHT, t))
		for y: float in [6.85, 9.15]:
			glow.box_at(Vector3(0, y, face * 0.37), Vector3(half * 2.0, 0.12, 0.06), Color.WHITE)
