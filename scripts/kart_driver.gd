class_name KartDriver
extends Node
## 카트를 모는 쪽(사람 또는 AI)이 매 물리 프레임 채워 주는 입력.

var kart: Kart

## -1(왼쪽) ~ +1(오른쪽)
var steer := 0.0
## 드리프트를 걸고 싶은 방향. 0 이면 안 건다.
var drift_dir := 0.0
## 이번 프레임에 아이템을 쓸지
var use_item := false


func think(_delta: float) -> void:
	pass
