extends Node
## 터치 조작: 화면 왼쪽/오른쪽 절반을 누르면 조향, 아이템 버튼을 누르면 사용.
## 키보드·패드와 같은 입력 액션으로 바꿔 주므로 나머지 코드는 터치를 몰라도 된다.

@export var item_button: ItemButton
@export var pause_button: Control

var _fingers: Dictionary[int, StringName] = {}


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed:
		if get_tree().paused or (pause_button.visible and pause_button.get_global_rect().has_point(touch.position)):
			return
		_press(touch.index, _action_at(touch.position))
	else:
		_release(touch.index)


func _action_at(at: Vector2) -> StringName:
	if item_button.visible and item_button.covers(at):
		return &"use_item"
	return &"steer_left" if at.x < item_button.get_viewport_rect().size.x * 0.5 else &"steer_right"


func _press(finger: int, action: StringName) -> void:
	_fingers[finger] = action
	Input.action_press(action)


func _release(finger: int) -> void:
	if not _fingers.has(finger):
		return
	var action := _fingers[finger]
	_fingers.erase(finger)
	if not _fingers.values().has(action):
		Input.action_release(action)


## 일시정지 중에 손을 떼면 알 수 없으므로, 멈추거나 화면을 떠날 때 모두 놓은 것으로 친다
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		for finger: int in _fingers.keys():
			_release(finger)
