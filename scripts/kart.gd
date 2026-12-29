class_name Kart
extends CharacterBody3D
## 아케이드 카트. 자동으로 달리고, 좌우 조향과 아이템만 받는다.
## 원칙: 잘못해도 멈추지 않는다 — 벽·아이템·잔디 어느 것도 속도를 0으로 만들지 않는다.

signal orb_picked
signal item_gained
signal item_used(item: int)
signal boost_started(kind: Boost)
signal got_hit(kind: Hit)
signal jumped
signal landed
signal wall_hit(strength: float)

enum Boost { DRIFT, CHILI, PAD, SPRING, MAGNET, RIDE }
enum Hit { PLANE, HONEY, OIL, CLOCK, GOURD, GONG, RAIN }

const WALL_LAYER := 2
const ITEM_SLOTS := 2
## 지면별 접지력. 여기 없는 지면은 미끄러지지 않는다. 값이 작을수록 많이 미끄럽다.
const SURFACE_GRIP: Dictionary[StringName, float] = {&"ice": 2.8, &"leaves": 5.5}
const FULL_GRIP := 40.0
const OIL_GRIP := 1.9
const AIR_GRIP := 3.0

@export_group("속도")
@export var max_speed := 27.0
@export var accel := 11.0
@export var grass_speed := 0.8
@export var gravity := 32.0

@export_group("조향")
## 멈춰 있을 때 / 최고 속도일 때의 회전 속도 (rad/s)
@export var turn_rate_slow := 2.0
@export var turn_rate_fast := 1.15
## 손을 놓았을 때 길 방향으로 정렬되는 세기
@export var assist_gain := 1.8
@export var assist_max := 0.85

@export_group("드리프트")
@export var drift_min_speed := 14.0
## 이보다 휘어 있어야 커브로 친다 (1 / 반지름)
@export var drift_min_curve := 0.008
@export var drift_full_time := 2.0
@export var drift_max_angle := 1.1
@export var drift_grace := 0.35
@export var drift_boost_power := 1.18

@export_group("아이템")
@export var magnet_time := 2.6
@export var magnet_power := 1.42
@export var spring_jump := 11.5
@export var spring_boost := 1.3
@export var pad_time := 0.9
@export var pad_power := 1.28

## 한 번 맞고 풀려난 뒤, 다시 맞지 않는 시간. 무리 속에서 연달아 얻어맞지 않게 한다
@export var mercy_time := 3.0

@export_group("충돌")
## 벽 충돌 한 번에 잃는 속도 상한
@export var wall_loss_max := 0.3

var racer: RacerData
var track: Track
var driver: KartDriver
var is_player := false
var running := false

## AI 난이도와 고무줄 보정이 곱해지는 값. 플레이어는 항상 1.
var speed_scale := 1.0
var speed := 0.0
var heading := 0.0
var steer := 0.0
## 실제로 미끄러져 가는 방향. 보통은 heading 과 같고, 빙판·기름에서는 늦게 따라온다.
var travel := 0.0

# 트랙 위 위치
var offset := 0.0
var lateral := 0.0
var progress := 0.0
var rank := 1
var finished := false
var finish_time := 0.0
var surface: StringName = &"asphalt"
var on_grass := false

# 드리프트·부스트
var drifting := false
var drift_dir := 0.0
var drift_charge := 0.0
var boost_left := 0.0
var boost_power := 1.0
var boost_is_chili := false

# 아이템·피격
## 들고 있는 아이템. 앞에 있는 것부터 쓴다
var items: Array[int] = []
## 지금 버튼을 누르면 나갈 아이템
var item: int:
	get: return items[0] if items else Items.NONE
var shield_left := 0.0
var slow_left := 0.0
var slow_power := 1.0
var slip_left := 0.0
var mercy_left := 0.0
var magnet_target: Kart
var magnet_left := 0.0
var ride_left := 0.0 ## 축지 부적이나 까치떼에 실려 가는 남은 시간

# 역주행
var wrong_way_time := 0.0
var auto_turning := false

