extends Node3D
## 시상대. 1~3등이 단 위에 서고, 나머지도 앞줄에서 함께 축하한다.
## 플레이어가 4등 아래여도 맨 앞 가운데 자리와 조명을 받는다.

const BLOCKS: Array[Dictionary] = [
	{x = 0.0, h = 2.3, color = Color("ffd23c")},
	{x = 4.2, h = 1.5, color = Color("d5dfec")}, # 카메라가 +Z 를 보므로 +X 가 화면 왼쪽
	{x = -4.2, h = 0.95, color = Color("f0a468")},
]
const SCORES_AT := 2.6 ## 컵 점수표가 들어오는 시각(초)

var _models: Array[Dictionary] = []
var _time := 0.0
var _beams: Array[Node3D] = []
var _bursts: Array[GPUParticles3D] = []
var _next_burst := 0.8

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	Quality.apply(self)
	SaveData.load_file()
	if Game.last_order.is_empty(): # 이 씬만 바로 실행했을 때
		Game.start_single(0)
		var order: Array[StringName] = []
		order.assign(Game.line_up.map(func(r: RacerData) -> StringName: return r.id))
		Game.last_order = order
	Sound.music(&"podium")
	Sound.play(&"cheer", 1.0, -4.0)
	_build_stage()
	_place_racers(Game.final_order())
	_throw_party()
	_fill_ui(Game.final_order())


func _process(delta: float) -> void:
	_time += delta
	# 천천히 다가가 시상대를 보여 준 다음, 컵에서는 점수표가 들어올 자리를 비켜 준다
	var near := smoothstep(0.0, 3.0, _time)
	var room := smoothstep(SCORES_AT, SCORES_AT + 1.4, _time) if Game.mode == Game.Mode.CUP else 0.0
	var eye := Vector3(sin(_time * 0.22) * 1.3, lerpf(5.6, 3.7, near) + room * 0.9, lerpf(lerpf(-19.0, -13.6, near), -17.6, room))
	# 카메라가 +Z 를 보므로 -X 를 바라보면 무대가 화면 왼쪽으로 간다
	camera.look_at_from_position(eye, Vector3(-4.2 * room, 1.75, 0.5))
	for i in _models.size():
		var m := _models[i]
		var beat := fmod(_time * 1.35 + m.phase, 1.0)
		var node: Node3D = m.node
		node.position.y = m.floor + maxf(sin(beat * PI), 0.0) * m.jump
		node.rotation.y = m.yaw + sin(_time * 1.9 + m.phase * 6.0) * 0.16
		(node.get_child(0) as KartModel).animate(delta, 6.0, sin(_time * 3.0 + m.phase * 5.0) * 0.8, true)
	for i in _beams.size():
		_beams[i].rotation.z = sin(_time * 0.7 + i * 1.7) * 0.07
	_next_burst -= delta
	if _next_burst <= 0.0:
		_next_burst = randf_range(0.7, 1.5)
		_launch()


# --- 무대 ------------------------------------------------------------------

