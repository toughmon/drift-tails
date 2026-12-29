extends "res://tests/test_case.gd"
## 처음부터 끝까지: 메뉴 → 레이스 → 결과 → 시상대 → 메뉴, 그랑프리 네 판, 보상과 저장.
## 달리는 부분은 결승선 앞으로 옮겨 건너뛴다. 메뉴는 키보드와 패드만으로 지나간다.
## 실행: godot --headless --path . --fixed-fps 60 --script res://tests/test_flow.gd


const CUP_TRACKS: Array[StringName] = [&"lighthouse_coast", &"maple_canyon", &"neon_overpass", &"snow_lake"]
const CUP_TOTALS: Array[int] = [39, 78, 117, 156] ## 한 판에 나눠 주는 점수의 합은 39


func _test() -> void:
	SaveData.use_test_file("test_flow.cfg")
	Game.racer_id = &"dokkaebi"
	change_scene_to_file(Game.MENU_SCENE)
	await _frames(20)
	await _single_race()
	await _grand_prix()
	await _leave_from_pause()
	_old_save()
	DirAccess.remove_absolute(SaveData.path)


## 레이서가 바뀌기 전의 저장 파일도 스티커를 잃지 않고 읽는다
func _old_save() -> void:
	print("예전 저장 파일")
	var old := ConfigFile.new()
	old.set_value("reward", "coins", 54)
	old.set_value("reward", "stickers", ["lighthouse_coast/penguin", "snow_lake/tiger"])
	old.set_value("play", "racer", "penguin")
	old.save(SaveData.path)
	SaveData.load_again()
	_expect(SaveData.coins == 54 and Game.racer_id == &"reaper", "코인과 고른 레이서가 이어진다 (%s)" % Game.racer_id)
	_expect(SaveData.stickers.keys() == ["lighthouse_coast/reaper", "snow_lake/tiger"], "스티커가 새 레이서에게 옮겨진다 %s" % str(SaveData.stickers.keys()))


func _single_race() -> void:
	print("한 판 달리기")
	await _tap(KEY_DOWN) # 그랑프리 → 한 판 달리기
	await _tap(KEY_ENTER)
	await _tap(KEY_RIGHT) # 도깨비 → 구미호
	_expect(Game.racer_id == &"gumiho", "방향키로 레이서를 고른다 (%s)" % Game.racer_id)
	await _tap(KEY_ENTER) # 고른 얼굴을 한 번 더 누르면 다음으로
	_expect(current_scene.get_node(^"UI/Pages/TrackPage").visible, "트랙 고르기로 넘어간다")
	await _tap(KEY_RIGHT) # 등대 해안 → 단풍 협곡
	await _tap(KEY_ENTER)
	_expect(await _until(func() -> bool: return _race() != null and _race().state == RaceManager.State.COUNTDOWN), "레이스가 시작된다")
	var race := _race()
	_expect(race.player.racer.id == &"gumiho" and Game.track_info().id == &"maple_canyon", "고른 레이서와 트랙으로 달린다")
	_expect(race.karts.size() == 8 and _unique(race) == 8, "여덟 명이 겹치지 않는다")
	await _finish(race)
	_expect(SaveData.coins > 0 and SaveData.has_sticker(&"maple_canyon", &"gumiho"), "완주하면 코인과 스티커를 받는다 (코인 %d)" % SaveData.coins)
	var coins := SaveData.coins
	SaveData.load_again()
	_expect(SaveData.coins == coins and SaveData.has_sticker(&"maple_canyon", &"gumiho") and Game.racer_id == &"gumiho", "껐다 켜도 남아 있다")
	await _tap(KEY_ENTER)
	_expect(await _until(func() -> bool: return _at(Game.PODIUM_SCENE)), "시상대로 간다")
	await _frames(90)
	_expect(SaveData.coins == coins, "한 판 달리기의 시상대에서는 코인을 또 주지 않는다")
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	_expect(await _until(func() -> bool: return _at(Game.MENU_SCENE)), "처음으로 돌아간다")
	await _frames(60)


