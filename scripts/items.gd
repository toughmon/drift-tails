class_name Items
extends RefCounted
## 아이템 종류와 지급 확률. 새 아이템은 여기에 등록하고 ItemWorld.activate 에 효과를 붙인다.

enum { NONE, CHILI, BUBBLE, HONEY, PLANE, MAGNET, OIL, SPRING, CLOCK }

const INFO := {
	CHILI: {name = "고추 부스트", icon = preload("res://assets/icons/chili.png")},
	BUBBLE: {name = "비눗방울 실드", icon = preload("res://assets/icons/bubble.png")},
	HONEY: {name = "꿀 웅덩이", icon = preload("res://assets/icons/honey.png")},
	PLANE: {name = "종이비행기", icon = preload("res://assets/icons/plane.png")},
	MAGNET: {name = "자석", icon = preload("res://assets/icons/magnet.png")},
	OIL: {name = "기름통", icon = preload("res://assets/icons/oil.png")},
	SPRING: {name = "스프링 패드", icon = preload("res://assets/icons/spring.png")},
	CLOCK: {name = "스톱워치", icon = preload("res://assets/icons/clock.png")},
}

## [1등일 때 가중치, 꼴찌일 때 가중치]
const WEIGHTS := {
	CHILI: [0.6, 4.0],
	BUBBLE: [4.0, 1.0],
	HONEY: [3.2, 0.5],
	OIL: [2.8, 0.5],
	SPRING: [1.4, 1.6],
	PLANE: [0.0, 2.6],
	MAGNET: [0.0, 3.2],
}
## 스톱워치는 꼴찌와 그 바로 앞에게만, 그것도 드물게 나온다
const CLOCK_WEIGHT_LAST := 1.3
const CLOCK_WEIGHT_SECOND_LAST := 0.5


## 순위가 낮을수록 고추·자석·종이비행기, 1위는 실드·꿀·기름 위주.
## luck 만큼 순위가 더 낮은 것처럼 좋은 쪽으로 기운다.
static func roll(rank: int, luck := 0.0, total := 8) -> int:
	var t := clampf((rank - 1 + luck) / maxf(total - 1, 1), 0.0, 1.0)
	var table := {}
	for id: int in WEIGHTS:
		table[id] = lerpf(WEIGHTS[id][0], WEIGHTS[id][1], t)
	if rank == 1:
		table[PLANE] = 0.0
		table[MAGNET] = 0.0
	if rank == total:
		table[CLOCK] = CLOCK_WEIGHT_LAST
	elif rank == total - 1:
		table[CLOCK] = CLOCK_WEIGHT_SECOND_LAST
	var sum := 0.0
	for id: int in table:
		sum += table[id]
	var pick := randf() * sum
	for id: int in table:
		pick -= table[id]
		if pick < 0.0:
			return id
	return BUBBLE
