extends SceneTree
## 성능 확인: 트랙을 여덟 군데로 나눠 옮겨 다니며 프레임 시간과 드로우콜을 잰다. 목표는 1080p 60fps(16.7ms), 드로우콜 300 이하.
## 창이 떠야 하므로 --headless 없이 실행한다. 다른 무거운 프로그램은 끄고 잰다.
## 실행: godot --path . --resolution 1920x1080 --disable-vsync --script res://tests/perf.gd [-- maple_canyon ...]

const STOPS := 8
const SECONDS := 0.9

var over := false


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveData.use_test_file()
	Sound.off = true
	var only := OS.get_cmdline_user_args()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for i in Game.TRACKS.size():
		if only.is_empty() or String(Game.TRACKS[i].id) in only:
			await _measure(i)
	quit(1 if over else 0)


func _measure(index: int) -> void:
	seed(1)
	Game.start_single(index)
	var began := Time.get_ticks_msec()
	var main: Node = load(Game.RACE_SCENE).instantiate()
	root.add_child(main)
	await process_frame
	var loading := Time.get_ticks_msec() - began
	var race: RaceManager = main.get_node(^"RaceManager")
	race._count_left = 0.5
	while race.state != RaceManager.State.RACING:
		await process_frame
	race.player.set_driver(race._make_ai())
	var frames := PackedFloat32Array()
	var gpu := 0.0
	var draws := 0
	var worst_at := 0.0
	for stop in STOPS + 1:
		if stop < STOPS:
			_jump(race, stop * race.track.length / STOPS + 40.0)
		else: # 마지막은 완주 장면
			for k in race.karts:
				k.progress = race.laps * race.track.length - (race.track.length - k.offset if k.offset > 60.0 else 0.0)
		var until := Time.get_ticks_usec() + int(SECONDS * 1e6)
		for i in 5: # 옮긴 직후의 튐은 뺀다
			await process_frame
		var last := Time.get_ticks_usec()
		while last < until:
			await process_frame
			var now := Time.get_ticks_usec()
			frames.append((now - last) / 1000.0)
			last = now
			gpu = maxf(gpu, RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			var d := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			if d > draws:
				draws = d
				worst_at = race.player.offset
	frames.sort()
	var slow := frames[int(frames.size() * 0.99)]
	over = over or draws > 300 or slow > 16.7
	print("%s: 불러오기 %d ms | 프레임 중앙값 %.1f ms, 느린 1%% %.1f ms | GPU 최대 %.1f ms | 드로우콜 최대 %d (%.0fm 지점) | %s" % [
		Game.TRACKS[index].name, loading, frames[frames.size() / 2], slow, gpu, draws, worst_at, "목표 안" if draws <= 300 and slow <= 16.7 else "목표 초과"])
	main.queue_free()
	await process_frame
	await process_frame


func _jump(race: RaceManager, to: float) -> void:
	var shift := to - race.player.progress
	for k in race.karts:
		var at := k.progress + shift
		k.global_position = race.track.point(at, clampf(k.lateral, -6.0, 6.0), 0.1)
		k.heading = race.track.yaw_at(at)
		k.travel = k.heading
		k.offset = fposmod(at, race.track.length)
		k.progress = at
		k.reset_physics_interpolation()
	race.camera_rig.follow(race.player)
