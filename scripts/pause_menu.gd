class_name PauseMenu
extends Control
## 일시정지. Esc·P·패드 Start, 또는 화면의 작은 버튼으로 연다.

var _race: RaceManager

@onready var resume: Button = %Resume


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	resume.pressed.connect(toggle)
	%Restart.pressed.connect(func() -> void: Wipe.go(get_tree(), Game.RACE_SCENE, Game.round_title()))
	%ToMenu.pressed.connect(func() -> void: Wipe.go(get_tree(), Game.MENU_SCENE))


func setup(race: RaceManager) -> void:
	_race = race


func can_open() -> bool:
	return _race != null and _race.state in [RaceManager.State.COUNTDOWN, RaceManager.State.RACING] and not _race.player.finished


func toggle() -> void:
	if Wipe.is_busy(get_tree()) or (not visible and not can_open()):
		return
	visible = not visible
	get_tree().paused = visible
	if visible:
		resume.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		Sound.play(&"back" if visible else &"ok")
		toggle()
		get_viewport().set_input_as_handled()


## 다른 앱으로 넘어가면 알아서 멈춘다
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready() and not visible:
		toggle()
