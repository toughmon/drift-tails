class_name FinishParty
extends Node3D
## 완주 축하: 결승선 너머 길 양쪽에서 색종이가 차례로 터지고, 풍등이 떠오르고, 카트 둘레에 색종이가 흩날린다.

const ROWS: Array[float] = [12.0, 30.0, 50.0] ## 결승선에서 떨어진 거리(m)
const ROW_DELAY := 0.42


static func start(race: RaceManager) -> void:
	var party := FinishParty.new()
	race.get_parent().add_child(party)
	party._run(race.track, race.player)


func _run(track: Track, player: Kart) -> void:
	var paper := PartyFx.confetti(150, Vector3(6.0, 2.0, 3.0))
	# 카트와 함께 움직이면서 앞에서 뒤로 날린다
	paper.local_coords = true
	paper.position = Vector3(0, 4.6, -6.5)
	paper.lifetime = 2.6
	var mat: ParticleProcessMaterial = paper.process_material
	mat.direction = Vector3(0, -0.35, 1)
	mat.spread = 25.0
	mat.initial_velocity_min = 2.5
	mat.initial_velocity_max = 5.5
	player.add_child(paper)
	var lanterns := PartyFx.sky_lanterns(22, Vector3(track.wall_lateral + 3.0, 0.5, 26.0))
	lanterns.transform = Transform3D(Basis(Vector3.UP, track.yaw_at(34.0)), track.point(34.0, 0.0, -2.0))
	add_child(lanterns)
	for i in ROWS.size():
		for side: float in [-1.0, 1.0]:
			var pop := PartyFx.popper(80)
			pop.emitting = false
			pop.transform = Transform3D(Basis(Vector3.UP, track.yaw_at(ROWS[i]) + side * 1.0), track.point(ROWS[i], side * (track.wall_lateral - 0.8), 0.9))
			add_child(pop)
			get_tree().create_timer(i * ROW_DELAY, false).timeout.connect(pop.restart)
		get_tree().create_timer(i * ROW_DELAY, false).timeout.connect(Sound.play.bind(&"firework", 1.1 + i * 0.12, -8.0))
