extends SceneTree
## 시험들이 같이 쓰는 도구: 통과/실패 세기, 프레임 기다리기, 키보드·패드·터치 흉내.
## 각 시험은 이 파일을 extends 하고 _test() 만 채운다. 진짜 저장 파일은 건드리지 않는다.

var failures := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveData.use_test_file()
	await _test()
	print("실패 %d개" % failures)
	await _clean_up()
	quit(1 if failures else 0)


## 소리를 내던 노드를 먼저 치우고, 오디오 스레드가 정리할 틈을 준 다음 끝낸다
func _clean_up() -> void:
	Sound.stop_all()
	for node in root.get_children():
		node.queue_free()
	for i in 4:
		await process_frame
		OS.delay_msec(60)


func _test() -> void:
	pass


func _expect(ok: bool, label: String) -> void:
	print("  통과  " if ok else "  실패  ", label)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## 조건이 맞을 때까지 기다린다. 너무 오래 걸리면 포기하고 false.
func _until(condition: Callable, max_frames := 900) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frame
	return false


func _race() -> RaceManager:
	return current_scene.get_node_or_null(^"RaceManager") if current_scene else null


func _press(down: InputEvent, up: InputEvent) -> void:
	Input.parse_input_event(down)
	await _frames(3)
	Input.parse_input_event(up)
	await _frames(3)


func _tap(code: Key) -> void:
	await _press(_key(code, true), _key(code, false))


func _key(code: Key, down: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	return e


func _pad(button: JoyButton, down: bool) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	return e


func _stick(x: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = x
	return e


func _touch(at: Vector2, down: bool, finger := 0) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = root.get_final_transform() * at # 실제 기기처럼 창 좌표로 보낸다
	e.pressed = down
	return e


func _center(node: Control) -> Vector2:
	return node.get_global_transform_with_canvas() * (node.size * 0.5)
