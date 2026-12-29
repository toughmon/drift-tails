extends Node3D
## 첫 화면. 제목 → 레이서 고르기 → 트랙 고르기, 그리고 스티커북과 설정.

const CARD := Vector2(420, 460)

var _pages: Dictionary[StringName, Control] = {}
var _page := &""
var _cup := false
var _faces: Array[Button] = []
var _tracks: Array[Button] = []

@onready var stage: MenuStage = $Stage
@onready var racer_name: Label = %RacerName
@onready var tagline: Label = %Tagline
@onready var face_grid: GridContainer = %Faces
@onready var track_row: HBoxContainer = %Tracks
@onready var easy: Button = %Easy
@onready var normal: Button = %Normal


func _ready() -> void:
	ScreenKeys.fit_window(get_window())
	SaveData.load_file()
	Sound.apply_levels()
	Sound.music(&"menu")
	_pages = {title = %TitlePage, racer = %RacerPage, track = %TrackPage, sticker = %StickerPage, setting = %SettingPage}
	_build_faces()
	_build_tracks()
	_wire_buttons()
	_show(&"title")


func _wire_buttons() -> void:
	%CupButton.pressed.connect(func() -> void: _pick_racer(true))
	%SingleButton.pressed.connect(func() -> void: _pick_racer(false))
	%StickerButton.pressed.connect(func() -> void: _show(&"sticker"))
	%SettingButton.pressed.connect(func() -> void: _show(&"setting"))
	%RacerOk.pressed.connect(_on_racer_ok)
	for back: Button in [%RacerBack, %StickerBack, %SettingBack, %TrackBack]:
		back.pressed.connect(_back)
	var level := ButtonGroup.new()
	for data: Array in [[easy, Game.Difficulty.EASY], [normal, Game.Difficulty.NORMAL]]:
		var b: Button = data[0]
		b.button_group = level
		b.button_pressed = Game.difficulty == data[1]
		b.pressed.connect(func() -> void: Game.difficulty = data[1])
	for data: Array in [[%MusicSlider, true], [%SfxSlider, false]]:
		var slider: HSlider = data[0]
		slider.max_value = SaveData.LEVELS
		slider.value = SaveData.music_level if data[1] else SaveData.sfx_level
		slider.value_changed.connect(_on_level.bind(data[1]))
	var follow := func() -> void: %FullScreen.set_pressed_no_signal(ScreenKeys.is_full(get_window()))
	follow.call()
	get_window().size_changed.connect(follow) # F11 로 바꿨을 때도 버튼이 맞게 보이도록
	tree_exiting.connect(func() -> void: get_window().size_changed.disconnect(follow))
	%FullScreen.toggled.connect(func(on: bool) -> void: get_window().mode = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED)
	%Quit.pressed.connect(_quit)
	# 태블릿에는 창 크기와 끝내기가 필요 없다
	var desktop := not OS.has_feature("mobile")
	%FullScreen.visible = desktop
	%Quit.visible = desktop


func _quit() -> void:
	SaveData.save_file()
	await get_tree().create_timer(0.15).timeout # 버튼 소리가 끊기지 않게
	Sound.stop_all()
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and _page != &"title":
		Sound.play(&"back")
		_back()


func _show(page: StringName) -> void:
	_page = page
	for id in _pages:
		_pages[id].visible = id == page
	var focus: Control
	match page:
		&"title":
			stage.show_all()
			focus = %CupButton
		&"racer":
			_choose_racer(_index_of(Game.racer_id))
			focus = _faces[_index_of(Game.racer_id)]
		&"track":
			stage.show_none()
			_refresh_tracks()
			focus = _tracks[Game.track_index]
		&"sticker":
			stage.show_all()
			_build_stickers()
			focus = %StickerBack
		&"setting":
			stage.show_all()
			focus = %MusicSlider
	focus.grab_focus()


func _back() -> void:
	SaveData.save_file()
	_show(&"racer" if _page == &"track" else &"title")


# --- 레이서 고르기 ------------------------------------------------------------

func _pick_racer(cup: bool) -> void:
	_cup = cup
	%RacerOk.text = "출발!" if cup else "다음"
	_show(&"racer")


