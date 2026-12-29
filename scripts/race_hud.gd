class_name RaceHud
extends CanvasLayer
## 레이스 화면. 글자는 크게, 숫자는 적게 — 순위 숫자 하나만 아주 크게 보여 준다.

const RANK_COLORS: Array[Color] = [Color("ffd35a"), Color("dfe8ff"), Color("ff9a52")]

var _race: RaceManager
var _shown_rank := 0
var _speed_line_strength := 0.0

@onready var rank_label: Label = %RankLabel
@onready var lap_view: LapView = %LapView
@onready var minimap: Minimap = %Minimap
@onready var item_button: ItemButton = %ItemButton
@onready var center_label: Label = %CenterLabel
@onready var wrong_way: Control = %WrongWay
@onready var speed_lines: ColorRect = %SpeedLines
@onready var results: ResultsPanel = %Results
@onready var pause: PauseMenu = %Pause
@onready var pause_button: Button = %PauseButton
@onready var hint: ControlHint = %ControlHint


func setup(race: RaceManager) -> void:
	_race = race
	lap_view.total = race.laps
	minimap.setup(race)
	item_button.setup(race.player)
	results.next_requested.connect(race.go_next)
	pause.setup(race)
	pause_button.pressed.connect(pause.toggle)
	race.countdown.connect(_on_countdown)
	race.player_lap_changed.connect(_on_lap_changed)
	race.player_finished.connect(_on_player_finished)
	center_label.text = ""


func _process(delta: float) -> void:
	if _race == null:
		return
	var player := _race.player
	_show_rank(player.rank)
	wrong_way.visible = player.is_wrong_way()
	var goal := 1.0 if player.is_boosting() and not player.finished else 0.0
	_speed_line_strength = move_toward(_speed_line_strength, goal, delta * 4.0)
	speed_lines.visible = _speed_line_strength > 0.01
	speed_lines.material.set_shader_parameter(&"strength", _speed_line_strength)
	speed_lines.material.set_shader_parameter(&"aspect", speed_lines.size.x / maxf(speed_lines.size.y, 1.0))


func _show_rank(rank: int) -> void:
	if rank == _shown_rank:
		return
	_shown_rank = rank
	rank_label.text = "%d등" % rank
	rank_label.modulate = RANK_COLORS[rank - 1] if rank <= 3 else Color.WHITE
	rank_label.pivot_offset = rank_label.size * 0.5
	rank_label.scale = Vector2.ONE * 1.25
	create_tween().tween_property(rank_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_countdown(number: int) -> void:
	_pop_center("출발!" if number == 0 else str(number), 0.9)
	Sound.play(&"go" if number == 0 else &"count")
	if number == 0:
		hint.fade_out()


func _on_lap_changed(lap: int) -> void:
	lap_view.current = lap
	_pop_center("마지막 바퀴!" if lap == _race.laps else "%d바퀴!" % lap, 1.6)
	Sound.play(&"final_lap" if lap == _race.laps else &"lap")


func _on_player_finished(rank: int) -> void:
	_pop_center("완주! %d등" % rank, 2.4)
	pause_button.visible = false
	Sound.music(&"")
	Sound.play(&"win" if rank <= 3 else &"finish")


func _pop_center(text: String, hold: float) -> void:
	center_label.text = text
	center_label.pivot_offset = center_label.size * 0.5
	center_label.scale = Vector2.ONE * 0.4
	center_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(center_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(maxf(hold - 0.5, 0.1))
	tween.tween_property(center_label, "modulate:a", 0.0, 0.25)


func show_results(prize: Dictionary) -> void:
	for node: Control in [rank_label, lap_view, minimap, item_button, pause_button]:
		node.visible = false
	results.open(_race, prize)