func _build_stage() -> void:
	var k := ForgeKit.new()
	k.use(Vector3(0.15, 0.42, 0.0))
	for s in 32: # 둥근 무대 바닥
		var d0 := Vector3(cos(TAU * s / 32.0), 0, sin(TAU * s / 32.0))
		var d1 := Vector3(cos(TAU * (s + 1) / 32.0), 0, sin(TAU * (s + 1) / 32.0))
		k._quad_to(d0 * 0.01, d0 * 6.0, d1 * 6.0, d1 * 0.01, Vector3.UP, Color("2f3462") if s % 2 else Color("363c70"))
		k._quad_to(d0 * 6.0, d0 * 11.6, d1 * 11.6, d1 * 6.0, Vector3.UP, Color("363c70") if s % 2 else Color("2f3462"))
		k._quad_to(d0 * 12.1, d1 * 12.1, d1 * 12.1 - Vector3(0, 1.2, 0), d0 * 12.1 - Vector3(0, 1.2, 0), d0 + d1, Color("1c2048"))
	k.use(ForgeKit.GOLD).ring(Transform3D(Basis(), Vector3(0, -0.02, 0)), 11.85, 0.27, Color("ffc53d"), 48, 6)
	k.use(ForgeKit.GLOW).ring(Transform3D(Basis(), Vector3(0, 0.01, 0)), 6.0, 0.04, Color("35c8ff"), 48, 4)
	for b in BLOCKS: # 검은 단에 금·은·동 테두리
		var h: float = b.h
		k.use(ForgeKit.PAINT).plate(Transform3D(Basis(), Vector3(b.x, h * 0.5, 0.6)), Vector3(3.9, h, 4.4), 0.12, Color("20244f"))
		k.use(ForgeKit.GOLD).plate(Transform3D(Basis(), Vector3(b.x, h - 0.09, 0.6)), Vector3(4.06, 0.2, 4.56), 0.06, b.color)
		k.use(ForgeKit.GLOW).plate(Transform3D(Basis(), Vector3(b.x, 0.12, -1.62)), Vector3(3.5, 0.06, 0.05), 0.01, b.color)
	# 뒤쪽 기와 문루. 제목 글자가 잘 보이도록 짙은 현판을 건다.
	for s: float in [-1.0, 1.0]:
		k.use(ForgeKit.PAINT).rod(Vector3(s * 8.4, 0, 4.8), Vector3(s * 8.4, 9.6, 4.8), 0.5, 0.45, HanokKit.RED, 12)
		k.use(ForgeKit.MATTE).tower([[0.0, 0.85, 0.85], [0.6, 0.7, 0.7]], HanokKit.STONE, Transform3D(Basis(), Vector3(s * 8.4, 0, 4.8)))
		HanokKit.lantern(k, ForgeKit.at(Vector3(s * 10.4, 0, 1.6), Vector3(0, 0.0 if s > 0.0 else 180.0, 0)), 5.0)
	k.use(ForgeKit.PAINT).plate(ForgeKit.at(Vector3(0, 9.3, 4.8)), Vector3(18.6, 0.7, 0.9), 0.08, HanokKit.JADE)
	k.use(ForgeKit.MATTE).plate(ForgeKit.at(Vector3(0, 7.6, 4.8)), Vector3(16.0, 2.6, 0.4), 0.06, Color("141738"))
	k.use(ForgeKit.GOLD).plate(ForgeKit.at(Vector3(0, 6.3, 4.75)), Vector3(16.4, 0.2, 0.55), 0.05, Color("ffc53d"))
	HanokKit.roof(k, ForgeKit.at(Vector3(0, 9.7, 4.8)), 11.6, 3.0, 2.6, 1.3)
	RoadBuilder.add_mesh(self, k.soften(0.02).commit(), "Stage").material_override = KartModel.material()
	var far := ForgeKit.new()
	HanokKit.moon(far, Vector3(52, 62, 260), 24.0)
	HanokKit.ridge(far, 240, 300, 8, 48, Color("44407f"), 5)
	HanokKit.ridge(far, 170, 230, -6, 24, Color("302f63"), 11)
	RoadBuilder.add_mesh(self, far.commit(), "Sky", false).material_override = KartModel.material()
	for i in 3:
		var number := Label3D.new()
		number.text = str(i + 1)
		number.font = HudStyle.TITLE_FONT
		number.font_size = 220
		number.outline_size = 40
		number.pixel_size = 0.0052 if i < 2 else 0.0042
		number.modulate = Color.WHITE
		number.outline_modulate = HudStyle.INK
		number.position = Vector3(BLOCKS[i].x, (BLOCKS[i].h as float) * 0.5, -1.64)
		number.rotation.y = PI
		add_child(number)
	_make_beam(Vector3(BLOCKS[0].x, 0, 0.6), Color(1.0, 0.95, 0.7))
	_make_beam(Vector3(BLOCKS[1].x, 0, 0.6), Color(0.75, 0.92, 1.0))
	_make_beam(Vector3(BLOCKS[2].x, 0, 0.6), Color(1.0, 0.85, 0.72))


## 위에서 내려오는 스포트라이트 빛줄기
func _make_beam(target: Vector3, color: Color, strength := 0.3) -> void:
	var pivot := Node3D.new()
	pivot.position = target + Vector3(0, 13.0, 1.0)
	add_child(pivot)
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.25
	cone.bottom_radius = 2.7
	cone.height = 13.5
	cone.radial_segments = 24
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = cone
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/light_beam.gdshader")
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"strength", strength)
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = -6.6
	pivot.add_child(beam)
	_beams.append(pivot)


