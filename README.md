# 드리프트 테일즈 (Drift Tails)

도깨비, 구미호, 저승사자, 해태, 이무기, 삼족오, 불가사리, 백호가 달리는 카트 레이싱. 조작은 어린이도 할 수 있게 쉽다. Godot 4.8 / GDScript.
기획은 [GAME_DESIGN.md](GAME_DESIGN.md), 컨셉 그림은 `concept/`.

## 실행

Godot 4.8에서 이 폴더를 열고 F5. 명령줄에서는 `godot --path .`

| 동작 | 키보드 | 패드 | 터치 |
|---|---|---|---|
| 조향 | ← → / A D | 왼쪽 스틱, 십자키 | 화면 왼쪽/오른쪽 절반 |
| 아이템 | Space | A B X Y L R | 오른쪽 아래 큰 버튼 |
| 잠깐 멈춤 | Esc / P | Start | 왼쪽 위 II 버튼 |
| 메뉴 | 방향키, Enter, Esc | 십자키·스틱, A, B | 누르기 |
| 전체 화면 | F11 / Alt+Enter | | |

가속은 자동. 커브에서 방향키를 끝까지 누르고 있으면 드리프트가 걸리고, 빠져나오면 부스트가 터진다.

## 게임 흐름

메뉴 → 레이서 고르기(난이도도 여기서) → 레이스 2바퀴 → 결과와 보상 → 시상대

- **그랑프리**: 네 트랙을 차례로 달리고 점수(10·8·6·5·4·3·2·1)를 모아 시상대에 선다.
- **한 판 달리기**: 트랙 하나를 골라 달린다.
- 몇 등이든 완주하면 코인과 스티커를 준다. 스티커는 트랙 4 × 레이서 8 = 32장.

## 구조

| 위치 | 내용 |
|---|---|
| `scenes/menu.tscn` | 첫 화면. 페이지 전환은 `scripts/menu.gd`, 뒤의 3D 무대는 `menu_stage.gd` |
| `scenes/race.tscn` | 레이스 한 판. 흐름·순위·AI 속도는 `race_manager.gd` |
| `scenes/podium.tscn` | 시상대 |
| `scenes/kart.tscn` | 카트. 속도·조향·드리프트 값은 인스펙터에서, 이펙트는 `kart_effects.gd`, 소리는 `kart_audio.gd` |
| `scenes/tracks/` | 트랙 4종. `Path` 곡선을 고치고 "도로 다시 만들기"를 누르면 도로·벽·배경·미니맵·AI 길이 따라 바뀐다 |
| `scripts/game.gd` | 고른 레이서·트랙·난이도, 컵 점수, 트랙 목록 (씬이 바뀌어도 남는 값) |
| `scripts/save_data.gd` | 저장: `user://save.cfg` (코인, 스티커, 우승컵, 소리 크기) |
| `scripts/items.gd`, `item_world.gd` | 아이템 종류·순위별 확률·효과 |
| `racers/*.tres`, `themes/*.tres` | 레이서 능력치와 색, 트랙별 색, 메뉴 디자인(`ui.tres`) |

모델은 모두 코드로 만든 메시다. Blender 모델로 바꿀 때는 `kart_model.gd`의 함수만 맞추면 된다.

| 모델 | 위치 |
|---|---|
| 레이서 8명 (몸, 눈, 등 뒤 장식) | `racer_kit.gd` |
| 머신 8대와 바퀴 | `machine_kit.gd` |
| 기와 성문, 청사초롱, 보름달 | `hanok_kit.gd` |
| 옛이야기 아이템 (방망이, 징, 부적, 박, 까치, 먹구름) | `item_kit.gd` |
| 갑옷판·뿔·재질을 찍어 내는 도구 | `forge_kit.gd` (← `soft_kit.gd` ← `mesh_kit.gd`) |
| 트랙 배경 | `prop_kit.gd`, `*_scenery.gd` |

화면의 질감과 화질은 아래에서 정한다.

| 내용 | 위치 |
|---|---|
| 재질 종류(바위·눈·나무·금속·콘크리트…)와 재질 만들기 | `surfaces.gd`, 재질별 무늬·거칠기 표는 `shaders/surface_kinds.gdshaderinc` |
| 도로, 땅, 하늘, 나뭇잎, 카트 | `shaders/road`, `ground`, `sky`, `foliage`, `kart` (`.gdshader`) |
| 표면 무늬 그림 | `tools/make_textures.py` → `assets/textures/` |
| 화질. 내장 그래픽이면 자동으로 가볍게 | `quality.gd` |
| 창 크기와 전체 화면 | `screen_keys.gd` |

