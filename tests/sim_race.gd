extends SceneTree
## 화면 없이 레이스를 끝까지 돌려 보는 시험. 여러 성향의 "플레이어 봇"으로 기획서의 원칙을 확인한다.
## 실행: godot --headless --path . --fixed-fps 60 --script res://tests/sim_race.gd -- --bot=kid --runs=3
## --track=maple_canyon 으로 트랙을 고른다 (기본은 등대 해안).
##   good  : 잘하는 플레이어 (AI 와 같은 조종)
##   kid   : 방향키를 툭툭 치는 서툰 플레이어. 반응이 느리고 가끔 반대로 누른다
##   idle  : 아무것도 안 누름
##   wall  : 오른쪽만 계속 누름
##   uturn : 가끔 한쪽으로 오래 꺾어 버림
##   back  : 강제로 뒤를 보게 한 뒤 계속 거꾸로 가려고 함 (자동 방향 복귀 확인)
## --hard 를 붙이면 난이도 "보통"으로 달린다 (기본은 "쉬움"). --skill=0.97,0.9 로 AI 속도 범위를 바꿔 볼 수 있다.
## --first=N 으로 시작 번호를 정하면 여러 프로세스로 나눠 동시에 돌릴 수 있다.

const MAX_TIME := 400.0

var bot := "kid"
var runs := 1
var first := 0
var track := "lighthouse_coast"
var skill := PackedFloat64Array()
var failures := 0


class Bot extends KartDriver:
	var kind := "kid"
	var rng := RandomNumberGenerator.new()
	var timer := 0.0
	var key := 0.0
	var clock := 0.0
	var flipped := false

	func think(delta: float) -> void:
		clock += delta
		timer -= delta
		use_item = kart.item != Items.NONE and fmod(clock, 2.0) < delta
		match kind:
			"idle":
				key = 0.0
			"wall":
				key = 1.0
			"kid":
				if timer <= 0.0:
					timer = rng.randf_range(0.15, 0.45)
					var road := kart.track.yaw_at(kart.offset + 12.0)
					var error := wrapf(road - kart.heading, -PI, PI) + kart.lateral * 0.04
					key = 0.0 if absf(error) < 0.12 else -signf(error)
					if rng.randf() < 0.08:
						key = -key
			"uturn":
				key = 1.0 if fmod(clock, 25.0) > 21.0 else 0.0
			"back":
				if clock > 10.0 and not flipped:
					flipped = true
					kart.heading = wrapf(kart.heading + PI, -PI, PI)
				key = 0.0
				if flipped and clock < 20.0 and kart.wrong_way_time > 0.0:
					var behind := kart.track.yaw_at(kart.offset) + PI
					key = -signf(wrapf(behind - kart.heading, -PI, PI))
		steer = key
		drift_dir = key


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bot="):
			bot = arg.trim_prefix("--bot=")
		elif arg == "--hard":
			Game.difficulty = Game.Difficulty.NORMAL
		elif arg.begins_with("--skill="):
			skill = arg.trim_prefix("--skill=").split_floats(",")
		elif arg.begins_with("--runs="):
			runs = int(arg.trim_prefix("--runs="))
		elif arg.begins_with("--track="):
			track = arg.trim_prefix("--track=")
		elif arg.begins_with("--first="):
			first = int(arg.trim_prefix("--first="))
	_run_all.call_deferred()


func _run_all() -> void:
	SaveData.use_test_file()
	Sound.off = true
	for i in runs:
		await _run_once(first + i)
	print("RESULT bot=%s failures=%d" % [bot, failures])
	quit(1 if failures else 0)


