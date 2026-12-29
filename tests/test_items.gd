extends "res://tests/test_case.gd"
## 구슬 줄과 아이템 두 칸, 아이템 14종의 효과를 하나씩 확인한다.
## 실행: godot --headless --path . --fixed-fps 60 --script res://tests/test_items.gd

var race: RaceManager
var world: ItemWorld


func _test() -> void:
	seed(3)
	var main: Node = load("res://scenes/race.tscn").instantiate()
	race = main.get_node("RaceManager")
	race.bare = true
	root.add_child(main)
	while race.state != RaceManager.State.RACING:
		await physics_frame
	world = race.item_world
	# 시험하는 동안 AI 가 아이템을 쓰지 않도록 전부 가만히 달리게 한다
	for k in race.karts:
		k.set_driver(KartDriver.new())
	await _wait(3.5)

	await _test_orbs()
	await _test_slots()
	await _test_chili()
	await _test_shield()
	await _test_honey()
	await _test_oil()
	await _test_plane()
	await _test_magnet()
	await _test_spring()
	await _test_clock()
	await _test_club()
	await _test_gong()
	await _test_talisman()
	await _test_gourd()
	await _test_magpies()
	await _test_cloud()
	_test_roll()
	_test_no_repeat()


func _wait(seconds: float) -> void:
	await _frames(int(seconds * 60.0))


## a 를 b 보다 gap 미터 뒤에 놓고 상태를 초기화한다
func _place(a: Kart, b: Kart, gap: float, side := 0.0) -> void:
	for k in race.karts:
		k.slow_left = 0.0
		k.slip_left = 0.0
		k.shield_left = 0.0
		k.mercy_left = 0.0
		k.boost_left = 0.0
		k.magnet_left = 0.0
		k.ride_left = 0.0
	for thing in get_nodes_in_group(&"trap") + get_nodes_in_group(&"missile"):
		thing.free()
	var i := 0
	for k in race.karts:
		var at := 300.0 - 60.0 - i * 9.0 # 나머지는 멀리 뒤로
		if k == b:
			at = 300.0
		elif k == a:
			at = 300.0 - gap
		else:
			i += 1
		_warp(k, at, side if k == a else 0.0)
	race._update_ranks()


func _warp(k: Kart, at: float, side: float) -> void:
	k.global_position = race.track.point(at, side, 0.05)
	k.heading = race.track.yaw_at(at)
	k.travel = k.heading
	k.offset = at
	k.lateral = side
	k.progress = at
	k.speed = k.max_speed * k.speed_scale


## 구슬 줄 앞에 카트를 놓고 지나가게 한다
func _drive_through(a: Kart, row: int, side: float) -> void:
	var at := race.orb_field.offsets[row * OrbField.PER_ROW]
	for i in race.karts.size():
		_warp(race.karts[i], at + 450.0 + i * 5.0, 0.0) # 나머지가 먼저 먹지 않게 멀리 앞으로
	_warp(a, at - 10.0, side)
	await _wait(0.7)


func _test_orbs() -> void:
	var field := race.orb_field
	var a := race.karts[0]
	var straight := true
	for i in field.offsets.size():
		straight = straight and field.offsets[i] == field.offsets[i - i % OrbField.PER_ROW]
	_expect(straight and field.offsets.size() >= OrbField.PER_ROW * 8, "구슬: 모두 길을 가로지르는 줄로 놓인다 (%d줄)" % (field.offsets.size() / OrbField.PER_ROW))
	var row := 1
	for side: float in [-7.0, -4.8, 0.0, 1.6, 8.0]:
		a.items.clear()
		row = 3 - row # 1번과 2번 줄을 번갈아
		await _drive_through(a, row, side)
		_expect(a.items.size() == 1, "구슬: 길 어디로 지나가도 한 줄에 아이템 하나 (옆 %.1fm, %d개)" % [side, a.items.size()])
	await _drive_through(a, 3, 0.0)
	_expect(a.items.size() == 2, "구슬: 다음 줄에서 두 번째 칸이 찬다")
	var held := a.items.duplicate()
	await _drive_through(a, 4, 0.0)
	_expect(a.items == held, "구슬: 두 칸이 차면 들고 있던 아이템이 그대로 남는다")


