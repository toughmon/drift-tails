class_name Items
extends RefCounted
## 아이템 종류와 지급 확률. 새 아이템은 여기에 등록하고 ItemWorld.activate 에 효과를 붙인다.

enum { NONE, CHILI, BUBBLE, HONEY, PLANE, MAGNET, OIL, SPRING, CLOCK, CLUB, GONG, TALISMAN, GOURD, MAGPIE, CLOUD }

const INFO := {
	CHILI: {name = "고추 부스트", icon = preload("res://assets/icons/chili.png")},
	BUBBLE: {name = "비눗방울 실드", icon = preload("res://assets/icons/bubble.png")},
	HONEY: {name = "꿀 웅덩이", icon = preload("res://assets/icons/honey.png")},
	PLANE: {name = "종이비행기", icon = preload("res://assets/icons/plane.png")},
	MAGNET: {name = "자석", icon = preload("res://assets/icons/magnet.png")},
	OIL: {name = "기름통", icon = preload("res://assets/icons/oil.png")},
	SPRING: {name = "스프링 패드", icon = preload("res://assets/icons/spring.png")},
	CLOCK: {name = "스톱워치", icon = preload("res://assets/icons/clock.png")},
	CLUB: {name = "도깨비방망이", icon = preload("res://assets/icons/club.png")},
	GONG: {name = "징", icon = preload("res://assets/icons/gong.png")},
	TALISMAN: {name = "축지 부적", icon = preload("res://assets/icons/talisman.png")},
	GOURD: {name = "흥부네 박", icon = preload("res://assets/icons/gourd.png")},
	MAGPIE: {name = "까치떼", icon = preload("res://assets/icons/magpie.png")},
	CLOUD: {name = "심술 먹구름", icon = preload("res://assets/icons/cloud.png")},
}

## [1등일 때 가중치, 꼴찌일 때 가중치]
const WEIGHTS := {
	CHILI: [0.9, 3.0],
	BUBBLE: [2.6, 0.9],
	HONEY: [2.2, 0.4],
	OIL: [2.0, 0.4],
	GONG: [2.0, 0.6],
	SPRING: [1.5, 1.4],
	CLUB: [1.4, 1.8],
	TALISMAN: [1.2, 2.4],
	PLANE: [0.0, 1.9],
	MAGNET: [0.0, 2.2],
	GOURD: [0.4, 2.0],
	CLOUD: [0.0, 1.3],
}
## 앞에 겨냥할 카트가 있어야 하는 것. 1등에게는 나오지 않는다
const NEEDS_TARGET: Array[int] = [PLANE, MAGNET, GOURD, CLOUD]
## 크게 뒤처졌을 때만 드물게 나오는 것. [꼴찌, 그 앞, 그 앞...] 가중치
const LAST_ONLY := {
	CLOCK: [1.2, 0.5],
	MAGPIE: [2.0, 1.2, 0.6],
}


## 순위가 낮을수록 고추·자석·부적처럼 앞으로 치고 나가는 것, 1위는 실드·징·꿀처럼 지키는 것 위주.
## luck 만큼 순위가 더 낮은 것처럼 좋은 쪽으로 기울고, skip 에 있는 것은 나오지 않는다.
static func roll(rank: int, luck := 0.0, skip: Array[int] = [], total := 8) -> int:
	var t := clampf((rank - 1 + luck) / maxf(total - 1, 1), 0.0, 1.0)
	var table := {}
	for id: int in WEIGHTS:
		table[id] = lerpf(WEIGHTS[id][0], WEIGHTS[id][1], t)
	if rank == 1:
		for id in NEEDS_TARGET:
			table.erase(id)
	for id: int in LAST_ONLY:
		if total - rank < LAST_ONLY[id].size():
			table[id] = LAST_ONLY[id][total - rank]
	for id in skip:
		table.erase(id)
	var sum := 0.0
	for id: int in table:
		sum += table[id]
	var pick := randf() * sum
	for id: int in table:
		pick -= table[id]
		if pick < 0.0:
			return id
	return SPRING
