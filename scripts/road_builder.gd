@tool
class_name RoadBuilder
extends RefCounted
## Track 의 중심선을 따라 도로·연석·갓길 메시와 충돌체를 만든다.
## 보이는 메시는 종류별로 합쳐서 드로우콜을 아낀다.

const SEGMENT := 3.0
const WALL_HEIGHT := 7.0
const DECK_THICKNESS := 1.4


static func build(track: Track) -> Node3D:
	var root := Node3D.new()
	var count := int(track.length / SEGMENT)
	_add_surface(root, track, count)
	_add_start_line(root, track)
	_add_planks(root, track)
	_add_supports(root, track)
	_add_slippery(root, track)
	_add_boost_pads(root, track)
	RailBuilder.add_rails(root, track, count)
	for zone in track.tunnels:
		TunnelBuilder.add_tunnel(root, track, zone)
	_add_collision(root, track, count)
	return root


static func add_mesh(root: Node3D, mesh: Mesh, node_name: String, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


# --- 도로 표면 --------------------------------------------------------------

static func _add_surface(root: Node3D, track: Track, count: int) -> void:
	var theme := track.theme
	var tar := MeshKit.new() # 아스팔트와 차선
	var side := MeshKit.new() # 연석·갓길·옆면
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var road := track.road_half_width
	var kerb := road + track.kerb_width
	var edge := track.wall_lateral + 0.6
	# [가로 위치, 높이] — 왼쪽 끝에서 오른쪽 끝까지
	var cols: Array[Vector2] = [
		Vector2(-edge - 2.6, -3.0), Vector2(-edge, 0.0), Vector2(-kerb, 0.0), Vector2(-kerb + 0.15, 0.1),
		Vector2(-road, 0.05), Vector2(-road, 0.0), Vector2(-road + 0.45, 0.0), Vector2(-road + 0.75, 0.0),
		Vector2(-0.14, 0.0), Vector2(0.14, 0.0),
		Vector2(road - 0.75, 0.0), Vector2(road - 0.45, 0.0), Vector2(road, 0.0), Vector2(road, 0.05),
		Vector2(kerb - 0.15, 0.1), Vector2(kerb, 0.0), Vector2(edge, 0.0), Vector2(edge + 2.6, -3.0),
	]
	var step := track.length / count
	for i in count:
		var a := i * step
		var b := (i + 1) * step
		var deck := track.is_deck((a + b) * 0.5)
		var asphalt := theme.asphalt.lightened(rng.randf() * 0.035)
		var kerb_color := theme.kerb_a if i % 2 == 0 else theme.kerb_b
		var dash := theme.line if i % 4 < 2 else asphalt
		for c in cols.size() - 1:
			var color := asphalt
			var kit := tar
			match c:
				0, 16:
					if deck:
						continue
					color = theme.skirt.lerp(theme.shoulder_a, 0.35 + rng.randf() * 0.2)
					kit = side
				1, 15:
					color = theme.shoulder_a.lerp(theme.shoulder_b, rng.randf())
					if deck and not theme.elevated:
						color = theme.plank.darkened(rng.randf() * 0.18)
					kit = side
				2, 3, 4, 12, 13, 14:
					color = kerb_color
					kit = side
				6, 10:
					color = theme.line
				8:
					color = dash
			var l := cols[c]
			var r := cols[c + 1]
			kit.quad_uv(track.point(a, l.x, l.y), track.point(b, l.x, l.y), track.point(b, r.x, r.y), track.point(a, r.x, r.y), color,
				Vector2(l.x, a), Vector2(l.x, b), Vector2(r.x, b), Vector2(r.x, a))
		if deck:
			_deck_sides(side, track, a, b, edge)
	side.uvs.clear() # 갓길은 색만 쓴다
	var tar_material: ShaderMaterial = null
	if theme.wet:
		tar_material = ShaderMaterial.new()
		tar_material.shader = preload("res://shaders/wet_road.gdshader")
		tar_material.set_shader_parameter(&"left_light", RailBuilder.NEON_LEFT)
		tar_material.set_shader_parameter(&"right_light", RailBuilder.NEON_RIGHT)
		tar_material.set_shader_parameter(&"half_width", road)
	add_mesh(root, tar.commit(tar_material), "Asphalt", false)
	add_mesh(root, side.commit(), "Shoulders", track.theme.elevated or not track.bridges.is_empty())


## 다리·고가도로의 옆면과 밑면
static func _deck_sides(k: MeshKit, track: Track, a: float, b: float, edge: float) -> void:
	var color := track.theme.skirt
	var d := -DECK_THICKNESS
	for s: float in [-1.0, 1.0]:
		var e := s * edge
		k.quad_out(track.point(a, e), track.point(b, e), track.point(b, e, d), track.point(a, e, d), track.point(a, 0, d * 0.5), color)
	var under := color.darkened(0.25)
	k.quad(track.point(a, edge, d), track.point(b, edge, d), track.point(b, -edge, d), track.point(a, -edge, d), under)


static func _add_start_line(root: Node3D, track: Track) -> void:
	var k := MeshKit.new()
	var cell := 1.0
	var columns := int(track.road_half_width * 2.0 / cell)
	for row in 3:
		for c in columns:
			var x := -track.road_half_width + c * cell
			var a := row * cell
			k.quad(track.point(a, x, 0.03), track.point(a + cell, x, 0.03), track.point(a + cell, x + cell, 0.03),
				track.point(a, x + cell, 0.03), Color("f4f2ea") if (row + c) % 2 == 0 else Color("26272c"))
	add_mesh(root, k.commit(), "StartLine", false)


# --- 다리 ------------------------------------------------------------------

## 다리 앞뒤에 가로로 깔린 나무판
static func _add_planks(root: Node3D, track: Track) -> void:
	if track.bridges.is_empty():
		return
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var half := track.wall_lateral
	for zone in track.bridges:
		for start: float in [zone.x - 1.0, zone.y - 3.0]:
			for i in 5:
				var a := start + i * 0.82
				var color := track.theme.plank.lightened(rng.randf() * 0.16)
				k.quad(track.point(a, -half, 0.035), track.point(a + 0.76, -half, 0.035), track.point(a + 0.76, half, 0.035),
					track.point(a, half, 0.035), color)
	add_mesh(root, k.commit(), "Planks", false)


static func _add_supports(root: Node3D, track: Track) -> void:
	var k := MeshKit.new()
	if track.theme.elevated:
		_concrete_pillars(k, track)
	for zone in track.bridges:
		_wooden_trestles(k, track, zone)
	if not k.verts.is_empty():
		add_mesh(root, k.commit(), "Supports")


static func _wooden_trestles(k: MeshKit, track: Track, zone: Vector2) -> void:
	var wood := track.theme.plank.darkened(0.2)
	var half := track.wall_lateral - 0.4
	var spans := maxi(int((zone.y - zone.x) / 7.0), 2)
	for i in spans + 1:
		var at := lerpf(zone.x, zone.y, float(i) / spans)
		var xf := track.surface_transform(at)
		var flat := Transform3D(Basis(Vector3.UP, track.yaw_at(at)), xf.origin)
		for x: float in [-half, 0.0, half]:
			k.box(flat.translated_local(Vector3(x, -8.4, 0)), Vector3(0.7, 14.0, 0.7), wood)
		k.box(flat.translated_local(Vector3(0, -1.9, 0)), Vector3(half * 2.0 + 1.4, 0.7, 0.8), wood.lightened(0.08))
		for s: float in [-1.0, 1.0]:
			var brace := flat.translated_local(Vector3(s * half * 0.5, -5.0, 0)) * Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3.ZERO)
			k.box(brace, Vector3(half * 1.05, 0.4, 0.4), wood)