var _recent: Array[int] = [Items.NONE, Items.NONE] ## 마지막으로 받은 것과 쓴 것
var _ride_height := 0.0
var _ride_lift := 0.0
var _knock := Vector3.ZERO
var _climb := 0.0
var _air_time := 0.0
var _drift_hold := 0.0
var _drift_release := 0.0
var _wall_cooldown := 0.0
var _pad := -1
var _ground_normal := Vector3.UP
var _visual_yaw := 0.0
var _squash := 0.0

@onready var visual: Node3D = $Visual
@onready var model: KartModel = $Visual/Model
@onready var ground_ray: RayCast3D = $GroundRay
@onready var fx: KartEffects = $Effects
@onready var audio: KartAudio = $Audio


func setup(p_racer: RacerData, p_track: Track, p_driver: KartDriver, start: Transform3D, start_progress: float) -> void:
	racer = p_racer
	track = p_track
	model.racer = racer
	fx.setup(self)
	set_driver(p_driver)
	global_position = start.origin
	heading = start.basis.get_euler().y
	travel = heading
	rotation = Vector3(0, heading, 0)
	offset = fposmod(start_progress, track.length)
	offset = track.closest_offset_near(global_position, offset)
	lateral = track.lateral_at(global_position, offset)
	progress = start_progress
	audio.setup(self)
	reset_physics_interpolation()


func set_driver(new_driver: KartDriver) -> void:
	if driver:
		driver.queue_free()
	driver = new_driver
	driver.kart = self
	add_child(driver)


func forward() -> Vector3:
	return _direction(heading)


