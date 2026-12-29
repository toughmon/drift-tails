extends SceneTree
## 네 트랙의 중심선 초안을 만든다. 이후에는 에디터에서 Path 를 직접 고치면 되고, 다시 돌리면 덮어쓴다.
## 실행: godot --headless --path . --script res://tools/make_curves.gd [-- 트랙이름]

const OUT := "res://scenes/tracks/%s_curve.tres"

const TRACKS := {
	# 위에서 볼 때 시계 반대 방향. 안쪽(왼쪽) = 언덕, 바깥쪽(오른쪽) = 바다.
	"lighthouse_coast": [
		Vector3(-50, 4, 185), Vector3(50, 4, 190), Vector3(145, 5, 178), Vector3(212, 7, 118),
		Vector3(205, 9, 35), Vector3(232, 11, -48), Vector3(195, 12, -130), Vector3(108, 11, -158),
		Vector3(28, 9, -118), Vector3(-52, 8, -112), Vector3(-122, 9, -158), Vector3(-202, 9, -138),
		Vector3(-232, 7, -62), Vector3(-196, 6, 12), Vector3(-208, 5, 92), Vector3(-148, 4, 162),
	],
	# 시계 방향. 개울을 두 번 건넌다 (위쪽 다리는 높고, 아래쪽 다리는 낮다).
	"maple_canyon": [
		Vector3(-218, 8, 65), Vector3(-216, 9, -30), Vector3(-182, 12, -118), Vector3(-98, 15, -150),
		Vector3(-18, 17, -108), Vector3(64, 18, -99), Vector3(142, 17, -147), Vector3(220, 14, -122),
		Vector3(233, 11, -41), Vector3(184, 9, 25), Vector3(182, 8, 107), Vector3(125, 8, 162),
		Vector3(41, 9, 140), Vector3(-36, 9, 98), Vector3(-113, 8, 123), Vector3(-176, 8, 122),
	],
	# 8자 고가도로. 가운데에서 위아래로 엇갈린다 (아래 8m, 위 19m).
	"neon_overpass": [
		Vector3(-150, 8, 104), Vector3(-72, 8, 54), Vector3(0, 8, 0), Vector3(76, 9, -58),
		Vector3(168, 11, -104), Vector3(252, 13, -72), Vector3(268, 15, 14), Vector3(212, 17, 84),
		Vector3(118, 18.5, 74), Vector3(50, 19, 34), Vector3(-10, 19, -14), Vector3(-84, 18, -68),
		Vector3(-172, 16, -106), Vector3(-252, 13, -68), Vector3(-272, 10, 18), Vector3(-226, 8.5, 92),
	],
	# 시계 반대 방향. 안쪽은 얼어붙은 호수, 바깥쪽은 설산. 위쪽에 터널.
	"snow_lake": [
		Vector3(-58, 6, 178), Vector3(42, 6, 186), Vector3(134, 7, 160), Vector3(206, 10, 104),
		Vector3(222, 13, 18), Vector3(188, 16, -55), Vector3(180, 18, -136), Vector3(110, 18, -187),
		Vector3(24, 16, -168), Vector3(-50, 13, -123), Vector3(-128, 11, -137), Vector3(-209, 10, -113),
		Vector3(-234, 8, -31), Vector3(-193, 7, 40), Vector3(-191, 6, 116), Vector3(-140, 6, 168),
	],
}


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for track_name: String in TRACKS:
		if not only.is_empty() and not track_name in only:
			continue
		var points: Array = TRACKS[track_name]
		var curve := Curve3D.new()
		curve.bake_interval = 0.5
		var n := points.size()
		for i in n + 1:
			var tangent: Vector3 = (points[(i + 1) % n] - points[(i - 1 + n) % n]) / 6.0
			curve.add_point(points[i % n], -tangent, tangent)
		_report(track_name, curve)
		var err := ResourceSaver.save(curve, OUT % track_name)
		if err != OK:
			printerr("저장 실패: ", error_string(err))
	quit()


func _report(track_name: String, curve: Curve3D) -> void:
	var total := curve.get_baked_length()
	var tightest := INF
	var steepest := 0.0
	var closest := INF
	var m := int(total / 4.0)
	var pts: Array[Vector3] = []
	for i in m:
		pts.append(curve.sample_baked(i * total / m, true))
	for i in m:
		var a := pts[(i - 2 + m) % m]
		var b := pts[i]
		var c := pts[(i + 2) % m]
		var turn := Vector2(b.x - a.x, b.z - a.z).angle_to(Vector2(c.x - b.x, c.z - b.z))
		if absf(turn) > 0.0001:
			tightest = minf(tightest, b.distance_to(a) / absf(turn))
		steepest = maxf(steepest, absf(c.y - a.y) / a.distance_to(c))
		for j in m:
			if mini(absi(i - j), m - absi(i - j)) > 20:
				closest = minf(closest, b.distance_to(pts[j]))
	print("%s: 길이 %.0f m, 최소 반지름 %.1f m, 최대 경사 %.1f%%, 구간 사이 최소 간격 %.1f m" % [track_name, total, tightest, steepest * 100.0, closest])
	# 배경·다리·터널 구간을 정할 때 참고하도록 제어점마다 오프셋을 알려 준다
	var marks := PackedStringArray()
	for i in curve.point_count - 1:
		var at := curve.get_closest_offset(curve.get_point_position(i))
		marks.append("P%d=%.0f" % [i, at])
	print("    ", ", ".join(marks))
