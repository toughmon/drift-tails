class_name ItemWorld
extends Node3D
## 아이템 효과를 실행하고, 트랙에 놓이거나 날아다니는 것들을 관리한다.

const CHILI_TIME := 2.0
const CHILI_POWER := 1.35
const SHIELD_TIME := 5.0
const CLOCK_TIME := 2.0
const CLOCK_POWER := 0.78
const MAX_TRAPS := 14
const CLUB_LUCK := 2.0 ## 방망이로 얻는 아이템은 두 등수쯤 더 좋다
const GONG_REACH := 10.0
const GONG_TIME := 0.7
const GONG_POWER := 0.7
const GONG_SHOVE := 9.0
const FOLD_TIME := 0.32
const FOLD_SPEED := 88.0
const FLIGHT_TIME := 3.2
const FLIGHT_SPEED := 41.0
const FLIGHT_HEIGHT := 1.8

var track: Track
var karts: Array[Kart] = []


func activate(item: int, kart: Kart) -> void:
	match item:
		Items.CHILI:
			kart.start_boost(CHILI_TIME, CHILI_POWER, Kart.Boost.CHILI)
		Items.BUBBLE:
			kart.shield_left = SHIELD_TIME
		Items.HONEY:
			_drop_trap(kart, RoadTrap.Kind.HONEY)
		Items.OIL:
			_drop_trap(kart, RoadTrap.Kind.OIL)
		Items.PLANE:
			_throw_plane(kart)
		Items.MAGNET:
			_pull_with_magnet(kart)
		Items.SPRING:
			_spring_jump(kart)
		Items.CLOCK:
			_slow_everyone(kart)
		Items.CLUB:
			_swing_club(kart)
		Items.GONG:
			_ring_gong(kart)
		Items.TALISMAN:
			_fold_land(kart)
		Items.GOURD:
			_roll_gourd(kart)
		Items.MAGPIE:
			_call_magpies(kart)
		Items.CLOUD:
			_send_cloud(kart)


## 처음 쓰는 순간 멈칫하지 않도록 모양을 미리 만들어 둔다
static func warm_up() -> void:
	for build: Callable in [ItemKit.club, ItemKit.gong, ItemKit.mallet, ItemKit.talisman, ItemKit.gourd, ItemKit.gourd_half.bind(1.0), ItemKit.gourd_half.bind(-1.0), ItemKit.coin, ItemKit.magpie, ItemKit.cloud, ItemKit.drop]:
		build.call()


## 바로 앞 순위의 카트. 1등이면 null.
func kart_ahead(kart: Kart) -> Kart:
	for k in karts:
		if k.rank == kart.rank - 1 and not k.finished:
			return k
	return null


func _drop_trap(kart: Kart, kind: RoadTrap.Kind) -> void:
	var traps := get_tree().get_nodes_in_group(&"trap")
	if traps.size() >= MAX_TRAPS:
		traps[0].queue_free()
	var trap := RoadTrap.new()
	trap.kind = kind
	trap.thrower = kart
	trap.karts = karts
	trap.offset = fposmod(kart.offset - 2.8, track.length)
	trap.lateral = clampf(kart.lateral, -track.wall_lateral + 2.0, track.wall_lateral - 2.0)
	add_child(trap)
	trap.global_transform = track.surface_transform(trap.offset, trap.lateral)


func _throw_plane(kart: Kart) -> void:
	var plane := PaperPlane.new()
	plane.track = track
	plane.thrower = kart
	plane.target = kart_ahead(kart)
	add_child(plane)


func _pull_with_magnet(kart: Kart) -> void:
	var target := kart_ahead(kart)
	if target == null:
		kart.start_boost(0.8, 1.2, Kart.Boost.MAGNET) # 끌어당길 카트가 없으면 살짝 부스트
		return
	kart.start_magnet(target)
	var beam := MagnetBeam.new()
	beam.puller = kart
	add_child(beam)


