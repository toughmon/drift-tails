class_name MischiefCloud
extends Node3D
## 심술 먹구름. 선두에게 날아가 머리 위에서 비를 뿌린다. 비를 맞는 동안 조금 느려진다.

const FLY_TIME := 0.8
const RAIN_TIME := 3.0
const RAIN_POWER := 0.86
const HEIGHT := 4.5 ## 앞길을 가리지 않는 높이

var thrower: Kart
var target: Kart

var _age := 0.0
var _raining := false
var _start := Vector3.ZERO
var _rain: GPUParticles3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_start = thrower.global_position + Vector3.UP * 2.5
	var body := MeshInstance3D.new()
	body.mesh = ItemKit.cloud()
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	_rain = _make_rain()
	add_child(_rain)
	_process(0.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if not _raining:
		if _age < FLY_TIME:
			return
		_raining = true
		_age = 0.0
		_rain.emitting = true
		if target.finished or not target.hit_slow(Kart.Hit.RAIN, RAIN_TIME, RAIN_POWER):
			_age = RAIN_TIME - 0.4 # 막히면 금세 흩어진다
	elif _age > RAIN_TIME:
		queue_free()


func _process(_delta: float) -> void:
	var over := target.get_global_transform_interpolated()
	var home := over.origin + Vector3.UP * HEIGHT
	var size := 1.0
	if _raining:
		size = clampf((RAIN_TIME - _age) / 0.35, 0.01, 1.0)
		_rain.emitting = _age < RAIN_TIME - 0.4
	else:
		var t := clampf(_age / FLY_TIME, 0.0, 1.0)
		home = _start.lerp(home, t * t * (3.0 - 2.0 * t)) + Vector3.UP * sin(PI * t) * 3.0
		size = 0.4 + 0.6 * t
	var bob := sin(Time.get_ticks_msec() * 0.006) * 0.08
	global_transform = Transform3D(Basis(Vector3.UP, over.basis.get_euler().y).scaled(Vector3.ONE * size), home + Vector3.UP * bob)


func _make_rain() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 34
	p.lifetime = 0.42
	p.local_coords = true
	p.emitting = false
	p.position.y = -0.5
	p.visibility_aabb = AABB(Vector3(-2, -5, -2), Vector3(4, 6, 4))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(1.0, 0.1, 0.7)
	mat.direction = Vector3.DOWN
	mat.spread = 2.0
	mat.initial_velocity_min = 8.0
	mat.initial_velocity_max = 9.5
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.7
	mat.scale_max = 1.1
	p.process_material = mat
	p.draw_pass_1 = ItemKit.drop()
	return p