func _test_slots() -> void:
	var a := race.karts[0]
	var used: Array[int] = []
	var note := func(item: int) -> void: used.append(item)
	a.item_used.connect(note)
	a.items = [Items.BUBBLE, Items.CHILI]
	a.use_item()
	_expect(used == [Items.BUBBLE] and a.item == Items.CHILI, "두 칸: 먼저 먹은 것부터 쓰고 다음 것이 앞으로 온다")
	a.use_item()
	a.use_item()
	_expect(used == [Items.BUBBLE, Items.CHILI] and a.items.is_empty(), "두 칸: 다 쓰면 빈손")
	a.item_used.disconnect(note)
	await _wait(3.0)


func _test_chili() -> void:
	var a := race.karts[0]
	_place(a, race.karts[1], 20.0)
	world.activate(Items.CHILI, a)
	await _wait(0.8)
	_expect(a.speed > a.max_speed * 1.3, "고추: 빨라진다 (%.1f)" % a.speed)
	await _wait(3.0)
	_expect(a.speed < a.max_speed * 1.05, "고추: 2초 뒤 원래 속도로 돌아온다 (%.1f)" % a.speed)


func _test_shield() -> void:
	var a := race.karts[0]
	_place(a, race.karts[1], 20.0)
	world.activate(Items.BUBBLE, a)
	await _wait(0.2)
	_expect(not a.hit_slow(Kart.Hit.PLANE, 0.8, 0.6) and not a.hit_slip(1.0), "실드: 감속과 미끄러짐을 막는다")
	await _wait(5.2)
	_expect(a.hit_slow(Kart.Hit.PLANE, 0.8, 0.6), "실드: 5초 뒤에는 풀린다")
	await _wait(1.0)
	_expect(a.slow_left <= 0.0 and not a.hit_slow(Kart.Hit.HONEY, 1.0, 0.55), "피격: 한 번 맞으면 잠시 동안 다시 맞지 않는다")
	await _wait(3.0)
	_expect(a.hit_slow(Kart.Hit.HONEY, 1.0, 0.55), "피격: 3초쯤 지나면 다시 맞을 수 있다")


func _test_honey() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	_place(a, b, 14.0)
	world.activate(Items.HONEY, b)
	var lowest := INF
	for i in 120:
		await physics_frame
		lowest = minf(lowest, a.speed)
	_expect(lowest < a.max_speed * 0.7 and lowest > 8.0, "꿀: 밟으면 느려지지만 멈추지 않는다 (최저 %.1f)" % lowest)
	_expect(b.slow_left <= 0.0, "꿀: 놓은 카트는 걸리지 않는다")


func _test_oil() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	_place(a, b, 14.0)
	world.activate(Items.OIL, b)
	var slipped := false
	var lowest := INF
	for i in 90:
		await physics_frame
		slipped = slipped or a.slip_left > 0.0
		lowest = minf(lowest, a.speed)
	_expect(slipped and lowest > a.max_speed * 0.9, "기름: 미끄러지지만 느려지지는 않는다 (최저 %.1f)" % lowest)


func _test_plane() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	_place(a, b, 40.0)
	world.activate(Items.PLANE, a)
	var hit := false
	for i in 240:
		await physics_frame
		hit = hit or b.slow_left > 0.0
	_expect(hit, "종이비행기: 앞 순위 카트를 맞힌다")


func _test_magnet() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	_place(a, b, 24.0, -5.0)
	world.activate(Items.MAGNET, a)
	var before := b.progress - a.progress
	await _wait(1.6)
	var after := b.progress - a.progress
	_expect(before - after > 9.0, "자석: 앞 카트에 가까워진다 (%.0fm → %.0fm)" % [before, after])
	_expect(absf(a.lateral - b.lateral) < 4.0, "자석: 앞 카트 쪽으로 옆으로도 끌려간다 (차이 %.1fm)" % absf(a.lateral - b.lateral))
	_expect(b.slow_left <= 0.0, "자석: 앞 카트에게 피해가 없다")


