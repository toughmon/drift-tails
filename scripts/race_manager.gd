class_name RaceManager
extends Node
## 레이스 한 판의 흐름: 출발 배치 → 카운트다운 → 순위·랩 → 완주.

signal countdown(number: int) ## 3, 2, 1, 0(출발)
signal player_lap_changed(lap: int)
signal player_finished(rank: int)

enum State { SETUP, COUNTDOWN, RACING, RESULTS }

const PLAYER_SLOT := 4 ## 5번째 자리에서 출발. 앞에도 뒤에도 친구들이 보인다.
## AI 최고 속도의 범위 (가장 잘하는 AI, 가장 서툰 AI). 플레이어 = 1. 난이도 순서대로.
const SKILLS: Array[Vector2] = [Vector2(0.95, 0.88), Vector2(0.97, 0.90)]
const RUBBER_MAX := 0.12
const RUBBER_CENTER := 4.5 ## AI 가 머물고 싶어 하는 자리: 플레이어보다 조금 앞(m)
const BUMP_DISTANCE := 2.0
const RESULT_DELAY := 2.6

@export var laps := 2
@export var kart_scene: PackedScene

@export_group("노드")
@export var track_slot: Node3D
@export var kart_root: Node3D
@export var orb_field: OrbField
@export var item_world: ItemWorld
@export var skid_marks: SkidMarks
@export var camera_rig: CameraRig
@export var hud: RaceHud

## 배경과 날씨를 빼고 달린다 (주행 시험용)
var bare := false
var skill_range := SKILLS[Game.difficulty]
var track: Track
var state := State.SETUP
var karts: Array[Kart] = []
var player: Kart
var race_time := 0.0

var _count_left := 0.0
var _last_count := 4
var _player_lap := 1
var _result_timer := 0.0
var _skills: Dictionary[Kart, float] = {}


func _ready() -> void:
	SaveData.load_file()
	Sound.music(&"")
	_load_track()
	await get_parent().ready
	_spawn_karts()
	orb_field.setup(track, karts)
	item_world.track = track
	item_world.karts = karts
	ItemWorld.warm_up()
	skid_marks.karts = karts
	camera_rig.follow(player)
	hud.setup(self)
	_update_ranks()
	state = State.COUNTDOWN
	_count_left = 4.0


## 메뉴에서 고른 트랙을 불러온다. 이 씬만 바로 실행하면 첫 트랙으로 달린다.
func _load_track() -> void:
	if Game.line_up.is_empty():
		Game.start_single(Game.track_index)
	track = (load(Game.track_scene()) as PackedScene).instantiate()
	if bare:
		for extra: NodePath in [^"Scenery", ^"Weather"]:
			if track.has_node(extra):
				track.get_node(extra).free()
	track_slot.add_child(track)


func _spawn_karts() -> void:
	var racers := Game.line_up
	for i in racers.size():
		var kart: Kart = kart_scene.instantiate()
		kart.name = String(racers[i].id)
		kart_root.add_child(kart)
		var is_player := i == 0
		# 출발 자리: 플레이어는 가운데 줄, 나머지는 순서대로
		var slot := PLAYER_SLOT if is_player else (i - 1 if i <= PLAYER_SLOT else i)
		var back := 7.0 + slot * 4.2
		var side := 3.0 if slot % 2 == 0 else -3.0
		var start := track.surface_transform(-back, side)
		start.origin.y += 0.1
		start.basis = Basis(Vector3.UP, track.yaw_at(-back))
		kart.is_player = is_player
		kart.setup(racers[i], track, PlayerDriver.new() if is_player else _make_ai(), start, -back)
		kart.item_used.connect(item_world.activate.bind(kart))
		karts.append(kart)
		if is_player:
			player = kart
		else:
			var spread := float(i - 1) / maxf(racers.size() - 2, 1)
			_skills[kart] = lerpf(skill_range.x, skill_range.y, spread)


func _make_ai() -> AiDriver:
	var ai := AiDriver.new()
	ai.track = track
	ai.karts = karts
	ai.orb_field = orb_field
	ai.rng.seed = randi()
	ai.drift_skill = 0.45 if Game.difficulty == Game.Difficulty.EASY else 0.7
	return ai


func _physics_process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			_tick_countdown(delta)
		State.RACING, State.RESULTS:
			race_time += delta
			_bump_karts()
			_check_finish()
			_update_ranks()
			_update_ai_speed()
			_tick_results(delta)


func _tick_countdown(delta: float) -> void:
	_count_left -= delta
	var n := ceili(_count_left)
	if n == _last_count or n > 3:
		return
	_last_count = n
	countdown.emit(n)
	if n <= 0:
		state = State.RACING
		Sound.music(Game.track_info().music)
		for k in karts:
			k.running = true


