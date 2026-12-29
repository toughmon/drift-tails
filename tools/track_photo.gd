extends SceneTree
## 트랙만 불러와 원하는 지점에서 사진을 찍는다. 배경을 고칠 때와 메뉴 그림을 만들 때 쓴다.
## 실행: godot --path . --script res://tools/track_photo.gd -- --track=maple_canyon --out=폴더 --at=0,200,400 [--side=0 --up=3 --look=14 --turn=0] [--sky]
##   --sky : 하늘에서 트랙 전체를 내려다본 사진

var opt := {track = "lighthouse_coast", out = "user://photos", at = "0", side = "0", up = "3", look = "14", turn = "0", down = "1.6"}
var sky := false


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--sky":
			sky = true
		elif arg.begins_with("--") and "=" in arg:
			opt[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(opt.out)
	var began := Time.get_ticks_msec()
	var track: Track = load("res://scenes/tracks/%s.tscn" % opt.track).instantiate()
	root.add_child(track)
	var camera := Camera3D.new()
	camera.fov = 70.0
	camera.far = 2500.0
	root.add_child(camera)
	camera.make_current()
	print("%s 준비 %d ms" % [opt.track, Time.get_ticks_msec() - began])
	var draws := 0
	if sky:
		for i in 2:
			camera.global_position = [Vector3(0, 480, 330), Vector3(-330, 150, 330)][i]
			camera.look_at(Vector3(0, 0, 10))
			await _shoot("sky%d" % i)
	for at in (opt.at as String).split_floats(","):
		var side := float(opt.side)
		camera.global_position = track.point(at, side, float(opt.up))
		var goal := track.point(at + float(opt.look), 0.0, float(opt.up) - float(opt.down))
		camera.look_at(goal)
		camera.rotate_y(deg_to_rad(float(opt.turn)))
		await _shoot("at%04d" % int(at))
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	print("draw_calls=%d primitives=%d" % [draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	quit()


func _shoot(label: String) -> void:
	for i in 14: # 파티클과 그림자가 자리 잡을 시간
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/shot_%s.png" % [opt.out, label])