func _test_spring() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	_place(a, b, 14.0)
	world.activate(Items.HONEY, b)
	await _wait(0.16) # 꿀 바로 앞에서 점프
	world.activate(Items.SPRING, a)
	var top := 0.0
	var stuck := false
	for i in 70:
		await physics_frame
		top = maxf(top, a.global_position.y - race.track.position_at(a.offset).y)
		stuck = stuck or a.slow_left > 0.0
	_expect(top > 1.2 and top < 3.5, "스프링: 폴짝 뛴다 (높이 %.1fm)" % top)
	_expect(not stuck, "스프링: 뛰는 동안 꿀을 넘어간다")
	_expect(not a.is_airborne(), "스프링: 다시 착지한다")


func _test_clock() -> void:
	var a := race.karts[0]
	_place(a, race.karts[1], 30.0)
	race.karts[2].shield_left = 5.0
	world.activate(Items.CLOCK, a)
	await _wait(0.5)
	var slowed := 0
	for k in race.karts:
		slowed += 1 if k.slow_left > 0.0 else 0
	_expect(slowed == race.karts.size() - 2, "스톱워치: 자신과 실드 쓴 카트만 빼고 느려진다 (%d명)" % slowed)
	_expect(race.karts[1].speed > race.karts[1].max_speed * 0.6, "스톱워치: 살짝만 느려진다 (%.1f)" % race.karts[1].speed)


func _test_club() -> void:
	var a := race.karts[0]
	_place(a, race.karts[1], 20.0)
	a.items = [Items.CLUB, Items.CHILI]
	a.use_item()
	_expect(a.items == [Items.CHILI], "방망이: 휘두르는 동안에는 아직 그대로")
	await _wait(0.6)
	_expect(a.items.size() == 2 and a.item == Items.CHILI and a.items[1] not in [Items.CLUB, Items.CHILI], "방망이: 빈칸이 다른 아이템으로 찬다 (%s)" % Items.INFO[a.items[-1]].name)
	a.items = [Items.CLUB]
	a.use_item()
	await _wait(0.6)
	_expect(a.items.size() == 2 and a.items[0] != a.items[1], "방망이: 두 칸이 비었으면 서로 다른 두 개를 얻는다")
	a.items.clear()


func _test_gong() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	var far := race.karts[2]
	_place(a, b, 7.0)
	_warp(b, 300.0, 3.0)
	_warp(far, 270.0, 0.0)
	world.activate(Items.HONEY, far)
	var trap: RoadTrap = get_nodes_in_group(&"trap")[0]
	trap.global_position = a.global_position + a.forward() * 16.0 + Vector3.UP * 0.02 # 울릴 때쯤 바로 앞
	var before := b.lateral
	world.activate(Items.GONG, a)
	await _wait(0.45)
	_expect(b.slow_left > 0.0 and b.lateral > before + 0.2, "징: 가까운 카트가 밀려나고 느려진다 (옆으로 %.1fm)" % (b.lateral - before))
	_expect(far.slow_left <= 0.0 and a.slow_left <= 0.0, "징: 멀리 있는 카트와 나는 그대로")
	_expect(get_nodes_in_group(&"trap").is_empty(), "징: 가까운 함정이 사라진다")


func _test_talisman() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	_place(a, b, 12.0)
	world.activate(Items.TALISMAN, a)
	_expect(not a.hit_slow(Kart.Hit.PLANE, 0.8, 0.6), "부적: 달리는 동안 아무것도 맞지 않는다")
	await _wait(0.5)
	_expect(a.progress - b.progress > 4.0, "부적: 앞차를 지나 훌쩍 앞선다 (%.0fm 뒤 → %.0fm 앞)" % [12.0, a.progress - b.progress])
	await _wait(1.5)
	_expect(not a.is_riding() and a.speed < a.max_speed * 1.1 and absf(a.lateral) < race.track.road_half_width, "부적: 끝나면 평소처럼 달린다 (%.1f)" % a.speed)


