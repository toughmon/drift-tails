class_name PartyFx
extends RefCounted
## 완주, 시상대, 아이템에서 같이 쓰는 잔치 이펙트: 색종이, 풍등, 불꽃놀이, 엽전, 부적.

const COLORS: Array[Color] = [Color("ff6b6b"), Color("ffd23c"), Color("4fe3b0"), Color("5cb8ff"), Color("ff8ad4"), Color("b48cff")]


## 위에서 흩날리는 색종이. extents = 뿌리는 상자의 절반 크기
static func confetti(amount: int, extents: Vector3) -> GPUParticles3D:
	var p := _emitter(amount, 5.0, 26.0)
	p.preprocess = 2.5
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = extents
	mat.direction = Vector3.DOWN
	mat.spread = 50.0
	mat.initial_velocity_min = 0.5
	mat.initial_velocity_max = 1.6
	mat.gravity = Vector3(0, -0.7, 0)
	mat.turbulence_enabled = true
	mat.turbulence_noise_strength = 1.6
	_flutter(mat)
	p.process_material = mat
	p.draw_pass_1 = _paper()
	return p


## 양쪽에서 팡 하고 솟는 색종이. 쏘아 올릴 방향(-Z 가 앞)을 노드의 회전으로 정한다.
static func popper(amount: int) -> GPUParticles3D:
	var p := _emitter(amount, 2.8, 26.0)
	p.one_shot = true
	p.explosiveness = 0.92
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0.5, -1)
	mat.spread = 24.0
	mat.initial_velocity_min = 9.0
	mat.initial_velocity_max = 19.0
	mat.gravity = Vector3(0, -7.0, 0)
	mat.damping_min = 3.0
	mat.damping_max = 6.0
	_flutter(mat)
	p.process_material = mat
	p.draw_pass_1 = _paper()
	return p


## 밤하늘로 떠오르는 풍등
static func sky_lanterns(amount: int, extents: Vector3) -> GPUParticles3D:
	var k := ForgeKit.new()
	k.use(ForgeKit.GLOW).tower([[-0.55, 0.3, 0.3], [0.3, 0.46, 0.46], [0.55, 0.3, 0.3]], Color("ff8a2e"))
	k.tower([[-0.6, 0.22, 0.22], [-0.5, 0.29, 0.29]], Color("fff0b0"))
	var p := _emitter(amount, 9.0, 40.0)
	p.preprocess = 9.0
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = extents
	mat.direction = Vector3.UP
	mat.spread = 7.0
	mat.initial_velocity_min = 1.3
	mat.initial_velocity_max = 2.3
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.8
	mat.scale_max = 1.35
	p.process_material = mat
	p.draw_pass_1 = k.commit(KartModel.material())
	return p


## 위로 와르르 쏟아지는 엽전. restart() 로 터뜨린다.
static func coins(amount: int) -> GPUParticles3D:
	var p := _burst(ItemKit.coin(), amount, 0.9, 38.0, Vector2(5.0, 9.5))
	p.process_material.gravity = Vector3(0, -17.0, 0)
	return p


## 사방으로 흩날리는 부적. restart() 로 터뜨린다.
static func talismans(amount: int) -> GPUParticles3D:
	var p := _burst(ItemKit.talisman(), amount, 0.8, 70.0, Vector2(2.0, 6.0))
	p.process_material.scale_min = 0.35
	p.process_material.scale_max = 0.55
	p.process_material.gravity = Vector3(0, -3.0, 0)
	return p


static func _burst(mesh: Mesh, amount: int, time: float, spread: float, pace: Vector2) -> GPUParticles3D:
	var p := _emitter(amount, time, 12.0)
	p.one_shot = true
	p.explosiveness = 0.9
	p.emitting = false
	p.local_coords = true # 카트와 함께 움직여야 카메라로 날아들지 않는다
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.6
	mat.direction = Vector3.UP
	mat.spread = spread
	mat.initial_velocity_min = pace.x
	mat.initial_velocity_max = pace.y
	mat.particle_flag_rotate_y = true
	mat.angle_max = 360.0
	mat.angular_velocity_min = -500.0
	mat.angular_velocity_max = 500.0
	mat.scale_min = 0.7
	mat.scale_max = 1.1
	p.process_material = mat
	p.draw_pass_1 = mesh
	return p


## 한 번 터지는 불꽃. restart() 로 터뜨린다.
static func firework() -> GPUParticles3D:
	var p := _emitter(70, 1.3, 14.0)
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3.UP
	mat.spread = 180.0
	mat.initial_velocity_min = 5.0
	mat.initial_velocity_max = 7.5
	mat.gravity = Vector3(0, -3.0, 0)
	mat.damping_min = 2.0
	mat.damping_max = 3.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	var tex := CurveTexture.new()
	tex.curve = shrink
	mat.scale_curve = tex
	p.process_material = mat
	p.draw_pass_1 = ShapeKit.star()
	return p


static func _emitter(amount: int, lifetime: float, reach: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.visibility_aabb = AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _flutter(mat: ParticleProcessMaterial) -> void:
	mat.particle_flag_rotate_y = true
	mat.angle_max = 360.0
	mat.angular_velocity_min = -400.0
	mat.angular_velocity_max = 400.0
	mat.scale_min = 0.7
	mat.scale_max = 1.3
	mat.color_initial_ramp = Weather._ramp(COLORS)


static func _paper() -> BoxMesh:
	var paper := BoxMesh.new()
	paper.size = Vector3(0.2, 0.13, 0.01)
	paper.material = _tinted()
	return paper


static func _tinted() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.6
	m.grow = true
	return m
