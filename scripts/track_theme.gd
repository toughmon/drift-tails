@tool
class_name TrackTheme
extends Resource
## 트랙의 겉모습: 도로·갓길·가드레일 색과 종류. 배경은 각 트랙 씬의 Scenery 가 맡는다.

enum Rail { METAL, WOOD, NEON }
enum Patch { ICE, LEAVES }
enum Ground { GRASS, LITTER, SNOW, DECK }

@export_group("도로")
@export var asphalt := Color("5f6067")
@export var line := Color("eceae2")
@export var kerb_a := Color("d8402f")
@export var kerb_b := Color("f3efe6")
## 비 온 뒤처럼 반짝이는 도로
@export var wet := false

@export_group("갓길")
## 갓길 바닥의 재질. DECK 는 고가도로의 콘크리트
@export var ground := Ground.GRASS
@export var shoulder_a := Color("78ab3c")
@export var shoulder_b := Color("66982f")
@export var skirt := Color("a98f63")
## 갓길을 달릴 때 튀는 먼지 색
@export var dust := Color("9ccb62")

@export_group("가드레일")
@export var rail := Rail.METAL
@export var rail_color := Color("b4bcc6")
@export var post_color := Color("757c86")
@export var post_cap := Color("757c86")

@export_group("특수 구간")
@export var patch := Patch.ICE
@export var plank := Color("a8703c")
## 트랙 전체가 기둥 위에 떠 있는 고가도로인지
@export var elevated := false
