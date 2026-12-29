@tool
class_name KidButton
extends Button
## 고르면 통통 튀고 소리가 나는 큰 버튼. 마우스를 올려도 방향키로 옮겨도 똑같이 반응한다.

## 누를 때 나는 소리
@export var press_sound := &"ok"


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	focus_entered.connect(_on_focus)
	focus_exited.connect(_bounce.bind(1.0))
	mouse_entered.connect(func() -> void: if not has_focus() and not disabled and focus_mode != Control.FOCUS_NONE: grab_focus())
	pressed.connect(func() -> void: Sound.play(press_sound))


func _on_focus() -> void:
	_bounce(1.05)
	if is_visible_in_tree():
		Sound.play(&"move", randf_range(0.97, 1.03), -4.0)


func _bounce(to: float) -> void:
	pivot_offset = size * 0.5
	create_tween().tween_property(self, "scale", Vector2.ONE * to, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