# --- 순위와 완주 ------------------------------------------------------------

func _update_ranks() -> void:
	var order := standings()
	for i in order.size():
		order[i].rank = i + 1


func standings() -> Array[Kart]:
	var order := karts.duplicate()
	order.sort_custom(func(a: Kart, b: Kart) -> bool:
		if a.finished != b.finished:
			return a.finished
		if a.finished:
			return a.finish_time < b.finish_time
		return a.progress > b.progress)
	return order


func lap_of(kart: Kart) -> int:
	return clampi(int(floorf(kart.progress / track.length)) + 1, 1, laps)


func _check_finish() -> void:
	for k in karts:
		if not k.finished and k.progress >= laps * track.length:
			k.finished = true
			k.finish_time = race_time
			if k == player:
				_on_player_finished()
	var lap := lap_of(player)
	if lap > _player_lap:
		_player_lap = lap
		player_lap_changed.emit(lap)


func _on_player_finished() -> void:
	_update_ranks()
	# 완주한 뒤에는 AI가 이어서 몰아 준다. 결과 화면 뒤로 계속 달리는 모습이 보인다.
	var ai := _make_ai()
	player.set_driver(ai)
	player.speed_scale = 0.8
	camera_rig.celebrate()
	FinishParty.start(self)
	_result_timer = RESULT_DELAY
	player_finished.emit(player.rank)


func _tick_results(delta: float) -> void:
	if state == State.RESULTS or not player.finished:
		return
	_result_timer -= delta
	if _result_timer <= 0.0:
		state = State.RESULTS
		hud.show_results(Game.reward_player(player.rank))
		Sound.music(&"menu")


# --- AI 속도: 실력 × 고무줄 ---------------------------------------------------

func _update_ai_speed() -> void:
	for k in karts:
		if k == player:
			continue
		k.speed_scale = 0.8 if k.finished else _skills[k] * _rubber(k.progress - player.progress)


## 플레이어보다 앞서면 느려지고, 뒤처지면 빨라진다. 최대 ±12%.
func _rubber(lead: float) -> float:
	if player.finished:
		return 1.0
	var x := lead - RUBBER_CENTER
	if x > 0.0:
		return 1.0 - RUBBER_MAX * clampf(x / 18.0, 0.0, 1.0)
	# 조금만 뒤처져도 금방 따라붙어서, 아이템 한 번에 순위가 바뀌는 거리를 유지한다
	return 1.0 + RUBBER_MAX * clampf(-x / 14.0, 0.0, 1.0)


# --- 카트끼리 부딪힘: 서로 살짝 밀려나기만 한다 -----------------------------------

func _bump_karts() -> void:
	for i in karts.size():
		for j in range(i + 1, karts.size()):
			var a := karts[i]
			var b := karts[j]
			if a.is_riding() or b.is_riding():
				continue
			var d := b.global_position - a.global_position
			if absf(d.y) > 2.0:
				continue
			d.y = 0.0
			var dist := d.length()
			if dist >= BUMP_DISTANCE:
				continue
			var n := d / dist if dist > 0.01 else a.global_basis.x
			# 앞뒤로 딱 붙었을 때 옆으로 비켜 가도록 옆 방향을 섞는다
			var side := a.global_basis.x * (signf(n.dot(a.global_basis.x)) if absf(n.dot(a.global_basis.x)) > 0.02 else 1.0)
			n = (n + side * 0.6).normalized()
			var force := (BUMP_DISTANCE - dist) * 3.2
			var total := a.racer.weight + b.racer.weight
			var to_a := b.racer.weight / total * 2.0
			var to_b := a.racer.weight / total * 2.0
			if a.shield_left > 0.0:
				to_a = 0.0
				to_b *= 1.8
			if b.shield_left > 0.0:
				to_b = 0.0
				to_a *= 1.8
			a.push(-n * force * to_a)
			b.push(n * force * to_b)


## 결과 화면의 "다음": 컵이면 다음 트랙으로, 마지막이면 시상대로. 아직 달리는 카트는 지금 순서로 매긴다.
func go_next() -> void:
	if Wipe.is_busy(get_tree()):
		return # 연타해도 점수가 두 번 더해지지 않게
	var order: Array[StringName] = []
	for k in standings():
		order.append(k.racer.id)
	Game.record_race(order)
	if Game.is_last_round():
		Wipe.go(get_tree(), Game.PODIUM_SCENE)
	else:
		Game.track_index += 1
		Wipe.go(get_tree(), Game.RACE_SCENE, Game.round_title())
