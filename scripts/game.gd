class_name Game
extends RefCounted
## 게임 전체가 나눠 쓰는 상태: 고른 레이서와 트랙, 컵 점수, 방금 끝난 레이스의 결과.
## 씬이 바뀌어도 남아 있어야 해서 정적 변수로 둔다. 저장되는 값은 SaveData 가 맡는다.

enum Mode { SINGLE, CUP }
enum Difficulty { EASY, NORMAL }

const RACERS: Array[RacerData] = [
	preload("res://racers/dokkaebi.tres"), preload("res://racers/gumiho.tres"), preload("res://racers/reaper.tres"), preload("res://racers/haetae.tres"),
	preload("res://racers/imugi.tres"), preload("res://racers/crow.tres"), preload("res://racers/bulgasari.tres"), preload("res://racers/tiger.tres"),
]

const TRACKS: Array[Dictionary] = [
	{id = &"lighthouse_coast", name = "등대 해안", music = &"coast", color = Color("35b6e6"), stars = 1},
	{id = &"maple_canyon", name = "단풍 협곡", music = &"maple", color = Color("f07a2c"), stars = 2},
	{id = &"neon_overpass", name = "네온 고가", music = &"neon", color = Color("a45cf0"), stars = 2},
	{id = &"snow_lake", name = "설산 호수", music = &"snow", color = Color("6fb2f5"), stars = 3},
]

const RACE_SCENE := "res://scenes/race.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"
const PODIUM_SCENE := "res://scenes/podium.tscn"
const FINISH_COINS := 10 ## 몇 등이든 완주하면 받는 코인. 순위가 높으면 조금 더 받는다.
const CUP_COINS := 30

## 컵 점수. 꼴찌도 1점은 받는다.
const CUP_POINTS: Array[int] = [10, 8, 6, 5, 4, 3, 2, 1]

static var mode := Mode.SINGLE
static var difficulty := Difficulty.EASY
static var racer_id := &"dokkaebi"
static var track_index := 0

## 이번 판에 나오는 레이서. 첫 번째가 플레이어. 컵에서는 네 판 내내 같은 순서를 쓴다.
static var line_up: Array[RacerData] = []
## 컵: 지금까지 모은 점수 (레이서 id → 점수)
static var points: Dictionary[StringName, int] = {}
## 방금 끝난 레이스의 도착 순서
static var last_order: Array[StringName] = []


static func racer(id: StringName) -> RacerData:
	for r in RACERS:
		if r.id == id:
			return r
	return RACERS[0]


static func track_info() -> Dictionary:
	return TRACKS[track_index]


static func track_scene() -> String:
	return "res://scenes/tracks/%s.tscn" % TRACKS[track_index].id


static func start_single(track: int) -> void:
	mode = Mode.SINGLE
	track_index = track
	_shuffle_line_up()


static func start_cup() -> void:
	mode = Mode.CUP
	track_index = 0
	points.clear()
	_shuffle_line_up()
	for r in line_up:
		points[r.id] = 0


## 화면이 넘어갈 때 보여 주는 안내 글
static func round_title() -> String:
	if mode == Mode.CUP:
		return "%d번째 트랙\n%s" % [track_index + 1, track_info().name]
	return track_info().name


## 완주 보상: 코인과 (이 트랙, 이 레이서) 스티커. 꼴찌도 받는다.
static func reward_player(rank: int) -> Dictionary:
	var coins := FINISH_COINS + maxi(RACERS.size() + 1 - rank, 0)
	SaveData.coins += coins
	var fresh := SaveData.add_sticker(track_info().id, racer_id)
	SaveData.save_file()
	return {coins = coins, new_sticker = fresh}


static func _shuffle_line_up() -> void:
	var others := RACERS.filter(func(r: RacerData) -> bool: return r.id != racer_id)
	others.shuffle()
	line_up.assign([racer(racer_id)] + others)


static func is_last_round() -> bool:
	return mode == Mode.SINGLE or track_index == TRACKS.size() - 1


## 레이스가 끝나면 도착 순서를 기록하고 컵 점수를 더한다
static func record_race(order: Array[StringName]) -> void:
	last_order = order
	if mode == Mode.CUP:
		for i in order.size():
			points[order[i]] = points.get(order[i], 0) + CUP_POINTS[i]


## 컵이 끝났을 때 한 번: 코인과, 우승했으면 우승컵
static func reward_cup() -> int:
	var champion := final_order()[0] == racer_id
	SaveData.coins += CUP_COINS
	SaveData.cups += 1 if champion else 0
	SaveData.save_file()
	return CUP_COINS


## 시상대에 설 순서: 싱글은 도착 순서, 컵은 점수 순서. 점수가 같으면 마지막 판에서 앞선 쪽이 먼저.
static func final_order() -> Array[StringName]:
	if mode == Mode.SINGLE:
		return last_order
	var order := last_order.duplicate()
	order.sort_custom(func(a: StringName, b: StringName) -> bool:
		if points[a] != points[b]:
			return points[a] > points[b]
		return last_order.find(a) < last_order.find(b))
	return order
