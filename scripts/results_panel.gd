class_name ResultsPanel
extends Control
## 완주 결과. 몇 등이든 똑같이 축하하고 스티커와 코인을 준다.
## 아직 달리는 친구가 들어오면 순위표가 갱신된다.

signal next_requested

var _race: RaceManager

@onready var title: Label = %ResultTitle
@onready var rows: VBoxContainer = %ResultRows
@onready var next: Button = %NextButton
@onready var sticker: FaceBadge = %RewardSticker
@onready var reward: Label = %RewardLabel


func _ready() -> void:
	visible = false
	next.pressed.connect(func() -> void: next_requested.emit())


func open(race: RaceManager, prize: Dictionary) -> void:
	_race = race
	visible = true
	title.text = "%d등! 완주 성공" % race.player.rank
	next.text = "다음" if Game.mode == Game.Mode.SINGLE else ("시상식으로" if Game.is_last_round() else "다음 트랙")
	next.grab_focus()
	_refresh()
	_show_prize(prize)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.timeout.connect(_refresh)
	add_child(timer)
	timer.start()


## 스티커가 뿅 붙고 코인이 올라간다
func _show_prize(prize: Dictionary) -> void:
	sticker.racer = _race.player.racer
	sticker.ring = Game.track_info().color
	reward.text = ("새 스티커!" if prize.new_sticker else "스티커 있음") + "   코인 +%d" % prize.coins
	sticker.pivot_offset = sticker.custom_minimum_size * 0.5
	sticker.scale = Vector2.ONE * 0.01
	var tween := create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(Sound.play.bind(&"sticker" if prize.new_sticker else &"coin"))
	tween.tween_property(sticker, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(Sound.play.bind(&"coin"))


func _refresh() -> void:
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	var order := _race.standings()
	for i in order.size():
		var kart := order[i]
		var note := "도착" if kart.finished else "달리는 중"
		var extra := ""
		if Game.mode == Game.Mode.CUP:
			extra = "+%d" % Game.CUP_POINTS[i]
			note = "%d점" % (Game.points[kart.racer.id] + Game.CUP_POINTS[i])
		rows.add_child(RankRow.create(i + 1, kart.racer, kart == _race.player, note, extra))
