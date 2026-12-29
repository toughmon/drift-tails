extends SceneTree
## 메뉴와 결과 화면에 쓰는 그림을 게임 모델에서 직접 뽑는다. 레이서나 트랙 모양을 고친 뒤 다시 돌리면 된다.
## 실행: godot --path . --script res://tools/make_pictures.gd [-- faces | tracks | icon]
##   faces  : assets/portraits/*.png (레이서 얼굴, 투명 배경)
##   tracks : assets/thumbs/*.webp  (트랙 대표 장면)
##   icon   : assets/icon.png       (앱 아이콘. 도깨비 얼굴 그림을 쓰므로 faces 다음에)

## 트랙마다 사진을 찍을 자리: 거리, 옆, 위, 바라볼 거리, 더 돌릴 각도
const SPOTS := {
	&"lighthouse_coast": [500.0, -6.0, 6.5, 60.0, -6.0],
	&"maple_canyon": [366.0, -9.0, 6.0, 46.0, -10.0],
	&"neon_overpass": [588.0, 4.0, 6.5, 50.0, 22.0],
	&"snow_lake": [596.0, 6.0, 6.0, 50.0, 0.0],
}


## 초상화 구도: 머리 가운데에서 위로, 카메라 거리
const FACES := {
	&"dokkaebi": [0.17, 2.9], &"gumiho": [0.13, 2.8], &"reaper": [0.12, 3.1], &"haetae": [0.12, 2.8],
	&"imugi": [0.08, 2.8], &"crow": [0.14, 3.0], &"bulgasari": [0.03, 2.8], &"tiger": [0.02, 2.4],
}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "faces" in only:
		await _faces()
	if only.is_empty() or "tracks" in only:
		await _tracks()
	if only.is_empty() or "icon" in only:
		await _icon()
	quit()


func _make_view(size: Vector2i, transparent: bool) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.transparent_bg = transparent
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	return view


func _faces() -> void:
	var view := _make_view(Vector2i(512, 512), true)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("cdd6ff")
	env.environment.ambient_light_energy = 0.55
	view.add_child(env)
	# 앞 위에서 비추는 빛과, 뒤에서 윤곽을 따는 빛
	for d: Array in [[Vector3(-0.75, 2.55, 0), Color("fff1dc"), 1.25], [Vector3(-0.35, -0.7, 0), Color("9fc0ff"), 1.0]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = d[0]
		sun.light_color = d[1]
		sun.light_energy = d[2]
		view.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 24.0
	view.add_child(camera)
	for racer in Game.RACERS:
		var model := Node3D.new()
		view.add_child(model)
		for mesh: Mesh in [RacerKit.driver(racer), RacerKit.eyes(racer)]:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = KartModel.material()
			model.add_child(mi)
		var frame: Array = FACES[racer.id]
		var middle := RacerKit.HEAD + Vector3(0, frame[0], -0.05)
		camera.look_at_from_position(middle + Vector3(-0.42, 0.12, -1.0).normalized() * frame[1], middle)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		image.save_png("res://assets/portraits/%s.png" % racer.id)
		model.queue_free()
	view.queue_free()


func _tracks() -> void:
	for info in Game.TRACKS:
		var view := _make_view(Vector2i(1280, 800), false)
		var track: Track = load("res://scenes/tracks/%s.tscn" % info.id).instantiate()
		view.add_child(track)
		var camera := Camera3D.new()
		camera.fov = 62.0
		camera.far = 2500.0
		view.add_child(camera)
		var spot: Array = SPOTS[info.id]
		camera.global_position = track.point(spot[0], spot[1], spot[2])
		camera.look_at(track.point(spot[0] + spot[3], 0.0, 1.0))
		camera.rotate_y(deg_to_rad(spot[4]))
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.resize(640, 400, Image.INTERPOLATE_LANCZOS)
		image.save_webp("res://assets/thumbs/%s.webp" % info.id, true, 0.9)
		view.queue_free()
		await process_frame


## 밤하늘 네모 위에 보름달과 도깨비, 뒤로 흐르는 꼬리 리본
func _icon() -> void:
	var view := _make_view(Vector2i(512, 512), true)
	var board := Control.new()
	board.size = Vector2(512, 512)
	view.add_child(board)
	var face := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://assets/portraits/dokkaebi.png")))
	board.draw.connect(func() -> void:
		var back := StyleBoxFlat.new()
		back.bg_color = Color("191a3a")
		back.set_corner_radius_all(96)
		back.set_border_width_all(12)
		back.border_color = Color("ffc53d")
		back.anti_aliasing_size = 1.5
		board.draw_style_box(back, Rect2(8, 8, 496, 496))
		board.draw_circle(Vector2(268, 236), 178, Color("ffe9b0"), true, -1.0, true)
		board.draw_circle(Vector2(268, 236), 160, Color("fff6dd"), true, -1.0, true)
		board.draw_texture_rect(face, Rect2(36, 10, 440, 440), false)
		var bands: Array[Color] = [Color("35c8ff"), Color("ffc53d"), Color("ff4f6e")]
		for i in bands.size():
			var line := PackedVector2Array()
			for s in 33:
				var t := s / 32.0
				line.append(Vector2(lerpf(22, 490, t), 402 + i * 32 + 16 * sin(t * 4.2)))
			board.draw_polyline(line, bands[i], 34.0, true))
	board.queue_redraw()
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	image.save_png("res://assets/icon.png")
	view.queue_free()
