class_name Sound
extends Node
## 효과음과 음악. 어디서든 Sound.play(&"boost"), Sound.music(&"coast") 로 부른다.
## 처음 부를 때 스스로 만들어지고, 씬이 바뀌어도 남아서 음악이 끊기지 않는다.

const SFX := "res://assets/audio/sfx/%s.wav"
const MUSIC := "res://assets/audio/music/%s.ogg"
const VOICES := 12
const FADE := 0.6

## 소리를 아예 만들지 않는다 (주행 시험용)
static var off := false

static var _self: Sound
static var _streams: Dictionary[StringName, AudioStream] = {}

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _tune: AudioStreamPlayer
var _tune_name := &""


## 효과음 하나. pitch 로 높낮이를, volume_db 로 크기를 바꾼다.
static func play(sound: StringName, pitch := 1.0, volume_db := 0.0) -> void:
	_when_ready(func() -> void: _self._play(sound, pitch, volume_db))


## 그 자리에서 나는 소리. 멀면 작게 들린다.
static func play_at(where: Node3D, sound: StringName, volume_db := 0.0) -> void:
	if off:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(sound)
	p.bus = &"SFX"
	p.unit_size = 14.0
	p.max_distance = 70.0
	p.panning_strength = 0.6
	p.volume_db = volume_db
	p.finished.connect(p.queue_free)
	where.add_child(p)
	p.play()


## 배경음악을 바꾼다. 같은 곡이면 그대로 둔다. 빈 이름이면 서서히 멈춘다.
static func music(tune: StringName) -> void:
	_when_ready(func() -> void: _self._change_music(tune))


## 게임을 끝내기 전에 모두 멈춘다
static func stop_all() -> void:
	if not is_instance_valid(_self):
		return
	for v in _self._voices:
		v.stop()
	if _self._tune:
		_self._tune.stop()


## 이어서 도는 소리나 3D 소리에 쓸 스트림
static func stream(sound: StringName, looping := false) -> AudioStream:
	if not _streams.has(sound):
		var s: AudioStreamWAV = load(SFX % sound)
		if looping:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		_streams[sound] = s
	return _streams[sound]


static func apply_levels() -> void:
	for bus: Array in [["Music", SaveData.music_level], ["SFX", SaveData.sfx_level]]:
		var i := AudioServer.get_bus_index(bus[0])
		var amount := float(bus[1]) / SaveData.LEVELS
		AudioServer.set_bus_mute(i, amount <= 0.0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(pow(amount, 1.6), 0.0001)))


static func _when_ready(action: Callable) -> void:
	if off:
		return
	if not is_instance_valid(_self):
		_self = Sound.new()
		_self.name = "Sound"
		var tree := Engine.get_main_loop() as SceneTree
		tree.root.add_child.call_deferred(_self)
	if _self.is_node_ready():
		action.call()
	else:
		_self.ready.connect(action, CONNECT_ONE_SHOT)


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var v := AudioStreamPlayer.new()
		v.bus = &"SFX"
		add_child(v)
		_voices.append(v)


func _ready() -> void:
	apply_levels()


func _play(sound: StringName, pitch: float, volume_db: float) -> void:
	var v := _voices[_next]
	_next = (_next + 1) % VOICES
	v.stream = stream(sound)
	v.pitch_scale = pitch
	v.volume_db = volume_db
	v.play()


func _change_music(tune: StringName) -> void:
	if tune == _tune_name:
		return
	_tune_name = tune
	if _tune:
		var old := _tune
		var tween := create_tween()
		tween.tween_property(old, "volume_db", -50.0, FADE)
		tween.tween_callback(old.queue_free)
		_tune = null
	if tune == &"":
		return
	_tune = AudioStreamPlayer.new()
	_tune.bus = &"Music"
	var s: AudioStreamOggVorbis = load(MUSIC % tune)
	s.loop = true
	_tune.stream = s
	add_child(_tune)
	_tune.play()
