@tool
class_name RailBuilder
extends RefCounted
## 트랙 양옆의 가드레일. 테마에 따라 금속 난간·나무 울타리·네온 난간으로 바뀐다.

const NEON_LEFT := Color("2ff0ff")
const NEON_RIGHT := Color("ff4fd8")


static func add_rails(root: Node3D, track: Track, count: int) -> void:
	match track.theme.rail:
		TrackTheme.Rail.METAL:
			_metal(root, track, count)
		TrackTheme.Rail.WOOD:
			_wood(root, track)
		TrackTheme.Rail.NEON:
			_neon(root, track, count)


static func _metal(root: Node3D, track: Track, count: int) -> void:
	var k := MeshKit.new().use_kind(Surfaces.Kind.METAL)
	var rail := track.theme.rail_color
	var post := track.theme.post_color
	# W자 가드레일 단면: [안쪽으로 튀어나온 정도, 높이]
	var profile: Array[Vector2] = [Vector2(0, 0.42), Vector2(0.12, 0.5), Vector2(0.02, 0.64), Vector2(0.12, 0.78), Vector2(0, 0.88)]
	var step := track.length / count
	for i in count:
		var a := i * step
		var b := (i + 1) * step
		for s: float in [-1.0, 1.0]:
			var base := s * track.wall_lateral
			var behind := track.point((a + b) * 0.5, base + s * 2.0, 0.64)
			for j in profile.size() - 1:
				var p := profile[j]
				var q := profile[j + 1]
				k.quad_out(track.point(a, base - s * p.x, p.y), track.point(b, base - s * p.x, p.y), track.point(b, base - s * q.x, q.y),
					track.point(a, base - s * q.x, q.y), behind, rail if j % 2 == 0 else rail.lightened(0.18))
			k.quad_out(track.point(a, base, 0.42), track.point(b, base, 0.42), track.point(b, base, 0.88), track.point(a, base, 0.88),
				track.point(a, base - s * 2.0, 0.64), post)
			if i % 2 == 0:
				var at := track.surface_transform(a, base + s * 0.1)
				k.box(at.translated_local(Vector3(0, 0.35, 0)), Vector3(0.1, 1.05, 0.18), post)
				k.box(at.translated_local(Vector3(-s * 0.13, 0.64, 0)), Vector3(0.05, 0.09, 0.09), post.darkened(0.2)) # 볼트
				# 기둥머리의 반사판. 왼쪽은 노랑, 오른쪽은 빨강
				k.use_kind(Surfaces.Kind.GLASS).box(at.translated_local(Vector3(-s * 0.02, 0.97, 0)), Vector3(0.12, 0.13, 0.05), Color("ffb52e") if s < 0.0 else Color("ff4b3a"))
				k.use_kind(Surfaces.Kind.METAL)
	RoadBuilder.add_mesh(root, k.commit(), "Guardrail")


static func _wood(root: Node3D, track: Track) -> void:
	var k := MeshKit.new().use_kind(Surfaces.Kind.WOOD)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var theme := track.theme
	var spans := int(track.length / 4.0)
	var step := track.length / spans
	for i in spans:
		var a := i * step
		var b := (i + 1) * step
		for s: float in [-1.0, 1.0]:
			var base := s * (track.wall_lateral + 0.15)
			var tone := theme.post_color.lightened(rng.randf() * 0.1)
			var post := Transform3D(Basis(Vector3.UP, track.yaw_at(a) + rng.randf_range(-0.12, 0.12)), track.point(a, base))
			k.box(post.translated_local(Vector3(0, 0.45, 0)), Vector3(0.36, 1.7, 0.36), tone)
			if theme.ground == TrackTheme.Ground.SNOW:
				k.use_kind(Surfaces.Kind.SNOW).box(post.translated_local(Vector3(0, 1.37, 0)), Vector3(0.44, 0.16, 0.44), theme.post_cap)
				k.use_kind(Surfaces.Kind.WOOD)
			else: # 비가 흘러내리게 깎은 기둥머리
				k.cone(post * Vector3(0, 1.29, 0), post * Vector3(0, 1.5, 0), 0.3, 0.06, 4, theme.post_cap, PI * 0.25 + track.yaw_at(a))
			for h: float in [0.5, 0.98]:
				var p := track.point(a, base - s * 0.12, h + rng.randf_range(-0.05, 0.05))
				var q := track.point(b, base - s * 0.12, h + rng.randf_range(-0.05, 0.05))
				_beam(k, p, q, Vector2(0.1, 0.22), theme.rail_color.lightened(rng.randf() * 0.12))
				if theme.ground == TrackTheme.Ground.SNOW and h > 0.6: # 가로대 위에 얹힌 눈
					k.use_kind(Surfaces.Kind.SNOW)
					_beam(k, p + Vector3.UP * 0.13, q + Vector3.UP * 0.13, Vector2(0.13, 0.07), theme.post_cap)
					k.use_kind(Surfaces.Kind.WOOD)
	RoadBuilder.add_mesh(root, k.commit(), "Fence")


static func _beam(k: MeshKit, p: Vector3, q: Vector3, size: Vector2, color: Color) -> void:
	var xf := Transform3D(Basis.looking_at(q - p), (p + q) * 0.5)
	k.box(xf, Vector3(size.x, size.y, p.distance_to(q) + 0.1), color)


static func _neon(root: Node3D, track: Track, count: int) -> void:
	var wall := MeshKit.new().use_kind(Surfaces.Kind.CONCRETE)
	var glow := MeshKit.new()
	var step := track.length / count
	var concrete := track.theme.rail_color
	for i in count:
		var a := i * step
		var b := (i + 1) * step
		for s: float in [-1.0, 1.0]:
			var base := s * track.wall_lateral
			var out := base + s * 0.5
			var c := track.point((a + b) * 0.5, base + s * 0.25, 0.3)
			wall.quad_out(track.point(a, base), track.point(b, base), track.point(b, base + s * 0.12, 0.72), track.point(a, base + s * 0.12, 0.72), c, concrete)
			wall.quad_out(track.point(a, base + s * 0.12, 0.72), track.point(b, base + s * 0.12, 0.72), track.point(b, out, 0.72), track.point(a, out, 0.72), c, concrete.lightened(0.15))
			wall.quad_out(track.point(a, out, 0.72), track.point(b, out, 0.72), track.point(b, out, -0.4), track.point(a, out, -0.4), c, concrete)
			# 난간 위를 따라 흐르는 네온관
			var tube := NEON_LEFT if s < 0.0 else NEON_RIGHT
			_beam(glow, track.point(a, base + s * 0.28, 1.05), track.point(b, base + s * 0.28, 1.05), Vector2(0.13, 0.13), tube)
			_beam(glow, track.point(a, base - s * 0.02, 0.36), track.point(b, base - s * 0.02, 0.36), Vector2(0.05, 0.09), tube)
			if i % 2 == 0:
				wall.box(track.surface_transform(a, base + s * 0.28).translated_local(Vector3(0, 0.85, 0)), Vector3(0.12, 0.4, 0.12), concrete)
	RoadBuilder.add_mesh(root, wall.commit(), "Barrier")
	RoadBuilder.add_mesh(root, glow.commit(MeshKit.glow_material()), "NeonTubes", false)