static func _concrete_pillars(k: MeshKit, track: Track) -> void:
	var color := track.theme.skirt.lightened(0.06)
	var at := 18.0
	while at < track.length - 10.0:
		var top := track.position_at(at)
		if _is_clear_below(track, at):
			var flat := Transform3D(Basis(Vector3.UP, track.yaw_at(at)), top)
			var h := top.y - DECK_THICKNESS
			k.box(flat.translated_local(Vector3(0, -DECK_THICKNESS - 0.9, 0)), Vector3(18.0, 1.8, 2.6), color)
			for s: float in [-1.0, 1.0]:
				k.cone(top + track.right_at(at) * s * 5.0 - Vector3.UP * top.y, top + track.right_at(at) * s * 5.0 - Vector3.UP * (top.y - h + 1.0),
					1.5, 1.2, 8, color)
		at += 34.0


## 바로 아래로 다른 도로가 지나가면 기둥을 세우지 않는다
static func _is_clear_below(track: Track, at: float) -> bool:
	var p := track.position_at(at)
	for i in int(track.length / 6.0):
		var other := i * 6.0
		var apart := absf(wrapf(other - at, -track.length * 0.5, track.length * 0.5))
		if apart < 60.0:
			continue
		var q := track.position_at(other)
		if q.y < p.y and Vector2(q.x - p.x, q.z - p.z).length() < track.wall_lateral + 9.0:
			return false
	return true


