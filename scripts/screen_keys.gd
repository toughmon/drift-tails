class_name ScreenKeys
extends Node
## 어느 화면에서나 통하는 창 단축키: F11 로 전체 화면을 켜고 끈다. (Alt+Enter 는 엔진이 해 준다)

static var _fitted := false


static func install(window: Window) -> void:
	if window.has_node(^"ScreenKeys"):
		return
	var node := ScreenKeys.new()
	node.name = "ScreenKeys"
	node.process_mode = Node.PROCESS_MODE_ALWAYS
	window.add_child.call_deferred(node)


static func is_full(window: Window) -> bool:
	return window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


## 큰 모니터에서 창이 조그맣게 뜨지 않도록 화면의 5분의 4 크기로 키운다. 창 크기를 따로 정해 켰으면 그대로 둔다.
static func fit_window(window: Window) -> void:
	if _fitted: # 메뉴로 돌아올 때마다 바꾸지 않는다
		return
	_fitted = true
	var start := Vector2i(ProjectSettings.get_setting("display/window/size/window_width_override"), ProjectSettings.get_setting("display/window/size/window_height_override"))
	if window.mode != Window.MODE_WINDOWED or window.size != start:
		return
	var desk := DisplayServer.screen_get_usable_rect(window.current_screen)
	var tall := int(minf(desk.size.y * 0.8, desk.size.x * 0.8 * 9.0 / 16.0))
	if tall <= start.y:
		return
	window.size = Vector2i(tall * 16 / 9, tall)
	window.position = desk.position + (desk.size - window.size) / 2


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11:
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if is_full(window) else Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ENTER and key.alt_pressed:
		get_viewport().set_input_as_handled() # 창은 엔진이 이미 바꿨다. 포커스가 있는 버튼까지 눌리지만 않게 한다
