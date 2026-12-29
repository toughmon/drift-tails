class_name KartAudio
extends Node3D
## 카트가 내는 소리. 플레이어 카트는 모든 소리를 또렷하게, 다른 카트는 가까이 있을 때만 작게 들린다.

const FAR := 42.0

var _kart: Kart
var _engine: AudioStreamPlayer3D
var _drift: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _base_pitch := 1.0
var _stage := 0


func setup(kart: Kart) -> void:
	if Sound.off:
		return
	_kart = kart
	# 큰 레이서는 묵직하게, 작은 레이서는 가볍게
	_base_pitch = 1.0 / pow(kart.racer.weight, 0.35)
	_engine = _player(&"engine", true)
	_engine.play(randf())
	if kart.is_player:
		_drift = _player(&"drift", true)
	_voice = _player(&"boost", false)
	kart.boost_started.connect(_on_boost)
	kart.item_used.connect(_on_item_used)
	kart.got_hit.connect(func(kind: Kart.Hit) -> void: say(&"cloud" if kind == Kart.Hit.RAIN else &"hit", randf_range(0.95, 1.08)))
	if kart.is_player:
		kart.orb_picked.connect(func() -> void: Sound.play(&"orb", 1.0, -6.0))
		kart.item_gained.connect(_on_item_gained)
		kart.wall_hit.connect(func(strength: float) -> void: Sound.play(&"bump", randf_range(0.9, 1.1), linear_to_db(clampf(strength / 14.0, 0.3, 1.0))))
		kart.landed.connect(func() -> void: Sound.play(&"land"))


func _player(sound: StringName, looping: bool) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sound.stream(sound, looping)
	p.bus = &"SFX"
	p.max_distance = FAR
	p.unit_size = 9.0
	p.panning_strength = 0.6
	p.volume_db = -80.0 if looping else -9.0
	add_child(p)
	return p


func update(delta: float) -> void:
	if _kart == null:
		return
	var pace := clampf(_kart.speed / _kart.max_speed, 0.0, 1.5)
	var pitch := _base_pitch * (0.62 + 0.75 * pace + (0.12 if _kart.is_boosting() else 0.0))
	_engine.pitch_scale = lerpf(_engine.pitch_scale, pitch, 1.0 - exp(-7.0 * delta))
	_engine.volume_db = (-17.0 if _kart.is_player else -22.0) + 4.0 * minf(pace, 1.0)
	if _drift == null:
		return
	var sliding := _kart.drifting and not _kart.is_airborne()
	_drift.volume_db = move_toward(_drift.volume_db, -12.0 if sliding else -80.0, delta * (400.0 if sliding else 180.0))
	if sliding and not _drift.playing:
		_drift.play(randf())
	elif not sliding and _drift.volume_db < -60.0 and _drift.playing:
		_drift.stop()
	_ring_charge()


## 꼬리 리본이 노랑, 분홍으로 바뀔 때 '띵'
func _ring_charge() -> void:
	var stage := 0
	if _kart.drifting:
		stage = 2 if _kart.drift_charge >= 0.98 else (1 if _kart.drift_charge >= 0.5 else 0)
	if stage > _stage:
		Sound.play(&"charge", 1.0 if stage == 1 else 1.335, -7.0)
	_stage = stage


## 내 카트면 또렷하게, 다른 카트면 그 자리에서
func say(sound: StringName, pitch := 1.0) -> void:
	if _kart == null:
		return
	if _kart.is_player:
		Sound.play(sound, pitch)
	elif is_inside_tree():
		_voice.stream = Sound.stream(sound)
		_voice.pitch_scale = pitch
		_voice.play()


func _on_boost(kind: Kart.Boost) -> void:
	match kind:
		Kart.Boost.CHILI:
			say(&"chili")
		Kart.Boost.MAGNET:
			say(&"magnet")
		Kart.Boost.PAD:
			say(&"boost", 1.18)
		Kart.Boost.DRIFT:
			say(&"boost", 0.95 + 0.15 * _kart.drift_charge)


func _on_item_used(item: int) -> void:
	match item:
		Items.BUBBLE:
			say(&"shield")
		Items.HONEY, Items.OIL:
			say(&"drop", 1.0 if item == Items.HONEY else 0.85)
		Items.PLANE:
			say(&"throw")
		Items.SPRING:
			say(&"boing")
		Items.CLOCK:
			say(&"clock")
		Items.CLUB:
			say(&"club")
		Items.TALISMAN:
			say(&"talisman")
		Items.GOURD:
			say(&"gourd")
		Items.MAGPIE:
			say(&"magpie")
		Items.CLOUD:
			say(&"throw", 0.7)


## 두 번째 칸이 찰 때는 조금 높은 소리
func _on_item_gained() -> void:
	Sound.play(&"item", 1.0 if _kart.items.size() == 1 else 1.12, -3.0)