# --- 미끄러운 구간 ------------------------------------------------------------

static func _add_slippery(root: Node3D, track: Track) -> void:
	for zone in track.slippery_zones:
		if track.theme.patch == TrackTheme.Patch.ICE:
			_add_ice(root, track, zone)
		else:
			_add_leaves(root, track, zone)


static func _add_ice(root: Node3D, track: Track, zone: Vector2) -> void:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(zone.x)
	var rows := int((zone.y - zone.x) / 2.5)
	var cols := 7
	var grid: Array[PackedVector3Array] = []
	for r in rows + 1:
		var t := float(r) / rows
		# 양 끝이 둥글게 좁아지는 얼음판
		var half := (track.road_half_width - 0.9) * sqrt(maxf(sin(PI * clampf(t, 0.02, 0.98)), 0.0)) * rng.randf_range(0.9, 1.03)
		var row := PackedVector3Array()
		for c in cols + 1:
			var x := lerpf(-half, half, float(c) / cols)
			if c > 0 and c < cols:
				x += rng.randf_range(-0.5, 0.5)
			row.append(track.point(lerpf(zone.x, zone.y, t) + (rng.randf_range(-0.7, 0.7) if r > 0 and r < rows else 0.0), x, 0.035))
		grid.append(row)
	for r in rows:
		for c in cols:
			var color := Color("a9dcf2").lerp(Color("e2f6ff"), rng.randf())
			k.tri(grid[r][c], grid[r + 1][c], grid[r + 1][c + 1], color)
			k.tri(grid[r][c], grid[r + 1][c + 1], grid[r][c + 1], color.darkened(rng.randf() * 0.06))
	var mat := MeshKit.shared_material().duplicate() as StandardMaterial3D
	mat.roughness = 0.08
	mat.metallic_specular = 0.9
	add_mesh(root, k.commit(mat), "Ice", false)


static func _add_leaves(root: Node3D, track: Track, zone: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(zone.x)
	var colors: Array[Color] = [Color("e2571e"), Color("f08a24"), Color("c9302a"), Color("f5b23a")]
	var spots: Array[Transform3D] = []
	var tints := PackedColorArray()
	for i in int((zone.y - zone.x) * 26.0):
		var t := rng.randf()
		var spread := track.road_half_width * lerpf(0.55, 1.0, sin(PI * t))
		var at := lerpf(zone.x, zone.y, t)
		var s := rng.randf_range(0.55, 1.25)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.22))
		spots.append(Transform3D(b.scaled(Vector3.ONE * s), track.point(at, rng.randf_range(-spread, spread), 0.05 + rng.randf() * 0.04)))
		tints.append(colors[rng.randi() % colors.size()])
	var node := MultiMeshInstance3D.new()
	node.name = "Leaves"
	node.multimesh = MeshKit.multimesh(leaf_mesh(), spots, tints)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


