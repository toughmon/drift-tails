class_name RollingGourd
extends Node3D
## 데굴데굴 굴러가는 박. 길을 따라가며 앞차들을 옆으로 밀쳐 내고, 셋을 치거나 힘이 다하면 엽전을 쏟으며 갈라진다.

const SPEED := 42.0
const LIFETIME := 4.5
const RADIUS := 0.95
const REACH := 2.1
const MAX_HITS := 3
const SLOW_TIME := 0.7
const SLOW_POWER := 0.65
const SHOVE := 8.0

var track: Track
var thrower: Kart
var karts: Array[Kart] = []

var _at := 0.0
var _lateral := 0.0
var _age := 0.0
var _hit: Array[Kart] = []
var _ball: MeshInstance3D


func _ready() -> void:
	add_to_group(&"missile")
	_at = thrower.offset + 3.0
	_lateral = thrower.lateral
	_ball = MeshInstance3D.new()
	_ball.mesh = ItemKit.gourd()
	_ball.scale = Vector3.ONE * RADIUS
	add_child(_ball)
	_place(0.0)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_age += delta
	_at += SPEED * delta
	var prey := _next_kart()
	var goal := prey.lateral if prey else _lateral
	_lateral = clampf(move_toward(_lateral, goal, 5.0 * delta), -track.road_half_width, track.road_half_width)
	_place(delta)
	for kart in karts:
		if kart == thrower or kart in _hit or kart.finished or kart.is_airborne():
			continue
		if kart.global_position.distance_squared_to(global_position) < REACH * REACH:
			_bowl_over(kart)
	if _hit.size() >= MAX_HITS or _age > LIFETIME:
		burst()


## 아직 치지 않은, 바로 앞의 카트
func _next_kart() -> Kart:
	var best: Kart
	var nearest := 45.0
	for kart in karts:
		var gap := fposmod(kart.offset - _at, track.length)
		if kart != thrower and kart not in _hit and not kart.finished and gap < nearest:
			nearest = gap
			best = kart
	return best


func _bowl_over(kart: Kart) -> void:
	_hit.append(kart)
	if not kart.hit_slow(Kart.Hit.GOURD, SLOW_TIME, SLOW_POWER):
		_hit.resize(MAX_HITS) # 비눗방울처럼 막는 것에 부딪히면 그 자리에서 갈라진다
		return
	var side := signf(kart.lateral - _lateral)
	if side == 0.0:
		side = -signf(kart.lateral) if kart.lateral else 1.0
	kart.push(track.right_at(_at) * side * SHOVE)


func _place(delta: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, track.yaw_at(_at)), track.point(_at, _lateral, RADIUS + absf(sin(_age * 7.0)) * 0.22))
	_ball.rotation.x -= SPEED * delta / RADIUS


## 쩍 갈라지며 엽전이 쏟아진다
func burst() -> void:
	set_physics_process(false)
	remove_from_group(&"missile")
	_ball.visible = false
	Sound.play_at(self, &"gourd_pop")
	var coins := PartyFx.coins(26)
	add_child(coins)
	coins.restart()
	var tween := create_tween().set_parallel()
	for s: float in [-1.0, 1.0]:
		var half := MeshInstance3D.new()
		half.mesh = ItemKit.gourd_half(s)
		half.scale = Vector3.ONE * RADIUS
		add_child(half)
		tween.tween_property(half, "position", Vector3(s * 2.0, -0.5, 0.0), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(half, "rotation:z", s * 1.5, 0.5)
		tween.tween_property(half, "scale", Vector3.ONE * 0.01, 0.35).set_delay(0.75)
	tween.chain().tween_interval(0.3)
	tween.chain().tween_callback(queue_free)