func _run_once(index: int) -> void:
	seed(index + 1)
	Game.start_single(Game.TRACKS.find_custom(func(t: Dictionary) -> bool: return t.id == StringName(track)))
	var main: Node = load("res://scenes/race.tscn").instantiate()
	var race: RaceManager = main.get_node("RaceManager")
	# 주행 시험에는 배경과 HUD 그리기가 필요 없다. 빼면 훨씬 빨리 끝난다.
	race.bare = true
	if skill.size() == 2:
		race.skill_range = Vector2(skill[0], skill[1])
	main.get_node("HUD").process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	while race.state != RaceManager.State.RACING:
		await physics_frame
	var p := race.player
	if bot != "good":
		var b := Bot.new()
		b.kind = bot
		b.rng.seed = index + 1
		p.set_driver(b)
	else:
		p.set_driver(race._make_ai())

	var stats := {items = 0, hits = 0, boosts = 0, drift = 0.0, grass = 0.0, min_speed = INF, max_side = 0.0,
		reset = 0, rank_changes = 0, rank_time = PackedFloat32Array(), wrong = 0.0, ai_items = 0}
	stats.rank_time.resize(9)
	p.item_used.connect(func(_i: int) -> void: stats.items += 1)
	p.got_hit.connect(func(_kind: Kart.Hit) -> void: stats.hits += 1)
	p.boost_started.connect(func(_kind: Kart.Boost) -> void: stats.boosts += 1)
	for k in race.karts:
		if k != p:
			k.item_used.connect(func(_i: int) -> void: stats.ai_items += 1)
	var last_rank := p.rank
	var player_time := 0.0
	while race.race_time < MAX_TIME:
		await physics_frame
		var dt := 1.0 / 60.0
		for k in race.karts:
			stats.max_side = maxf(stats.max_side, absf(k.lateral))
			if not k.global_position.is_finite():
				_fail("카트 위치가 깨짐: " + k.name)
				break
		if not p.finished:
			player_time = race.race_time
			stats.rank_time[p.rank] += dt
			stats.drift += dt if p.drifting else 0.0
			stats.grass += dt if p.on_grass else 0.0
			stats.wrong += dt if p.is_wrong_way() else 0.0
			if race.race_time > 4.0:
				stats.min_speed = minf(stats.min_speed, p.speed)
			if p.rank != last_rank:
				stats.rank_changes += 1
				last_rank = p.rank
		if race.karts.all(func(k: Kart) -> bool: return k.finished):
			break
	var ai_times := PackedStringArray()
	for k in race.standings():
		ai_times.append("%s %.0f" % [k.racer.display_name, k.finish_time])
	print("[%s %s #%d] %d등 %.1f초 | 아이템 %d (AI %d) 피격 %d 부스트 %d 드리프트 %.0f초 잔디 %.0f초 역주행 %.0f초 | 최저속 %.1f 최대폭 %.1f | 순위변동 %d" % [
		track, bot, index, race.standings().find(p) + 1, player_time, stats.items, stats.ai_items, stats.hits, stats.boosts,
		stats.drift, stats.grass, stats.wrong, stats.min_speed, stats.max_side, stats.rank_changes])
	var share := PackedStringArray()
	for r in range(1, 9):
		share.append("%d등 %d%%" % [r, roundi(stats.rank_time[r] / maxf(player_time, 0.1) * 100.0)])
	print("    머문 순위: ", ", ".join(share))
	print("    도착: ", ", ".join(ai_times))
	if not race.karts.all(func(k: Kart) -> bool: return k.finished):
		_fail("%.0f초 안에 전원 완주하지 못함" % MAX_TIME)
	if stats.max_side > race.track.wall_lateral + 0.5:
		_fail("가드레일을 뚫음 (%.1f)" % stats.max_side)
	if stats.min_speed < 3.0:
		_fail("플레이어가 거의 멈춤 (%.1f)" % stats.min_speed)
	if bot == "back" and (stats.wrong < 2.0 or stats.wrong > 6.0):
		_fail("역주행 안내·자동 복귀가 제때 동작하지 않음 (%.1f초)" % stats.wrong)
	main.queue_free()
	await process_frame
	await process_frame


func _fail(reason: String) -> void:
	failures += 1
	print("    실패: ", reason)
