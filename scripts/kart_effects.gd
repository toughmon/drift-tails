class_name KartEffects
extends Node3D
## 카트에 붙는 이펙트 묶음: 드리프트 연기, 꼬리 리본, 몸을 감싸는 바람, 고추 불꽃, 비눗방울, 먼지, 별과 하트.

const SHIELD_BLINK := 1.0
const HIT_ICON := {Kart.Hit.HONEY: Items.HONEY, Kart.Hit.OIL: Items.OIL, Kart.Hit.PLANE: Items.PLANE, Kart.Hit.CLOCK: Items.CLOCK, Kart.Hit.GOURD: Items.GOURD, Kart.Hit.GONG: Items.GONG}

@onready var smoke: GPUParticles3D = $Smoke
@onready var dust: GPUParticles3D = $Dust
@onready var flame: GPUParticles3D = $Flame
@onready var hit_stars: GPUParticles3D = $HitStars
@onready var hit_hearts: GPUParticles3D = $HitHearts
@onready var spring_stars: GPUParticles3D = $SpringStars
@onready var splash: GPUParticles3D = $Splash
@onready var orb_burst: GPUParticles3D = $OrbBurst
@onready var bubble: MeshInstance3D = $Bubble
@onready var ribbon: WindRibbon = $Ribbon
@onready var swirl: WindSwirl = $Swirl
@onready var status: Sprite3D = $Status

var _bubble_scale := 0.0
var _time := 0.0

# 머리 위 그림
var _status_time := 0.0
var _status_left := 0.0
var _status_rises := false
var _status_home := Vector3(0, 3.2, 0)
var _status_size := 1.0


func _ready() -> void:
	hit_stars.draw_pass_1 = ShapeKit.star()
	spring_stars.draw_pass_1 = ShapeKit.star()
	hit_hearts.draw_pass_1 = ShapeKit.heart()


func setup(kart: Kart) -> void:
	# 트랙마다 먼지 색이 달라서 카트마다 머티리얼을 따로 둔다
	dust.process_material = dust.process_material.duplicate()
	dust.process_material.color = kart.track.theme.dust
	kart.item_used.connect(func(item: int) -> void: _show_status(Items.INFO[item].icon, 0.9, true))
	kart.wall_hit.connect(func(_strength: float) -> void: _pop_stars(0.45))
	if kart.is_player: # 내 카트는 앞길을 가리지 않게 작게, 옆으로
		_status_home = Vector3(1.55, 2.3, 0)
		_status_size = 0.62


func update(kart: Kart) -> void:
	var delta := get_physics_process_delta_time()
	_time += delta
	var grounded := not kart.is_airborne()
	smoke.emitting = kart.drifting and grounded
	dust.emitting = kart.on_grass and kart.speed > 8.0
	flame.emitting = kart.is_boosting() and kart.boost_is_chili
	_update_ribbon(kart)
	_update_bubble(kart, delta)
	swirl.update(delta, kart.drift_charge if kart.drifting else 0.0, WindRibbon.charge_color(kart.drift_charge))
	_update_status(delta)


## 뿅 나타났다가 사라진다. 쓴 아이템은 위로 떠오르고, 맞은 아이템은 머리 위에서 흔들린다.
func _update_status(delta: float) -> void:
	_status_left = maxf(_status_left - delta, 0.0)
	status.visible = _status_left > 0.0
	if not status.visible:
		return
	var age := _status_time - _status_left
	var pop := minf(age / 0.2, 1.0)
	var size := pop + sin(pop * PI) * 0.4
	size *= minf(_status_left / 0.15, 1.0)
	status.scale = Vector3.ONE * maxf(size * _status_size, 0.01)
	status.position = _status_home + Vector3.UP * (age * 0.7 if _status_rises else sin(_time * 8.0) * 0.12)


func _show_status(icon: Texture2D, time: float, rises: bool) -> void:
	status.texture = icon
	_status_time = time
	_status_left = time
	_status_rises = rises


func _pop_stars(share: float) -> void:
	hit_stars.amount_ratio = share
	hit_stars.restart()


func _update_bubble(kart: Kart, delta: float) -> void:
	var want := 1.0 if kart.shield_left > 0.0 else 0.0
	_bubble_scale = move_toward(_bubble_scale, want, delta * 5.0)
	# 끝나기 직전에 깜빡인다. 아이들 눈에 부담 없게 1초에 세 번보다 느리게.
	var blink := kart.shield_left < SHIELD_BLINK and want > 0.0 and fmod(kart.shield_left, 0.38) < 0.13
	bubble.visible = _bubble_scale > 0.02 and not blink
	bubble.scale = Vector3.ONE * maxf(_bubble_scale, 0.02)


func _update_ribbon(kart: Kart) -> void:
	if kart.is_boosting():
		ribbon.width = 1.5
		ribbon.heat = 1.0
		ribbon.tint = kart.racer.glow_color
	elif kart.drifting:
		ribbon.width = lerpf(0.55, 1.15, kart.drift_charge)
		ribbon.heat = 0.0
		ribbon.tint = WindRibbon.charge_color(kart.drift_charge)
	else:
		ribbon.width = 0.0


## 무엇에 맞았는지 머리 위에 그림으로 알려 준다
func play_hit(kind: Kart.Hit, duration: float) -> void:
	if kind == Kart.Hit.RAIN:
		return # 머리 위에 진짜 구름이 떠 있다
	_show_status(Items.INFO[HIT_ICON[kind]].icon, duration, false)
	match kind:
		Kart.Hit.HONEY:
			splash.process_material.color = Color("f5ad2a")
			splash.restart()
		Kart.Hit.OIL:
			splash.process_material.color = Color("2e3266")
			splash.restart()
		_:
			_pop_stars(1.0)
			hit_hearts.restart()


func play_spring() -> void:
	spring_stars.restart()
	swirl.burst(Color("d8fff2"), 1.2, 3.6, 0.6)


## 구슬이 카트로 빨려 들어오듯 바람이 안쪽으로 감긴다
func play_orb_pickup() -> void:
	orb_burst.restart()
	swirl.burst(WindRibbon.MINT, 2.8, 0.9, 0.45)
