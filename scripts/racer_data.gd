@tool
class_name RacerData
extends Resource
## 레이서 한 명의 이름·색·성능. 성능 차이는 어린이가 체감 못 할 만큼 작게 둔다.

@export var id: StringName
@export var display_name := ""
## 선택 화면에 보이는 한 줄 소개
@export var tagline := ""

@export_group("색")
## 머신의 바탕색. 순위표와 미니맵에서도 이 색으로 알아본다
@export var kart_color := Color.RED
## 갑옷
@export var armor_color := Color("2a2c37")
## 금속 장식
@export var trim_color := Color("e9b23c")
## 눈, 배기구처럼 스스로 빛나는 부분
@export var glow_color := Color("35c8ff")

@export_group("성능 (1.0 = 기준)")
@export_range(0.9, 1.1, 0.01) var top_speed := 1.0
@export_range(0.8, 1.4, 0.01) var accel := 1.0
@export_range(0.8, 1.3, 0.01) var handling := 1.0
@export_range(0.8, 1.5, 0.01) var drift_charge := 1.0
## 아이템을 뽑을 때 순위를 이만큼 낮게 쳐 준다. 낮을수록 좋은 아이템이 잘 나온다
@export_range(0.0, 3.0, 0.5) var item_luck := 0.0
## 잔디 감속을 얼마나 덜 받는가. 0 = 그대로, 1 = 전혀 안 느려짐
@export_range(0.0, 1.0, 0.05) var grass_resist := 0.0
## 충돌에서 덜 밀리는 정도. 1보다 크면 덜 밀린다
@export_range(0.5, 2.5, 0.05) var weight := 1.0