## 단풍잎 한 장 (양면). 색은 인스턴스마다 곱해진다.
static func leaf_mesh(size := 0.42) -> ArrayMesh:
	var k := MeshKit.new()
	var tips := 5
	for i in tips:
		var a := TAU * i / tips
		var tip := Vector3(sin(a), 0, -cos(a)) * size * (1.0 if i % 2 == 0 else 0.8)
		var l := Vector3(sin(a - 0.5), 0.06, -cos(a - 0.5)) * size * 0.42
		var r := Vector3(sin(a + 0.5), 0.06, -cos(a + 0.5)) * size * 0.42
		var shade := Color.WHITE.darkened(0.12 * (i % 2))
		k.tri(Vector3.ZERO, l, tip, shade)
		k.tri(Vector3.ZERO, tip, r, shade)
	var mat := MeshKit.shared_material().duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return k.commit(mat)


# --- 부스트 패드 --------------------------------------------------------------

static func _add_boost_pads(root: Node3D, track: Track) -> void:
	if track.boost_pads.is_empty():
		return
	var k := MeshKit.new()
	var frame := MeshKit.new()
	var steps := 4
	for pad in track.boost_pads:
		for i in steps:
			var t0 := float(i) / steps
			var t1 := float(i + 1) / steps
			var a := pad.x + t0 * Track.PAD_LENGTH
			var b := pad.x + t1 * Track.PAD_LENGTH
			var l := pad.y - Track.PAD_HALF_WIDTH
			var r := pad.y + Track.PAD_HALF_WIDTH
			k.quad_uv(track.point(a, l, 0.06), track.point(b, l, 0.06), track.point(b, r, 0.06), track.point(a, r, 0.06), Color.WHITE,
				Vector2(0, t0), Vector2(0, t1), Vector2(1, t1), Vector2(1, t0))
			for s: float in [l - 0.12, r + 0.12]:
				frame.box(track.surface_transform((a + b) * 0.5, s).translated_local(Vector3(0, 0.05, 0)), Vector3(0.24, 0.14, b - a), Color("d9871f"))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/boost_pad.gdshader")
	add_mesh(root, k.commit(mat), "BoostPads", false)
	add_mesh(root, frame.commit(MeshKit.glow_material()), "BoostPadFrames", false)


# --- 충돌체 -----------------------------------------------------------------

static func _add_collision(root: Node3D, track: Track, count: int) -> void:
	var kerb := track.road_half_width + track.kerb_width
	var outer := track.wall_lateral + 2.0
	var slippery := &"ice" if track.theme.patch == TrackTheme.Patch.ICE else &"leaves"
	# 지면 종류별로 충돌체를 나누고 "surface" 메타데이터로 구분한다
	var faces: Dictionary[StringName, PackedVector3Array] = {&"asphalt": PackedVector3Array(), &"grass": PackedVector3Array(), slippery: PackedVector3Array()}
	var walls := PackedVector3Array()
	var step := track.length / count
	for i in count:
		var a := i * step
		var b := (i + 1) * step
		var mid := (a + b) * 0.5
		var road_kind := slippery if Track.in_zone(track.slippery_zones, mid) else &"asphalt"
		var side_kind := &"asphalt" if Track.in_zone(track.bridges, mid) else &"grass"
		_strip(faces[road_kind], track.point(a, -kerb), track.point(b, -kerb), track.point(b, kerb), track.point(a, kerb))
		for s: float in [-1.0, 1.0]:
			_strip(faces[side_kind], track.point(a, s * kerb), track.point(b, s * kerb), track.point(b, s * outer), track.point(a, s * outer))
			var w := s * track.wall_lateral
			_strip(walls, track.point(a, w, -2.0), track.point(b, w, -2.0), track.point(b, w, WALL_HEIGHT), track.point(a, w, WALL_HEIGHT))
	for kind: StringName in faces:
		if not faces[kind].is_empty():
			_body(root, String(kind).capitalize(), faces[kind], 1, kind)
	_body(root, "Walls", walls, 2, &"wall")


static func _strip(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	out.append_array([a, b, c, a, c, d])


static func _body(root: Node3D, body_name: String, faces: PackedVector3Array, layer: int, surface: StringName) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var col := CollisionShape3D.new()
	col.shape = shape
	var body := StaticBody3D.new()
	body.name = body_name + "Body"
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta(&"surface", surface)
	body.add_child(col)
	root.add_child(body)