func _grand_prix() -> void:
	print("그랑프리")
	var coins := SaveData.coins
	await _press(_pad(JOY_BUTTON_A, true), _pad(JOY_BUTTON_A, false))
	await _press(_pad(JOY_BUTTON_A, true), _pad(JOY_BUTTON_A, false))
	var seen: Array[StringName] = []
	var totals: Array[int] = []
	var names: Array[StringName] = []
	for lap in 4:
		if not await _until(func() -> bool: return _race() != null and _race().state == RaceManager.State.COUNTDOWN and not Wipe.is_busy(self)):
			_expect(false, "%d번째 트랙이 시작되지 않는다" % (lap + 1))
			return
		var race := _race()
		seen.append(Game.track_info().id)
		names.append(race.karts[7].racer.id)
		await _finish(race)
		# 연타해도 점수가 두 번 더해지면 안 된다
		race.go_next()
		race.go_next()
		await _tap(KEY_ENTER)
		var sum := 0
		for id in Game.points:
			sum += Game.points[id]
		totals.append(sum)
		var old := race.get_instance_id()
		await _until(func() -> bool: return not is_instance_id_valid(old))
	_expect(seen == CUP_TRACKS, "네 트랙을 차례로 달린다")
	_expect(names.count(names[0]) == 4, "네 판 내내 같은 친구들과 달린다")
	_expect(totals == CUP_TOTALS, "점수가 판마다 한 번씩만 더해진다 %s" % str(totals))
	_expect(await _until(func() -> bool: return _at(Game.PODIUM_SCENE)), "마지막 판 뒤에 시상대로 간다")
	await _frames(30)
	var order := Game.final_order()
	var sorted := true
	for i in 7:
		sorted = sorted and Game.points[order[i]] >= Game.points[order[i + 1]]
	_expect(sorted, "점수 순서대로 선다")
	_expect(SaveData.coins - coins >= Game.CUP_COINS + 4 * Game.FINISH_COINS, "컵 보상까지 받는다 (+%d)" % (SaveData.coins - coins))
	_expect(SaveData.stickers.size() == 4, "트랙마다 스티커를 받는다 (%d장)" % SaveData.stickers.size())
	_expect(SaveData.cups == int(order[0] == Game.racer_id), "우승했을 때만 우승컵 (%d등, 컵 %d)" % [order.find(Game.racer_id) + 1, SaveData.cups])


func _leave_from_pause() -> void:
	print("도중에 나가기")
	await _frames(60)
	await _tap(KEY_ENTER) # 한 번 더!
	_expect(await _until(func() -> bool: return _race() != null and _race().state == RaceManager.State.RACING), "한 번 더 달린다")
	_expect(Game.track_index == 0 and Game.points.values().max() == 0, "새 그랑프리는 0점부터")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	_expect(await _until(func() -> bool: return _at(Game.MENU_SCENE)) and not paused, "멈춤 화면에서 메뉴로 나간다")


func _at(path: String) -> bool:
	return current_scene != null and current_scene.scene_file_path == path and not Wipe.is_busy(self)


func _unique(race: RaceManager) -> int:
	var ids := {}
	for k in race.karts:
		ids[k.racer.id] = true
	return ids.size()


## 모두를 결승선 앞으로 옮겨서 금방 끝낸다
func _finish(race: RaceManager) -> void:
	await _until(func() -> bool: return race.state == RaceManager.State.RACING)
	await _frames(20)
	for k in race.karts:
		k.progress += race.laps * race.track.length - 40.0
	var done := await _until(func() -> bool: return race.state == RaceManager.State.RESULTS and race.hud.results.visible)
	_expect(done, "%s: 완주하면 결과 화면이 나온다 (%d등)" % [Game.track_info().name, race.player.rank])
	await _frames(20)
