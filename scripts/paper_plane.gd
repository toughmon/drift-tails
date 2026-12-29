class_name PaperPlane
extends Node3D
## 종이비행기. 길을 따라 날아가 바로 앞 순위 카트를 0.8초 느리게 한다.
## 트랙 오프셋 위에서 움직이므로 벽이나 언덕에 걸리지 않는다.

const SPEED := 54.0
const LIFETIME := 9.0
const NO_TARGET_LIFETIME := 1.6
const SLOW_TIME := 0.8
const SLOW_POWER := 0.6

var track: Track
var thrower: Kart
var target: Kart

var _progress := 0.0
var _lateral := 0.0
var _age := 0.0

static var _mesh: ArrayMesh


func _ready() -> void:
	add_to_group(&"missile")
	_progress = thrower.progress + 1.5
	_lateral = thrower.lateral
	var mi := MeshInstance3D.new()
	mi.mesh = _get_mesh()
	mi.scale = Vector3.ONE * 2.3
	mi.rotation.x = 0.35 # 뒤에서 봐도 날개가 보이게 코를 살짝 든다
	add_child(mi)
	add_child(_make_dash_trail())
	_place()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_age += delta
	_progress += SPEED * delta
	if target:
		_lateral = move_toward(_lateral, target.lateral, 12.0 * delta)
		if target.finished or _age > LIFETIME:
			queue_free()
			return
		if _progress >= target.progress - 0.8:
			target.hit_slow(Kart.Hit.PLANE, SLOW_TIME, SLOW_POWER)
			queue_free()
			return
	elif _age > NO_TARGET_LIFETIME:
		queue_free()
		return
	_place()


## 징 소리에 날려 간다
func burst() -> void:
	queue_free()


func _place() -> void:
	var at := fposmod(_progress, track.length)
	var pos := track.position_at(at) + track.right_at(at) * _lateral
	pos.y += 2.0 + sin(_age * 7.0) * 0.25
	global_transform = Transform3D(Basis(Vector3.UP, track.yaw_at(at)) * Basis(Vector3.BACK, sin(_age * 5.0) * 0.3), pos)


static func _get_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var k := MeshKit.new()
	var nose := Vector3(0, 0, -0.85)
	var keel := Vector3(0, -0.28, 0.45)
	for s: float in [-1.0, 1.0]:
		var wing := Vector3(s * 0.62, 0.1, 0.5)
		var root := Vector3(s * 0.09, 0.04, 0.45)
		for flip in 2: # 얇은 종이라 양면을 다 만든다
			var a := root if flip else wing
			var b := wing if flip else root
			k.tri(nose, a, b, Color("fbfaf6"))
			var c := keel if flip else root
			var d := root if flip else keel
			k.tri(nose, c, d, Color("dcdad4"))
		k.blob(wing + Vector3(-s * 0.04, 0, -0.05), Vector3(0.09, 0.03, 0.09), Color("e2483d"), 4, 6)
	k.blob(nose + Vector3(0, 0, 0.06), Vector3(0.05, 0.05, 0.1), Color("e2483d"), 4, 6)
	_mesh = k.commit()
	return _mesh


func _make_dash_trail() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 12
	p.lifetime = 0.5
	p.fixed_fps = 0
	p.interpolate = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3.ONE * -50, Vector3.ONE * 100)
	var mat := ParticleProcessMaterial.new()
	mat.gravity = Vector3.ZERO
	mat.initial_velocity_max = 0.0
	mat.spread = 0.0
	mat.scale_min = 0.9
	mat.color = Color("ff8a2a")
	p.process_material = mat
	var dash := BoxMesh.new()
	dash.size = Vector3(0.11, 0.11, 0.8)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.vertex_color_use_as_albedo = true
	dm.grow = true
	dash.material = dm
	p.draw_pass_1 = dash
	p.position = Vector3(0, 0, 0.8)
	return p
