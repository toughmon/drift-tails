@tool
class_name KartModel
extends Node3D
## 머신과 레이서를 한데 조립하고 움직인다. 머신은 MachineKit, 레이서는 RacerKit 이 만든다.
## 앞 = -Z, 바닥 = y 0. 나중에 glTF 로 바꿀 때도 이 노드의 함수만 맞추면 된다.

## 달릴 때 뒤 장식이 젖혀지는 정도. 자락과 깃은 바람을 타고 뜬다
const TAIL_LEAN := {&"reaper": -0.45, &"crow": -0.3, &"tiger": 0.3}
const GONE_DISTANCE := 3.6
const SOLID_DISTANCE := 5.4

@export var racer: RacerData:
	set(value):
		racer = value
		if is_node_ready():
			build()

static var _material: ShaderMaterial
## 레이서마다 한 번만 만든 메시
static var _meshes_made: Dictionary[StringName, Mesh] = {}

var _driver: Node3D
var _tail: Node3D
var _eyes: Node3D
var _dizzy: Node3D
var _steer_wheels: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _meshes: Array[MeshInstance3D] = []
var _solid := 1.0
var _power := 1.0
var _roll := 0.0
var _time := 0.0


func _ready() -> void:
	build()


func build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_wheels.clear()
	_steer_wheels.clear()
	_meshes.clear()
	_solid = 1.0
	if racer == null:
		return
	if _meshes_made.is_empty() and not Engine.is_editor_hint():
		_forge_all()
	_mesh_node(self, _made(&"body"), "Body")
	_add_wheels()

	_driver = Node3D.new()
	_driver.position = Vector3(0, 0.45, 0.2)
	add_child(_driver)
	_mesh_node(_driver, _made(&"driver"), "Driver").position = -_driver.position
	_eyes = _mesh_node(_driver, _made(&"eyes"), "Eyes")
	_eyes.position = -_driver.position
	_dizzy = _mesh_node(_driver, _made(&"dizzy"), "DizzyEyes")
	_dizzy.position = -_driver.position
	_dizzy.visible = false

	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.78, 0.62)
	add_child(_tail)
	_mesh_node(_tail, _made(&"tail"), "Tail")


## 매 물리 프레임 호출. steer 는 오른쪽이 +.
func animate(delta: float, speed: float, steer: float, boosting: bool) -> void:
	if _driver == null:
		return
	_time += delta
	_roll = wrapf(_roll + speed * delta / 0.36, 0.0, TAU)
	for w in _wheels:
		w.rotation.x = -_roll
	for p in _steer_wheels:
		p.rotation.y = -steer * 0.42
	_driver.rotation.z = lerpf(_driver.rotation.z, -steer * 0.16, 1.0 - exp(-8.0 * delta))
	var pace := clampf(speed / 27.0, 0.0, 1.3)
	_tail.rotation.y = sin(_time * (5.0 + 7.0 * pace)) * (0.22 - 0.1 * pace) + steer * 0.35
	_tail.rotation.x = lerpf(_tail.rotation.x, (0.55 if boosting else 0.25 * pace) * TAIL_LEAN.get(racer.id, 1.0), 1.0 - exp(-6.0 * delta))
	_set_power(move_toward(_power, 2.6 if boosting else 1.0, delta * 5.0))


## 눈과 배기구, 바퀴 테의 빛. 부스트하는 동안 세게 타오른다
func _set_power(value: float) -> void:
	if value == _power:
		return
	_power = value
	for mi in _meshes:
		mi.set_instance_shader_parameter(&"power", value)


func set_dizzy(on: bool) -> void:
	if _dizzy and _dizzy.visible != on:
		_dizzy.visible = on
		_eyes.visible = not on


## 카메라 코앞에 온 카트가 화면을 가리지 않도록 가까울수록 지운다. 거리는 카메라까지.
func fade_by_distance(distance: float) -> void:
	var solid := smoothstep(GONE_DISTANCE, SOLID_DISTANCE, distance)
	if solid == _solid:
		return
	_solid = solid
	visible = solid > 0.0
	for mi in _meshes:
		mi.set_instance_shader_parameter(&"solid", solid)


func _mesh_node(parent: Node3D, mesh: Mesh, node_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material()
	parent.add_child(mi)
	_meshes.append(mi)
	return mi


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/kart.gdshader")
		_material.set_shader_parameter(&"detail", Surfaces.DETAIL)
	return _material


static func _parts(who: RacerData) -> Dictionary[StringName, Callable]:
	return {&"body": MachineKit.body.bind(who), &"driver": RacerKit.driver.bind(who), &"eyes": RacerKit.eyes.bind(who),
		&"dizzy": RacerKit.dizzy_eyes.bind(who), &"tail": RacerKit.tail.bind(who),
		&"front_wheel": MachineKit.wheel.bind(who, MachineKit.FRONT_SIZE), &"rear_wheel": MachineKit.wheel.bind(who, MachineKit.REAR_SIZE)}


## 게임을 켜고 처음 한 번, 모든 레이서의 부품을 여러 스레드가 나눠 만든다
static func _forge_all() -> void:
	var keys: Array[StringName] = []
	var makers: Array[Callable] = []
	for who: RacerData in Game.RACERS:
		var parts := _parts(who)
		for part in parts:
			keys.append(StringName("%s/%s" % [who.id, part]))
			makers.append(parts[part])
	Surfaces.solid() # 스레드들이 서로 만들려고 다투지 않게 미리
	var made: Array[Mesh] = []
	made.resize(keys.size())
	var forge := func(i: int) -> void: made[i] = makers[i].call()
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(forge, keys.size(), -1, true))
	for i in keys.size():
		_meshes_made[keys[i]] = made[i]


## 같은 모양을 두 번 만들지 않는다. 에디터에서는 색을 고치면 바로 보이도록 매번 새로 만든다.
func _made(part: StringName) -> Mesh:
	var key := StringName("%s/%s" % [racer.id, part])
	if Engine.is_editor_hint() or not _meshes_made.has(key):
		_meshes_made[key] = _parts(racer)[part].call()
	return _meshes_made[key]


func _add_wheels() -> void:
	var front := _made(&"front_wheel")
	var rear := _made(&"rear_wheel")
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = MachineKit.FRONT_WHEEL * Vector3(side, 1, 1)
		add_child(pivot)
		_steer_wheels.append(pivot)
		_wheels.append(_mesh_node(pivot, front, "Wheel"))
		var r := _mesh_node(self, rear, "RearWheel")
		r.position = MachineKit.REAR_WHEEL * Vector3(side, 1, 1)
		_wheels.append(r)