func _test_gourd() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	var c := race.karts[2]
	_place(a, b, 10.0)
	_warp(c, 312.0, 2.0)
	world.activate(Items.GOURD, a)
	var hits := {}
	var widest := 0.0
	for i in 240:
		await physics_frame
		for k: Kart in [b, c]:
			if k.slow_left > 0.0:
				hits[k] = true
		widest = maxf(widest, absf(b.lateral))
	_expect(hits.size() == 2, "박: 굴러가며 앞차를 차례로 친다 (%d대)" % hits.size())
	_expect(widest > 0.6 and a.slow_left <= 0.0, "박: 맞은 카트는 옆으로 밀린다 (%.1fm)" % widest)
	await _wait(3.0)
	_expect(get_nodes_in_group(&"missile").is_empty(), "박: 힘이 다하면 갈라져 사라진다")


func _test_magpies() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	_place(a, b, 30.0)
	a.items = [Items.CHILI]
	world.activate(Items.MAGPIE, a)
	await _wait(1.5)
	var up := a.global_position.y - race.track.position_at(a.offset).y
	_expect(up > 1.4 and up < 2.6, "까치떼: 카트가 떠오른다 (%.1fm)" % up)
	a.use_item()
	_expect(a.items == [Items.CHILI] and not a.hit_slow(Kart.Hit.PLANE, 0.8, 0.6), "까치떼: 나는 동안 맞지 않고, 아이템도 아껴 둔다")
	await _wait(3.0)
	up = a.global_position.y - race.track.position_at(a.offset).y
	_expect(up < 0.3 and not a.is_airborne(), "까치떼: 길 위에 내려놓는다 (%.1fm)" % up)
	_expect(a.progress > b.progress + 5.0, "까치떼: 30m 앞 카트를 따라잡는다 (%.0fm 앞)" % (a.progress - b.progress))
	a.items.clear()


func _test_cloud() -> void:
	var a := race.karts[0]
	var b := race.karts[1]
	_place(a, b, 40.0)
	world.activate(Items.CLOUD, a)
	await _wait(1.6)
	_expect(b.rank == 1 and b.slow_left > 1.5 and b.speed > b.max_speed * b.speed_scale * 0.8, "먹구름: 1등이 비를 맞아 조금 느려진다 (%.1f)" % b.speed)
	await _wait(2.6)
	_expect(b.slow_left <= 0.0, "먹구름: 3초 뒤에는 갠다")


## 어느 등수에서든 들고 있는 것과 방금 받은 것이 또 나오지 않고, 14종을 모두 만날 수 있다
func _test_no_repeat() -> void:
	var a := race.karts[0]
	var seen := {}
	var repeats := 0
	a._recent.fill(Items.NONE)
	for rank in range(1, 9):
		a.rank = rank
		a.items.clear()
		var last := Items.NONE
		for i in 400:
			a._gain_item(0.0)
			repeats += 1 if a.items[-1] == last or a.items.count(a.items[-1]) > 1 else 0
			last = a.items[-1]
			seen[last] = true
			if not a.has_free_slot():
				a.items.pop_front()
	a.items.clear()
	_expect(repeats == 0, "지급: 같은 아이템이 연달아 나오지 않는다 (%d번)" % repeats)
	var missing := Items.INFO.keys().filter(func(id: int) -> bool: return not seen.has(id))
	_expect(missing.is_empty(), "지급: 모든 아이템이 나온다 (빠진 것 %s)" % [missing])


func _test_roll() -> void:
	var count := {}
	for rank: int in [1, 4, 8]:
		var c := {}
		for i in 4000:
			var id := Items.roll(rank)
			c[id] = c.get(id, 0) + 1
		count[rank] = c
		var parts := PackedStringArray()
		for id: int in Items.INFO:
			parts.append("%s %d%%" % [Items.INFO[id].name, roundi(c.get(id, 0) / 40.0)])
		print("        %d등: %s" % [rank, ", ".join(parts)])
	var chasing := [Items.CLOCK, Items.MAGPIE] + Items.NEEDS_TARGET
	_expect(chasing.all(func(id: int) -> bool: return not count[1].has(id)), "지급: 1등에게는 역전용 아이템이 안 나온다")
	_expect(count[8].get(Items.CLOCK, 0) in range(80, 600) and not count[4].has(Items.CLOCK), "지급: 스톱워치는 꼴찌에게만 드물게")
	_expect(count[8].get(Items.MAGPIE, 0) > 200 and not count[4].has(Items.MAGPIE), "지급: 까치떼는 뒤처졌을 때만")
