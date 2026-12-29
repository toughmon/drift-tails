class_name PlayerDriver
extends KartDriver
## 키보드·패드·터치 입력. 터치는 HUD 의 TouchControls 가 같은 액션으로 넣어 준다.

const FULL_STEER := 0.9
const KEEP_DRIFT := 0.3


func think(_delta: float) -> void:
	steer = Input.get_axis(&"steer_left", &"steer_right")
	use_item = Input.is_action_just_pressed(&"use_item")
	# 끝까지 꺾으면 드리프트. 한 번 걸리면 조금 느슨하게 잡아도 이어진다.
	if absf(steer) >= FULL_STEER:
		drift_dir = signf(steer)
	elif kart.drifting and steer * kart.drift_dir > KEEP_DRIFT:
		drift_dir = kart.drift_dir
	else:
		drift_dir = 0.0
