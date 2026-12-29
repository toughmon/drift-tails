extends "res://tests/test_case.gd"
## 키보드·패드·터치가 같은 조작으로 이어지는지, 일시정지가 제대로 멈추고 풀리는지 확인한다.
## 실행: godot --headless --path . --fixed-fps 60 --script res://tests/test_input.gd


func _test() -> void:
	change_scene_to_file(Game.RACE_SCENE)
	await _frames(3)
	var race := _race()
	var player := race.player
	await _until(func() -> bool: return race.state == RaceManager.State.RACING)
	await _frames(60)

	var view := root.get_visible_rect().size
	var left := Vector2(view.x * 0.2, view.y * 0.5)
	var right := Vector2(view.x * 0.7, view.y * 0.5)
	await _check_steer("키보드 →", _key(KEY_RIGHT, true), _key(KEY_RIGHT, false), 1.0)
	await _check_steer("키보드 A", _key(KEY_A, true), _key(KEY_A, false), -1.0)
	await _check_steer("패드 스틱", _stick(-1.0), _stick(0.0), -1.0)
	await _check_steer("터치 왼쪽", _touch(left, true), _touch(left, false), -1.0)
	await _check_steer("터치 오른쪽", _touch(right, true), _touch(right, false), 1.0)

	var button := _center(race.hud.item_button)
	await _check_item("스페이스", player, _key(KEY_SPACE, true), _key(KEY_SPACE, false))
	await _check_item("패드 X", player, _pad(JOY_BUTTON_X, true), _pad(JOY_BUTTON_X, false))
	await _check_item("터치 버튼", player, _touch(button, true), _touch(button, false))
	var second := button + ItemButton.SECOND_AT
	await _check_item("터치 작은 칸", player, _touch(second, true), _touch(second, false))

	await _check_pause(race, left)


func _check_steer(label: String, down: InputEvent, up: InputEvent, want: float) -> void:
	Input.parse_input_event(down)
	await _frames(4)
	var got := _race().player.driver.steer
	Input.parse_input_event(up)
	await _frames(4)
	_expect(is_equal_approx(got, want) and is_zero_approx(_race().player.driver.steer), "%s 조향 (기대 %.0f, 실제 %.1f)" % [label, want, got])


func _check_item(label: String, player: Kart, down: InputEvent, up: InputEvent) -> void:
	player.items = [Items.CHILI, Items.HONEY]
	player.boost_left = 0.0
	await _press(down, up)
	_expect(player.items == [Items.HONEY] and player.is_boosting(), "%s 로 앞 아이템만 사용" % label)


func _check_pause(race: RaceManager, left: Vector2) -> void:
	race.player.items = [Items.HONEY]
	await _tap(KEY_ESCAPE)
	var time := race.race_time
	await _frames(30)
	_expect(paused and race.hud.pause.visible and race.race_time == time, "Esc 로 멈춘다")
	await _tap(KEY_SPACE)
	_expect(not paused and not race.hud.pause.visible and race.player.item == Items.HONEY, "스페이스로 '계속 달리기'를 눌러도 아이템은 그대로")
	await _press(_pad(JOY_BUTTON_START, true), _pad(JOY_BUTTON_START, false))
	_expect(paused, "패드 Start 로 멈춘다")
	await _press(_pad(JOY_BUTTON_A, true), _pad(JOY_BUTTON_A, false))
	_expect(not paused and race.player.item == Items.HONEY, "패드 A 로 계속 달려도 아이템은 그대로")
	await _tap(KEY_P)
	await _tap(KEY_P)
	_expect(not paused, "P 로 멈췄다가 다시 달린다")
	# 왼쪽을 누른 채 멈추고, 멈춘 동안 손을 떼도 계속 꺾여 있으면 안 된다
	Input.parse_input_event(_touch(left, true))
	await _frames(3)
	race.hud.pause.toggle()
	await _frames(3)
	Input.parse_input_event(_touch(left, false))
	await _frames(3)
	race.hud.pause.toggle()
	await _frames(10)
	_expect(is_zero_approx(race.player.driver.steer), "멈춘 동안 손을 떼면 핸들이 풀린다")
	# 화면의 멈춤 버튼은 조향으로 새지 않는다
	var at := _center(race.hud.pause_button)
	Input.parse_input_event(_touch(at, true))
	await _frames(3)
	_expect(is_zero_approx(Input.get_axis(&"steer_left", &"steer_right")), "멈춤 버튼을 눌러도 핸들은 그대로")
	Input.parse_input_event(_touch(at, false))
	await _frames(3)
