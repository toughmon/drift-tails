class_name ItemWorld
extends Node3D
## 아이템 효과를 실행하고, 트랙에 놓인 아이템(꿀·기름·종이비행기)을 관리한다.

const CHILI_TIME := 2.0
const CHILI_POWER := 1.35
const SHIELD_TIME := 5.0
const CLOCK_TIME := 2.0
const CLOCK_POWER := 0.78
const MAX_TRAPS := 14

var track: Track
var karts: Array[Kart] = []


func activate(item: int, kart: Kart) -> void:
	match item:
		Items.CHILI:
			kart.start_boost(CHILI_TIME, CHILI_POWER, Kart.Boost.CHILI)
		Items.BUBBLE:
			kart.shield_left = SHIELD_TIME
		Items.HONEY:
			_drop_trap(kart, RoadTrap.Kind.HONEY)
		Items.OIL:
			_drop_trap(kart, RoadTrap.Kind.OIL)
		Items.PLANE:
			_throw_plane(kart)
		Items.MAGNET:
			_pull_with_magnet(kart)
		Items.SPRING:
			_spring_jump(kart)
		Items.CLOCK:
			_slow_everyone(kart)


## 바로 앞 순위의 카트. 1등이면 null.
func kart_ahead(kart: Kart) -> Kart:
	for k in karts:
		if k.rank == kart.rank - 1 and not k.finished:
			return k
	return null


func _drop_trap(kart: Kart, kind: RoadTrap.Kind) -> void:
	var traps := get_tree().get_nodes_in_group(&"trap")
	if traps.size() >= MAX_TRAPS:
		traps[0].queue_free()
	var trap := RoadTrap.new()
	trap.kind = kind
	trap.thrower = kart
	trap.karts = karts
	trap.offset = fposmod(kart.offset - 2.8, track.length)
	trap.lateral = clampf(kart.lateral, -track.wall_lateral + 2.0, track.wall_lateral - 2.0)
	add_child(trap)
	trap.global_transform = track.surface_transform(trap.offset, trap.lateral)


func _throw_plane(kart: Kart) -> void:
	var plane := PaperPlane.new()
	plane.track = track
	plane.thrower = kart
	plane.target = kart_ahead(kart)
	add_child(plane)


func _pull_with_magnet(kart: Kart) -> void:
	var target := kart_ahead(kart)
	if target == null:
		kart.start_boost(0.8, 1.2, Kart.Boost.MAGNET) # 끌어당길 카트가 없으면 살짝 부스트
		return
	kart.start_magnet(target)
	var beam := MagnetBeam.new()
	beam.puller = kart
	add_child(beam)


func _spring_jump(kart: Kart) -> void:
	kart.jump(kart.spring_jump)
	kart.start_boost(1.1, kart.spring_boost, Kart.Boost.SPRING)
	kart.fx.play_spring()
	var pad := SpringPad.new()
	add_child(pad)
	pad.global_transform = track.surface_transform(kart.offset, kart.lateral)


func _slow_everyone(kart: Kart) -> void:
	for k in karts:
		if k != kart and not k.finished:
			k.hit_slow(Kart.Hit.CLOCK, CLOCK_TIME, CLOCK_POWER)
	var wave := ClockWave.new()
	wave.source = kart
	add_child(wave)