func _place_racers(order: Array[StringName]) -> void:
	# 시상대의 숫자를 가리지 않게 양옆으로
	var front: Array[Vector3] = [Vector3(5.9, 0, -4.4), Vector3(-5.9, 0, -4.4), Vector3(8.3, 0, -1.5), Vector3(-8.3, 0, -1.5), Vector3(9.6, 0, 1.9)]
	var me := order.find(Game.racer_id)
	var next := 0
	for i in order.size():
		var at: Vector3
		if i < 3:
			at = Vector3(BLOCKS[i].x, BLOCKS[i].h, 0.6)
		elif i == me:
			at = Vector3(0, 0.0, -4.6)
			_make_beam(at, Color(1.0, 0.85, 0.95), 0.12) # 뒤에 선 1등을 가리지 않게 옅게
		else:
			at = front[next]
			next += 1
		var node := Node3D.new()
		node.position = at
		add_child(node)
		var model := KartModel.new()
		model.racer = Game.racer(order[i])
		node.add_child(model)
		var center := i < 3 or i == me
		_models.append({node = node, floor = at.y, phase = i * 0.29, yaw = 0.0 if center else signf(at.x) * 0.5, jump = 0.55 if i == 0 or i == me else 0.28})


# --- 색종이·풍등·불꽃 -----------------------------------------------------------

func _throw_party() -> void:
	var paper := PartyFx.confetti(320, Vector3(13, 1.5, 6))
	paper.position = Vector3(0, 9.5, -2.0)
	add_child(paper)
	var lanterns := PartyFx.sky_lanterns(26, Vector3(17, 0.5, 3.5))
	lanterns.position = Vector3(0, -2.0, 7.0)
	add_child(lanterns)
	for i in 3:
		var p := PartyFx.firework()
		add_child(p)
		_bursts.append(p)


func _launch() -> void:
	var p: GPUParticles3D = _bursts.pop_front()
	_bursts.append(p)
	# 가운데 현수막에 가리지 않게 양옆 하늘에서 터진다
	p.position = Vector3(randf_range(9.0, 16.0) * (1.0 if randf() < 0.5 else -1.0), randf_range(5.0, 9.5), randf_range(8.0, 13.0))
	(p.process_material as ParticleProcessMaterial).color = PartyFx.COLORS[randi() % PartyFx.COLORS.size()]
	p.restart()
	Sound.play(&"firework", randf_range(0.9, 1.15), -9.0)


# --- 글과 버튼 ----------------------------------------------------------------

func _fill_ui(order: Array[StringName]) -> void:
	var rank := order.find(Game.racer_id) + 1
	var me := Game.racer(Game.racer_id).display_name
	var cup := Game.mode == Game.Mode.CUP
	if cup:
		%Title.text = "그랑프리 우승!" if rank == 1 else "그랑프리 시상식"
	else:
		%Title.text = "1등! 완벽한 승리" if rank == 1 else "레이스 종료"
	%Subtitle.text = "%s, %d등으로 시상대에 오르다" % [me, rank] if rank <= 3 else "끝까지 달린 %s에게 박수를!" % me
	%Scores.visible = cup
	if cup:
		%Scores.modulate.a = 0.0
		create_tween().tween_property(%Scores, "modulate:a", 1.0, 0.5).set_delay(SCORES_AT + 0.5)
		%Subtitle.text += "   코인 +%d" % Game.reward_cup()
		for i in order.size():
			%ScoreRows.add_child(RankRow.create(i + 1, Game.racer(order[i]), order[i] == Game.racer_id, "%d점" % Game.points[order[i]]))
	%Again.pressed.connect(_play_again)
	%Home.pressed.connect(func() -> void: Wipe.go(get_tree(), Game.MENU_SCENE))
	%Again.grab_focus()


func _play_again() -> void:
	if Wipe.is_busy(get_tree()):
		return
	if Game.mode == Game.Mode.CUP:
		Game.start_cup()
	else:
		Game.start_single(Game.track_index)
	Wipe.go(get_tree(), Game.RACE_SCENE, Game.round_title())
