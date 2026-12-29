class_name RoadTrap
extends Node3D
## 길에 놓이는 웅덩이: 꿀(끈적하게 느려짐)과 기름(잠깐 미끄러짐). 카트마다 한 번씩만 걸린다.

enum Kind { HONEY, OIL }

const LIFETIME := 20.0
const RADIUS := 2.0
const THROWER_SAFE_TIME := 1.2
const HONEY_TIME := 1.0
const HONEY_POWER := 0.55
const OIL_TIME := 1.0

var kind := Kind.HONEY
var thrower: Kart
var karts: Array[Kart] = []
# AI 가 피할 때 쓰는 트랙 위 위치
var offset := 0.0
var lateral := 0.0

var _age := 0.0
var _already_hit: Array[Kart] = []

static var _meshes: Dictionary[int, ArrayMesh] = {}


func _ready() -> void:
	add_to_group(&"trap")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mi := MeshInstance3D.new()
	mi.mesh = _get_mesh(kind)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.scale = Vector3.ONE * 0.2
	create_tween().tween_property(mi, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME:
		vanish()
		return
	for kart in karts:
		if kart in _already_hit or (kart == thrower and _age < THROWER_SAFE_TIME) or kart.is_airborne():
			continue
		if kart.global_position.distance_squared_to(global_position) < RADIUS * RADIUS:
			_already_hit.append(kart)
			if kind == Kind.HONEY:
				kart.hit_slow(Kart.Hit.HONEY, HONEY_TIME, HONEY_POWER)
			else:
				kart.hit_slip(OIL_TIME)


func vanish() -> void:
	set_physics_process(false)
	remove_from_group(&"trap")
	var tween := create_tween()
	tween.tween_property(get_child(0), "scale", Vector3.ONE * 0.01, 0.4)
	tween.tween_callback(queue_free)


static func _get_mesh(which: Kind) -> ArrayMesh:
	if _meshes.has(which):
		return _meshes[which]
	var honey := which == Kind.HONEY
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.12 if honey else 0.06
	mat.metallic_specular = 0.8
	mat.grow = true
	if honey:
		mat.emission_enabled = true
		mat.emission = Color("b86a00")
		mat.emission_energy_multiplier = 0.25
	else:
		# 기름 위에 어른거리는 무지갯빛
		mat.metallic = 0.35
		mat.rim_enabled = true
		mat.rim = 0.8
	var edge := Color("d98a12") if honey else Color("1d2340")
	var tones := PackedColorArray([Color("f0a21c"), Color("ffc04a")])
	if not honey:
		tones = PackedColorArray([Color("2b2f5a"), Color("4a2f6e"), Color("1f4a66"), Color("262a4c")])
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 if honey else 12
	# 울퉁불퉁한 웅덩이: 안쪽은 도톰하고 가장자리는 얇다
	var sides := 18
	var lobes := 5.0 if honey else 4.0
	var outer := PackedVector3Array()
	var inner := PackedVector3Array()
	for i in sides:
		var a := TAU * i / sides
		var r := 1.75 + 0.32 * sin(a * lobes) + rng.randf_range(-0.12, 0.12)
		outer.append(Vector3(cos(a) * r, 0.02, sin(a) * r))
		inner.append(Vector3(cos(a) * r * 0.78, 0.14 if honey else 0.07, sin(a) * r * 0.78))
	var below := Vector3(0, -3, 0)
	for i in sides:
		var j := (i + 1) % sides
		k.quad_out(outer[i], outer[j], inner[j], inner[i], below, edge)
		k.tri_out(inner[i], inner[j], Vector3(0, 0.2 if honey else 0.08, 0), below, tones[rng.randi() % tones.size()])
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		k.blob(Vector3(cos(a) * 2.35, 0.04, sin(a) * 2.35), Vector3(0.18, 0.09, 0.14), tones[0], 4, 7)
	_meshes[which] = k.commit(mat)
	return _meshes[which]
