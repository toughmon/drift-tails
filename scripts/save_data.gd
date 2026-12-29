class_name SaveData
extends RefCounted
## user://save.cfg 에 남는 것: 코인, 스티커, 우승컵, 마지막으로 고른 레이서와 난이도, 소리 크기.

const LEVELS := 5 ## 소리 크기 단계
## 레이서가 바뀌기 전에 저장한 이름 → 같은 장점을 물려받은 새 레이서. 모아 둔 스티커가 그대로 남는다.
const RENAMED := {
	"fox": "gumiho", "panda": "dokkaebi", "rabbit": "imugi", "penguin": "reaper",
	"raccoon": "crow", "frog": "haetae", "cat": "tiger", "bear": "bulgasari",
}

static var path := "user://save.cfg"
static var coins := 0
static var cups := 0
## "트랙/레이서" → true
static var stickers: Dictionary[String, bool] = {}
static var music_level := 4
static var sfx_level := 4

static var _loaded := false


static func load_file() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return # 처음 켰다
	coins = maxi(int(file.get_value("reward", "coins", 0)), 0)
	cups = maxi(int(file.get_value("reward", "cups", 0)), 0)
	for id: Variant in file.get_value("reward", "stickers", []):
		var parts := str(id).split("/")
		if parts.size() == 2:
			stickers["%s/%s" % [parts[0], RENAMED.get(parts[1], parts[1])]] = true
	music_level = clampi(int(file.get_value("sound", "music", music_level)), 0, LEVELS)
	sfx_level = clampi(int(file.get_value("sound", "sfx", sfx_level)), 0, LEVELS)
	var racer := str(file.get_value("play", "racer", Game.racer_id))
	Game.racer_id = Game.racer(StringName(RENAMED.get(racer, racer))).id
	Game.difficulty = clampi(int(file.get_value("play", "difficulty", Game.difficulty)), 0, Game.Difficulty.size() - 1) as Game.Difficulty


static func save_file() -> void:
	if path == "":
		return
	var file := ConfigFile.new()
	file.set_value("reward", "coins", coins)
	file.set_value("reward", "cups", cups)
	file.set_value("reward", "stickers", stickers.keys())
	file.set_value("sound", "music", music_level)
	file.set_value("sound", "sfx", sfx_level)
	file.set_value("play", "racer", String(Game.racer_id))
	file.set_value("play", "difficulty", int(Game.difficulty))
	var err := file.save(path)
	if err != OK:
		push_warning("저장하지 못했습니다: %s" % error_string(err))


static func has_sticker(track: StringName, racer: StringName) -> bool:
	return stickers.has("%s/%s" % [track, racer])


## 새로 받은 스티커면 true
static func add_sticker(track: StringName, racer: StringName) -> bool:
	if has_sticker(track, racer):
		return false
	stickers["%s/%s" % [track, racer]] = true
	return true


## 시험할 때 진짜 저장 파일을 건드리지 않게 한다. 이름을 주지 않으면 아무것도 저장하지 않는다.
static func use_test_file(file_name := "") -> void:
	path = "user://" + file_name if file_name != "" else ""
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	coins = 0
	cups = 0
	stickers.clear()
	music_level = 4
	sfx_level = 4
	_loaded = true


## 시험용: 파일에서 다시 읽는다. (reload 라는 이름은 엔진의 Script.reload() 와 겹쳐서 쓸 수 없다)
static func load_again() -> void:
	coins = 0
	cups = 0
	stickers.clear()
	_loaded = false
	load_file()