불투명한 재질을 새로 만들 때는 셰이더면 `VERTEX` 를 한 번 써 주고, `StandardMaterial3D` 면 `grow` 를 켠다. 빼먹으면 AMD 그래픽에서 물체가 검게 깨진다.

레이서 색은 `racers/*.tres` 의 `kart_color`(바탕), `armor_color`(갑옷), `trim_color`(금속), `glow_color`(빛)에서 고친다. 고친 뒤에는 `tools/make_pictures.gd` 로 얼굴 그림을 다시 뽑는다.

## 자주 만질 값

| 바꾸고 싶은 것 | 위치 |
|---|---|
| 난이도(AI 속도) | `race_manager.gd`의 `SKILLS`. 바꾼 뒤 `tests/run_sims.sh`로 순위를 본다 |
| 뒤처지거나 앞설 때의 보정 | `race_manager.gd`의 `RUBBER_MAX`, `_rubber()` |
| 아이템이 나올 확률 | `items.gd`의 `WEIGHTS` (1등일 때, 꼴찌일 때), `LAST_ONLY` (뒤처졌을 때만) |
| 맞은 뒤 다시 맞지 않는 시간 | `kart.gd`의 `mercy_time` |
| 바람 구슬 줄 간격, 한 줄 개수, 되살아나는 시간 | `orb_field.gd` |
| 들고 다니는 아이템 수 | `kart.gd`의 `ITEM_SLOTS` (화면의 칸은 `item_button.gd`) |
| AI 가 아이템을 아껴 두는 시간 | `ai_driver.gd`의 `_think_time()` |
| 트랙의 미끄러운 구간·다리·터널·부스트 패드 | 트랙 씬의 인스펙터 (출발선부터의 거리) |

## 시험

```bash
GODOT=godot tests/run_all.sh        # 전부 (1~2분)
GODOT=godot tests/run_sims.sh       # 봇 레이스만: 잘하는 / 서툰 / 가만히 있는 / 벽만 미는 / 거꾸로 가는 플레이어
GODOT=godot tests/run_sims.sh "kid:4" "snow_lake" --hard   # 봇, 트랙, 난이도 "보통"

# 1080p 프레임 시간과 드로우콜 (창이 뜬다)
godot --path . --resolution 1920x1080 --disable-vsync --script res://tests/perf.gd
```

시험은 진짜 저장 파일을 건드리지 않는다.

## 도구

| 파일 | 하는 일 |
|---|---|
| `tools/shots.gd` | 레이스 화면을 정해진 시각에 PNG로 저장. 아이템 상황을 만들어 찍을 수도 있다 |
| `tools/track_photo.gd` | 트랙만 불러와 원하는 지점에서 사진 찍기 |
| `tools/make_pictures.gd` | 레이서 얼굴, 트랙 그림, 앱 아이콘을 게임 모델에서 다시 뽑기 |
| `tools/make_textures.py` | 아스팔트·바위·눈·나무 같은 표면 무늬 합성 (`pip install numpy scipy pillow`) |
| `tools/make_curves.gd` | 트랙 중심선 원본 (에디터에서 고친 곡선을 덮어쓰니 주의) |
| `tools/make_audio.py` | 음악과 효과음 합성 (`pip install numpy scipy soundfile`) |
| `tools/crop_icons.py` | 컨셉 시트에서 아이템 그림 오려 내기 |

## 에셋

- 글꼴: Black Han Sans(제목), Do Hyeon(본문) — 둘 다 SIL Open Font License 1.1, `assets/fonts/*-OFL.txt`
- 레이서와 머신: 우리 옛이야기에서 새로 그린 것
- 음악·효과음: 전부 `tools/make_audio.py`로 새로 만든 것
- 표면 무늬: 전부 `tools/make_textures.py`로 계산해 만든 것. 가져다 쓴 사진은 없다
- 아이템 그림: 여덟은 `concept/items-8-icons.webp`에서 오려 낸 것, 여섯은 `tools/make_pictures.gd -- items`로 게임 모델(`item_kit.gd`)을 찍은 것
