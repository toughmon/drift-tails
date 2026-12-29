class_name AiDriver
extends KartDriver
## 중심선을 따라가는 AI. 레이서마다 달리는 차선과 실력이 조금씩 다르다.

var track: Track
var karts: Array[Kart] = []
var orb_field: OrbField
var rng := RandomNumberGenerator.new()

## 커브마다 드리프트를 걸 확률
var drift_skill := 0.5

var _lane := 0.0
var _lane_goal := 0.0
var _lane_timer := 0.0
var _curve_sign := 0.0
var _will_drift := false
var _item_delay := 0.0


func think(delta: float) -> void:
	use_item = false
	_choose_lane(delta)
	_lane = move_toward(_lane, _lane_goal, delta * 4.5)

	var look := 7.0 + kart.speed * 0.42
	var at := kart.offset + look
	var target := track.position_at(at) + track.right_at(at) * _lane
	var to := target - kart.global_position
	var error := wrapf(atan2(-to.x, -to.z) - kart.heading, -PI, PI)
	steer = clampf(-error * 2.6, -1.0, 1.0)

	_choose_drift()
	_choose_item(delta)


func _choose_lane(delta: float) -> void:
	_lane_timer -= delta
	if _lane_timer > 0.0:
		return
	_lane_timer = rng.randf_range(0.5, 1.1)
	if rng.randf() < 0.25:
		_lane_goal = rng.randf_range(-5.5, 5.5)
	_aim_at_orbs()
	_aim_at_pads()
	_avoid_obstacles()
	_lane_goal = clampf(_lane_goal, -6.5, 6.5)


func _aim_at_orbs() -> void:
	if not kart.has_free_slot():
		return
	var best := INF
	for i in orb_field.offsets.size():
		var ahead := fposmod(orb_field.offsets[i] - kart.offset, track.length)
		if ahead < 12.0 or ahead > 45.0 or not orb_field.is_ready_at(i):
			continue
		var cost := absf(orb_field.laterals[i] - kart.lateral) + ahead * 0.1
		if cost < best:
			best = cost
			_lane_goal = orb_field.laterals[i]


func _aim_at_pads() -> void:
	for pad in track.boost_pads:
		var ahead := fposmod(pad.x - kart.offset, track.length)
		if ahead > 8.0 and ahead < 45.0 and rng.randf() < drift_skill:
			_lane_goal = pad.y


func _avoid_obstacles() -> void:
	for trap: RoadTrap in get_tree().get_nodes_in_group(&"trap"):
		var ahead := fposmod(trap.offset - kart.offset, track.length)
		if ahead < 35.0 and rng.randf() < 0.7:
			_sidestep(trap.lateral, 3.4)
	for other in karts:
		var gap := other.progress - kart.progress
		if other != kart and gap > 0.5 and gap < 9.0 and other.speed <= kart.speed + 1.0:
			_sidestep(other.lateral, 2.6)


func _sidestep(blocked: float, room: float) -> void:
	if absf(_lane_goal - blocked) < room:
		var side := signf(kart.lateral - blocked)
		if side == 0.0 or absf(blocked + side * room) > 6.5:
			side = -signf(blocked)
		_lane_goal = blocked + side * room


func _choose_drift() -> void:
	var curve := track.curvature_at(kart.offset + 10.0)
	var sign_now := signf(curve) if absf(curve) > 0.012 else 0.0
	if sign_now != _curve_sign:
		_curve_sign = sign_now
		_will_drift = rng.randf() < drift_skill
	drift_dir = _curve_sign if _will_drift else 0.0


func _choose_item(delta: float) -> void:
	if kart.item == Items.NONE:
		_item_delay = _think_time()
		return
	_item_delay -= delta
	if _item_delay > 0.0:
		return
	match kart.item:
		Items.CHILI:
			use_item = absf(track.curvature_at(kart.offset + 15.0)) < 0.012
		Items.HONEY, Items.OIL:
			use_item = _someone_close_behind()
		Items.MAGNET:
			use_item = _someone_ahead_within(8.0, 90.0)
		Items.GOURD:
			use_item = _someone_ahead_within(5.0, 60.0)
		Items.GONG:
			use_item = _someone_beside(8.0)
		Items.SPRING:
			use_item = _trap_ahead_within(6.0, 13.0) or _item_delay < -3.0
		_:
			use_item = true
	if _item_delay < -6.0:
		use_item = true
	if use_item:
		_item_delay = _think_time() # 두 개를 한꺼번에 쏟아 내지 않는다


func _think_time() -> float:
	return rng.randf_range(4.0, 9.0)


func _someone_ahead_within(from: float, to: float) -> bool:
	for other in karts:
		var gap := other.progress - kart.progress
		if other.rank == kart.rank - 1 and gap > from and gap < to:
			return true
	return false


func _trap_ahead_within(from: float, to: float) -> bool:
	for trap: RoadTrap in get_tree().get_nodes_in_group(&"trap"):
		var ahead := fposmod(trap.offset - kart.offset, track.length)
		if ahead > from and ahead < to and absf(trap.lateral - kart.lateral) < 2.4:
			return true
	return false


func _someone_beside(reach: float) -> bool:
	for other in karts:
		if other != kart and absf(other.progress - kart.progress) < reach:
			return true
	return false


func _someone_close_behind() -> bool:
	for other in karts:
		var gap := kart.progress - other.progress
		if other != kart and gap > 3.0 and gap < 25.0:
			return true
	return false