func _spring_jump(kart: Kart) -> void:
	kart.jump(kart.spring_jump)
	kart.start_boost(1.1, kart.spring_boost, Kart.Boost.SPRING)
	kart.fx.play_spring()
	var pad := SpringPad.new()
	add_child(pad)
	pad.global_transform = track.surface_transform(kart.offset, kart.lateral)


func _slow_everyone(kart: Kart) -> void:
	for k in karts:
		if k != kart and not k.finished:
			k.hit_slow(Kart.Hit.CLOCK, CLOCK_TIME, CLOCK_POWER)
	var wave := RingWave.new()
	wave.source = kart
	add_child(wave)


## 뚝딱! 빈칸이 새 아이템으로 가득 찬다
func _swing_club(kart: Kart) -> void:
	var show := _show_off(kart, false)
	show.beat.connect(func() -> void:
		var coins := PartyFx.coins(20)
		coins.process_material.scale_min = 0.45
		coins.process_material.scale_max = 0.7
		kart.fx.add_child(coins)
		coins.position = Vector3(0, 1.3, -0.3)
		coins.finished.connect(coins.queue_free)
		coins.restart()
		if not kart.finished:
			kart.fill_items(CLUB_LUCK))


## 지잉— 소리 물결이 가까운 카트를 밀어내고, 길에 놓인 것과 굴러오는 것을 없앤다
func _ring_gong(kart: Kart) -> void:
	var show := _show_off(kart, true)
	show.beat.connect(func() -> void:
		kart.audio.say(&"gong")
		var wave := RingWave.new()
		wave.source = kart
		wave.color = Color(1.0, 0.8, 0.32, 0.9)
		wave.reach = GONG_REACH + 2.0
		wave.life = 0.7
		wave.ticks = false
		add_child(wave)
		var here := kart.global_position
		for k in karts:
			var away := k.global_position - here
			if k == kart or k.finished or away.length() > GONG_REACH:
				continue
			if k.hit_slow(Kart.Hit.GONG, GONG_TIME, GONG_POWER):
				away.y = 0.0
				k.push(away.normalized() * GONG_SHOVE)
		for trap: RoadTrap in get_tree().get_nodes_in_group(&"trap"):
			if trap.global_position.distance_to(here) < GONG_REACH:
				trap.vanish()
		for flying in get_tree().get_nodes_in_group(&"missile"):
			if flying.thrower != kart and flying.global_position.distance_to(here) < GONG_REACH:
				flying.burst())


func _show_off(kart: Kart, gong: bool) -> ItemShow:
	var show := ItemShow.new()
	show.kart = kart
	show.gong = gong
	add_child(show)
	return show


## 땅을 접어 눈 깜짝할 새 앞으로 간다
func _fold_land(kart: Kart) -> void:
	var papers := PartyFx.talismans(18)
	kart.fx.add_child(papers)
	papers.position = Vector3(0, 0.9, 0.3)
	papers.finished.connect(papers.queue_free)
	papers.restart()
	kart.start_ride(FOLD_TIME, FOLD_SPEED, 0.0)


func _roll_gourd(kart: Kart) -> void:
	var gourd := RollingGourd.new()
	gourd.track = track
	gourd.thrower = kart
	gourd.karts = karts
	add_child(gourd)


func _call_magpies(kart: Kart) -> void:
	kart.start_ride(FLIGHT_TIME, FLIGHT_SPEED, FLIGHT_HEIGHT)
	var flock := MagpieFlock.new()
	flock.kart = kart
	add_child(flock)


## 선두에게 보낸다. 내가 선두면 바로 뒤 카트에게.
func _send_cloud(kart: Kart) -> void:
	var target: Kart
	for k in karts:
		if k != kart and not k.finished and (target == null or k.rank < target.rank):
			target = k
	if target == null:
		return
	var cloud := MischiefCloud.new()
	cloud.thrower = kart
	cloud.target = target
	add_child(cloud)
