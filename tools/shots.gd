extends SceneTree
## 정해진 시각의 게임 화면을 PNG 로 저장한다. 눈으로 확인할 때 쓴다.
## 실행: godot --path . --fixed-fps 60 --script res://tools/shots.gd -- --out=폴더 --times=1,5,12 [--track=maple_canyon] [--start=300] [--setup=shield|chili|honey|oil|slip|magnet|spring|clock|plane|club|gong|talisman|gourd|magpie|cloud|finish|wrong]

const FOLK := {"club": Items.CLUB, "gong": Items.GONG, "talisman": Items.TALISMAN, "gourd": Items.GOURD, "magpie": Items.MAGPIE, "cloud": Items.CLOUD}

var out := "user://shots"
var times := PackedFloat64Array([1.0, 6.0, 12.0])
var setup := ""
var track := "lighthouse_coast"
var fired := false
var start := 0.0 ## 출발하자마자 이만큼 앞으로 옮긴다 (m)


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--times="):
			times = arg.trim_prefix("--times=").split_floats(",")
		elif arg.begins_with("--track="):
			track = arg.trim_prefix("--track=")
		elif arg.begins_with("--start="):
			start = float(arg.trim_prefix("--start="))
		elif arg.begins_with("--setup="):
			setup = arg.trim_prefix("--setup=")
	_run.call_deferred()


func _run() -> void:
	SaveData.use_test_file()
	seed(5)
	Game.start_single(Game.TRACKS.find_custom(func(t: Dictionary) -> bool: return t.id == StringName(track)))
	var main: Node = load("res://scenes/race.tscn").instantiate()
	root.add_child(main)
	var race: RaceManager = main.get_node("RaceManager")
	var clock := 0.0
	var draws := 0
	var driven := false
	for t in times:
		while clock < t:
			await process_frame
			clock += 1.0 / 60.0
			if race.state == RaceManager.State.RACING and not driven:
				driven = true
				var ai := race._make_ai()
				ai.drift_skill = 1.0
				race.player.set_driver(ai)
				if start > 0.0:
					_skip_ahead(race)
			if driven and setup != "":
				_apply_setup(race)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/shot_%05.1f.png" % [out, t])
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	print("shots=%d max_draw_calls=%d primitives=%d" % [times.size(), draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	quit()


## 모든 카트를 트랙 앞쪽으로 옮긴다
func _skip_ahead(race: RaceManager) -> void:
	for k in race.karts:
		var at := k.progress + start
		k.global_position = race.track.point(at, k.lateral, 0.1)
		k.heading = race.track.yaw_at(at)
		k.travel = k.heading
		k.offset = fposmod(at, race.track.length)
		k.progress = at
		k.speed = 24.0
		k.reset_physics_interpolation()
	race.camera_rig.follow(race.player)


## 특정 상황을 억지로 만들어 찍는다
func _apply_setup(race: RaceManager) -> void:
	var p := race.player
	if FOLK.has(setup) and not fired:
		fired = true
		race.item_world.activate(FOLK[setup], p)
	match setup:
		"shield":
			p.shield_left = 3.0
		"chili":
			p.start_boost(1.0, 1.35, Kart.Boost.CHILI)
		"honey", "oil":
			if get_nodes_in_group(&"trap").size() < 3:
				race.item_world.activate(Items.HONEY if setup == "honey" else Items.OIL, race.standings()[get_nodes_in_group(&"trap").size()])
		"slip":
			if p.slip_left <= 0.0:
				p.hit_slip(1.0)
		"magnet":
			if p.magnet_left <= 0.0 and p.rank > 1:
				race.item_world.activate(Items.MAGNET, p)
		"spring":
			if not p.is_airborne() and p.boost_left <= 0.0:
				race.item_world.activate(Items.SPRING, p)
		"clock":
			if race.karts[1].slow_left <= 0.0:
				race.item_world.activate(Items.CLOCK, p)
		"plane":
			# 목표 없이 앞으로 곧게 날려 모양과 궤적을 본다
			if race.item_world.get_child_count() == 0:
				p.rank = 1
				race.item_world.activate(Items.PLANE, p)
		"finish":
			# 결승선 앞에서 시작한 것처럼 만든다
			if p.progress < 100.0:
				for k in race.karts:
					k.progress += race.laps * race.track.length - 150.0
		"wrong":
			p.wrong_way_time = 1.0