func _build_faces() -> void:
	var group := ButtonGroup.new()
	for i in Game.RACERS.size():
		var b := KidButton.new()
		b.theme_type_variation = &"PickButton"
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(212, 212)
		var face := FaceBadge.new()
		face.racer = Game.RACERS[i]
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 13)
		b.add_child(face)
		b.focus_entered.connect(_choose_racer.bind(i))
		# 이미 고른 얼굴을 한 번 더 누르면 바로 다음으로
		b.pressed.connect(func() -> void: if b.has_meta(&"chosen"): _on_racer_ok())
		face_grid.add_child(b)
		_faces.append(b)


func _index_of(id: StringName) -> int:
	return Game.RACERS.find_custom(func(r: RacerData) -> bool: return r.id == id)


func _choose_racer(index: int) -> void:
	var racer := Game.RACERS[index]
	var changed := racer.id != Game.racer_id
	Game.racer_id = racer.id
	racer_name.text = racer.display_name
	tagline.text = racer.tagline
	for i in _faces.size():
		_faces[i].set_pressed_no_signal(i == index)
		_faces[i].remove_meta(&"chosen")
	# 같은 클릭 안에서 바로 넘어가지 않도록 한 박자 뒤에 표시한다
	(func() -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		if Game.racer_id == racer.id:
			_faces[index].set_meta(&"chosen", true)).call()
	if _page == &"racer" or changed:
		stage.show_racer(index)


func _on_racer_ok() -> void:
	SaveData.save_file()
	if not _cup:
		_show(&"track")
		return
	Game.start_cup()
	Wipe.go(get_tree(), Game.RACE_SCENE, Game.round_title())


# --- 트랙 고르기 -------------------------------------------------------------

func _build_tracks() -> void:
	for i in Game.TRACKS.size():
		var info := Game.TRACKS[i]
		var card := KidButton.new()
		card.theme_type_variation = &"PickButton"
		card.custom_minimum_size = CARD
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
		column.add_theme_constant_override(&"separation", 10)
		card.add_child(column)
		var picture := TextureRect.new()
		picture.texture = load("res://assets/thumbs/%s.webp" % info.id)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.custom_minimum_size = Vector2(0, 240)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(picture)
		var title := Label.new()
		title.text = info.name
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override(&"font_size", 56)
		title.add_theme_font_override(&"font", preload("res://assets/fonts/BlackHanSans-Regular.ttf"))
		column.add_child(title)
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override(&"separation", 24)
		column.add_child(line)
		var stars := StarRow.new()
		stars.filled = info.stars
		line.add_child(stars)
		var sticker := FaceBadge.new()
		sticker.name = "Sticker"
		sticker.custom_minimum_size = Vector2(76, 76)
		sticker.ring = info.color
		line.add_child(sticker)
		card.set_meta(&"sticker", sticker)
		card.pressed.connect(_on_track.bind(i))
		track_row.add_child(card)
		_tracks.append(card)


## 지금 고른 레이서로 이 트랙의 스티커를 받았는지 보여 준다
func _refresh_tracks() -> void:
	for i in _tracks.size():
		var sticker: FaceBadge = _tracks[i].get_meta(&"sticker")
		sticker.racer = Game.racer(Game.racer_id)
		sticker.locked = not SaveData.has_sticker(Game.TRACKS[i].id, Game.racer_id)

func _on_track(index: int) -> void:
	Game.start_single(index)
	Wipe.go(get_tree(), Game.RACE_SCENE, Game.track_info().name)


# --- 스티커북과 설정 -----------------------------------------------------------

func _build_stickers() -> void:
	var rows: VBoxContainer = %StickerRows
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	for info in Game.TRACKS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 18)
		var label := Label.new()
		label.text = info.name
		label.custom_minimum_size.x = 250
		label.add_theme_color_override(&"font_color", (info.color as Color).lightened(0.35))
		label.add_theme_font_size_override(&"font_size", 48)
		row.add_child(label)
		for racer in Game.RACERS:
			var badge := FaceBadge.new()
			badge.racer = racer
			badge.ring = info.color
			badge.locked = not SaveData.has_sticker(info.id, racer.id)
			badge.custom_minimum_size = Vector2(124, 124)
			row.add_child(badge)
		rows.add_child(row)
	%StickerCount.text = "스티커 %d / %d     코인 %d     우승컵 %d" % [SaveData.stickers.size(), Game.TRACKS.size() * Game.RACERS.size(), SaveData.coins, SaveData.cups]


func _on_level(value: float, is_music: bool) -> void:
	if is_music:
		SaveData.music_level = int(value)
	else:
		SaveData.sfx_level = int(value)
	Sound.apply_levels()
	Sound.play(&"orb")