static func _direction(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func is_boosting() -> bool:
	return boost_left > 0.0


func is_airborne() -> bool:
	return _air_time > 0.08


## 길을 따라 저절로 실려 가는 중. 아무것도 맞지 않고, 좌우로만 움직일 수 있다.
func is_riding() -> bool:
	return ride_left > 0.0


func is_wrong_way() -> bool:
	return wrong_way_time > 0.4 or auto_turning


func _physics_process(delta: float) -> void:
	if track == null:
		return
	if running:
		driver.think(delta)
		if driver.use_item:
			use_item()
	else:
		driver.steer = 0.0
		driver.drift_dir = 0.0
	steer = move_toward(steer, driver.steer, delta * 7.0)

	_tick_timers(delta)
	_read_ground()
	if is_riding():
		_ride(delta)
	else:
		_update_drift(delta)
		_update_magnet(delta)
		_update_speed(delta)
		_update_heading(delta)
		_move(delta)
	_track_progress()
	_update_visual(delta)


func _tick_timers(delta: float) -> void:
	boost_left = maxf(boost_left - delta, 0.0)
	shield_left = maxf(shield_left - delta, 0.0)
	slow_left = maxf(slow_left - delta, 0.0)
	slip_left = maxf(slip_left - delta, 0.0)
	mercy_left = maxf(mercy_left - delta, 0.0)
	_wall_cooldown = maxf(_wall_cooldown - delta, 0.0)
	if boost_left <= 0.0:
		boost_is_chili = false


func _read_ground() -> void:
	if ground_ray.is_colliding():
		_ground_normal = ground_ray.get_collision_normal()
		surface = ground_ray.get_collider().get_meta(&"surface", &"asphalt")
	else:
		_ground_normal = Vector3.UP
	on_grass = surface == &"grass" and not is_airborne()


# --- 드리프트 -------------------------------------------------------------

func _update_drift(delta: float) -> void:
	var curve := track.curvature_at(offset + speed * 0.25)
	var wish := driver.drift_dir
	# 드리프트는 길을 제대로 보고 있을 때만. 거꾸로 달리면서 걸리면 커브 보조가 카트를 휙 돌려 버린다.
	if absf(wrapf(track.yaw_at(offset) - heading, -PI, PI)) > drift_max_angle:
		drifting = false
		_drift_hold = 0.0
		return
	if not drifting:
		var can := running and wish != 0.0 and curve * wish > drift_min_curve and speed > drift_min_speed and not is_airborne()
		_drift_hold = _drift_hold + delta if can else 0.0
		if _drift_hold > 0.15:
			drifting = true
			drift_dir = wish
			drift_charge = 0.0
			_drift_release = 0.0
		return
	drift_charge = minf(drift_charge + delta / drift_full_time * racer.drift_charge, 1.0)
	_drift_release = 0.0 if wish == drift_dir else _drift_release + delta
	var curve_over := curve * drift_dir < drift_min_curve * 0.5
	if _drift_release > drift_grace or curve_over:
		_end_drift()


## 커브를 빠져나오면 무조건 부스트. 짧게 끌어도 손해는 없다.
func _end_drift() -> void:
	drifting = false
	_drift_hold = 0.0
	if drift_charge > 0.12:
		start_boost(0.15 + drift_charge * 1.35, drift_boost_power, Boost.DRIFT)


func start_boost(duration: float, power: float, kind: Boost) -> void:
	boost_power = maxf(power, boost_power if is_boosting() else 1.0)
	boost_left = maxf(boost_left, duration)
	boost_is_chili = boost_is_chili or kind == Boost.CHILI
	boost_started.emit(kind)


# --- 자석: 앞 카트 쪽으로 쭉 끌려간다 -------------------------------------------

func start_magnet(target: Kart) -> void:
	magnet_target = target
	magnet_left = magnet_time
	start_boost(magnet_time, magnet_power, Boost.MAGNET)


func _update_magnet(delta: float) -> void:
	if magnet_left <= 0.0:
		return
	magnet_left -= delta
	var gap := magnet_target.progress - progress if magnet_target else 0.0
	if magnet_left <= 0.0 or gap < 4.0:
		# 따라잡았으면 살짝 더 밀어 주고 끝
		magnet_left = 0.0
		magnet_target = null
		boost_left = minf(boost_left, 0.45)


## 앞 카트가 있는 쪽으로 옆으로도 끌려간다
func _magnet_pull() -> Vector3:
	if magnet_left <= 0.0 or magnet_target == null:
		return Vector3.ZERO
	return track.right_at(offset) * clampf((magnet_target.lateral - lateral) * 2.2, -7.0, 7.0)


# --- 실려 가기: 축지 부적은 땅 위로 눈 깜짝할 새, 까치떼는 하늘로 ----------------------

func start_ride(duration: float, pace: float, height: float) -> void:
	ride_left = duration
	speed = pace
	_ride_height = height
	_ride_lift = 0.0
	drifting = false
	magnet_left = 0.0
	magnet_target = null
	slow_left = 0.0
	slip_left = 0.0
	auto_turning = false
	wrong_way_time = 0.0
	start_boost(duration + 0.5, 1.2, Boost.RIDE)


func _ride(delta: float) -> void:
	ride_left -= delta
	var at := offset + speed * delta
	var room := track.road_half_width - 1.0
	var side := move_toward(lateral, clampf(lateral + steer * 3.0, -room, room), 8.0 * delta)
	_ride_lift = move_toward(_ride_lift, _ride_height, 7.0 * delta)
	heading = lerp_angle(heading, track.yaw_at(at + 2.0), 1.0 - exp(-14.0 * delta))
	travel = heading
	rotation.y = heading
	global_position = track.point(at, side, 0.05 + _ride_lift)
	_knock = Vector3.ZERO
	_climb = 0.0
	_air_time = 0.1 if _ride_lift > 0.4 else 0.0
	if not is_riding():
		speed = minf(speed, max_speed * racer.top_speed * boost_power)


# --- 속도와 방향 ------------------------------------------------------------

func _update_speed(delta: float) -> void:
	if not running:
		speed = move_toward(speed, 0.0, accel * delta)
		return
	var target := max_speed * racer.top_speed * speed_scale
	if is_boosting():
		target *= boost_power
	elif on_grass:
		target *= lerpf(grass_speed, 1.0, racer.grass_resist)
	if slow_left > 0.0:
		target *= slow_power
	var rate := accel * racer.accel
	if speed > target:
		rate = 45.0 if slow_left > 0.0 else 9.0
	elif is_boosting():
		rate *= 2.6
	speed = move_toward(speed, target, rate * delta)


func _update_heading(delta: float) -> void:
	var road_yaw := track.yaw_at(offset + 3.0 + speed * 0.12)
	var error := wrapf(road_yaw - heading, -PI, PI) # +면 왼쪽으로 돌아야 길과 나란해진다
	_update_wrong_way(delta, error)

	var yaw_rate := 0.0
	if auto_turning:
		yaw_rate = signf(error) * 2.8
	elif drifting:
		# 커브를 알아서 따라가고, 조향은 안쪽·바깥쪽을 고르는 정도만
		yaw_rate = -track.curvature_at(offset) * speed + error * 1.2 - steer * 0.3
	else:
		var ratio := clampf(speed / max_speed, 0.0, 1.0)
		yaw_rate = -steer * lerpf(turn_rate_slow, turn_rate_fast, ratio) * racer.handling
		if absf(steer) < 0.15:
			yaw_rate += clampf(error * assist_gain, -assist_max, assist_max)
	yaw_rate += _edge_push(error)
	heading = wrapf(heading + yaw_rate * delta, -PI, PI)


## 가드레일 쪽으로 계속 몰면 방향을 부드럽게 길 쪽으로 돌려 준다.
func _edge_push(error: float) -> float:
	var room := track.wall_lateral - 0.9
	var closeness := clampf(inverse_lerp(track.road_half_width - 0.5, room, absf(lateral)), 0.0, 1.0)
	if closeness <= 0.0 or absf(error) > PI * 0.6:
		return 0.0
	var outward := error * signf(lateral) # 바깥쪽을 보고 있으면 +
	if outward <= 0.0:
		return 0.0
	return signf(lateral) * closeness * (0.35 + outward * 3.2)


func _update_wrong_way(delta: float, error: float) -> void:
	if not running or finished:
		wrong_way_time = 0.0
		auto_turning = false
		return
	if auto_turning:
		if absf(error) < 0.25:
			auto_turning = false
			wrong_way_time = 0.0
		return
	if absf(error) > deg_to_rad(100.0):
		wrong_way_time += delta
		if wrong_way_time >= 3.0:
			auto_turning = true
	else:
		wrong_way_time = maxf(wrong_way_time - delta * 3.0, 0.0)


# --- 이동과 충돌 ------------------------------------------------------------

func _grip() -> float:
	if is_airborne():
		return AIR_GRIP
	if slip_left > 0.0:
		return OIL_GRIP
	return SURFACE_GRIP.get(surface, FULL_GRIP)


func _move(delta: float) -> void:
	travel = lerp_angle(travel, heading, 1.0 - exp(-_grip() * delta))
	_knock *= exp(-5.0 * delta)
	if is_on_floor() and _climb <= 0.0:
		if _air_time > 0.2:
			_squash = 1.0
			landed.emit()
		_air_time = 0.0
		_climb = 0.0
	else:
		_air_time += delta
		_climb -= gravity * delta
	velocity = _direction(travel) * speed + _knock + _magnet_pull() + Vector3.UP * _climb
	rotation.y = heading
	var before := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as CollisionObject3D
		if body and body.collision_layer & WALL_LAYER:
			_bounce_off_wall(hit.get_normal(), before)
			break
	# 혹시라도 트랙 밖으로 새면 조용히 길 위로 되돌린다
	var road := track.position_at(offset)
	if global_position.y < road.y - 6.0 or absf(lateral) > track.wall_lateral + 3.0:
		_put_back_on_road()


## 스프링 패드: 폴짝 뛰면서 앞으로 나간다. 떠 있는 동안에는 바닥의 꿀·기름을 넘어간다.
func jump(power: float) -> void:
	_climb = power
	_air_time = 0.09
	jumped.emit()


func _bounce_off_wall(normal: Vector3, incoming: Vector3) -> void:
	normal.y = 0.0
	normal = normal.normalized()
	var into := -incoming.dot(normal)
	if into <= 0.3:
		return
	push(normal * clampf(into * 0.7, 1.5, 7.0))
	if _wall_cooldown > 0.0:
		return
	_wall_cooldown = 0.5
	speed *= 1.0 - minf(into / maxf(speed, 1.0), 1.0) * wall_loss_max
	wall_hit.emit(into)


func push(impulse: Vector3) -> void:
	if is_riding():
		return
	_knock = (_knock + impulse).limit_length(9.0)


func _put_back_on_road() -> void:
	global_position = track.position_at(offset) + Vector3.UP * 0.3
	heading = track.yaw_at(offset)
	travel = heading
	_knock = Vector3.ZERO
	_climb = 0.0
	reset_physics_interpolation()


func _track_progress() -> void:
	var now := track.closest_offset_near(global_position, offset)
	progress += wrapf(now - offset, -track.length * 0.5, track.length * 0.5)
	offset = now
	lateral = track.lateral_at(global_position, offset)
	var pad := track.pad_at(offset, lateral) if not is_airborne() else -1
	if pad >= 0 and pad != _pad and running:
		start_boost(pad_time, pad_power, Boost.PAD)
	_pad = pad


# --- 바람 구슬과 아이템 -------------------------------------------------------

func has_free_slot() -> bool:
	return items.size() < ITEM_SLOTS


## 구슬 하나에 아이템 하나. 두 칸이 다 찼으면 구슬만 터진다.
func pick_orb() -> void:
	fx.play_orb_pickup()
	orb_picked.emit()
	if has_free_slot():
		_gain_item(0.0)


## 빈칸을 모두 채운다 (도깨비방망이)
func fill_items(luck: float) -> void:
	while has_free_slot():
		_gain_item(luck)


## 들고 있는 것, 방금 받거나 쓴 것은 다시 나오지 않아서 늘 다른 아이템을 만난다
func _gain_item(luck: float) -> void:
	_recent[0] = Items.roll(rank, racer.item_luck + luck, items + _recent)
	items.append(_recent[0])
	item_gained.emit()


func use_item() -> void:
	if items.is_empty() or finished or is_riding():
		return
	_recent[1] = items.pop_front()
	item_used.emit(_recent[1])


## 지금은 아무 아이템에도 맞지 않는가
func is_safe() -> bool:
	return shield_left > 0.0 or is_riding() or mercy_left > 0.0


## 아이템에 맞음. 멈추거나 돌지 않고 잠깐 느려지기만 한다. 실드가 막으면 false.
func hit_slow(kind: Hit, duration: float, power: float) -> bool:
	if is_safe():
		return false
	mercy_left = duration + mercy_time
	slow_left = duration
	slow_power = power
	boost_left = 0.0
	got_hit.emit(kind)
	fx.play_hit(kind, duration)
	return true


## 기름을 밟음. 잠깐 미끄러질 뿐, 조향이 뒤집히거나 느려지지 않는다.
func hit_slip(duration: float) -> bool:
	if is_safe():
		return false
	mercy_left = duration + mercy_time
	slip_left = duration
	got_hit.emit(Hit.OIL)
	fx.play_hit(Hit.OIL, duration)
	return true


# --- 보이는 부분 ------------------------------------------------------------

func _update_visual(delta: float) -> void:
	var blend := 1.0 - exp(-9.0 * delta)
	var yaw_goal := -drift_dir * 0.38 if drifting else 0.0
	if slip_left > 0.0:
		yaw_goal += sin(slip_left * 13.0) * 0.3 * slip_left # 비틀비틀
	_visual_yaw = lerpf(_visual_yaw, yaw_goal, blend)
	# 바닥 경사에 맞춰 기울이기 (부모는 yaw 만 돌므로 노멀을 로컬로 바꾼다)
	var up := (global_basis.inverse() * _ground_normal).normalized()
	var tilt := Quaternion(Vector3.UP, up) if up.y > 0.5 else Quaternion.IDENTITY
	var lean := Quaternion(Vector3.BACK, steer * 0.05 + (drift_dir * 0.06 if drifting else 0.0))
	var pitch := Quaternion(Vector3.RIGHT, clampf(_climb * 0.025, -0.25, 0.3) if is_airborne() else 0.0)
	var goal := tilt * Quaternion(Vector3.UP, _visual_yaw) * pitch * lean
	var turned := visual.quaternion.slerp(goal, 1.0 - exp(-14.0 * delta))
	# 착지할 때 납작해졌다가 돌아온다
	_squash = move_toward(_squash, 0.0, delta * 4.0)
	var press := sin(_squash * PI) * 0.22
	visual.basis = Basis(turned).scaled_local(Vector3(1.0 + press * 0.6, 1.0 - press, 1.0 + press * 0.6))
	model.animate(delta, speed, steer if not drifting else -drift_dir * 0.5, is_boosting())
	model.set_dizzy(slow_left > 0.0 or slip_left > 0.0)
	if not is_player:
		var camera := get_viewport().get_camera_3d()
		if camera:
			model.fade_by_distance(camera.global_position.distance_to(global_position))
	fx.update(self)
	audio.update(delta)
