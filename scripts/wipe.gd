class_name Wipe
extends CanvasLayer
## 씬을 바꾸는 동안 화면을 덮는 칼날 전환. Wipe.go(get_tree(), "res://...", "안내 글")

const CLOSE_TIME := 0.32
const OPEN_TIME := 0.45

var path := ""
var caption := ""

var _cover: ColorRect
var _label: Label


static func is_busy(tree: SceneTree) -> bool:
	return tree.root.has_node(^"Wipe")


static func go(tree: SceneTree, scene_path: String, text := "") -> void:
	if is_busy(tree):
		return # 이미 넘어가는 중이면 연타는 무시한다
	var w := Wipe.new()
	w.name = "Wipe"
	w.path = scene_path
	w.caption = text
	tree.root.add_child(w)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/wipe.gdshader")
	_cover.material = mat
	add_child(_cover)
	_label = Label.new()
	_label.text = caption
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override(&"font", HudStyle.TITLE_FONT)
	_label.add_theme_font_size_override(&"font_size", 120)
	_label.modulate.a = 0.0
	add_child(_label)
	_run()


func _run() -> void:
	await _slide(1.0, 0.0, CLOSE_TIME)
	_label.modulate.a = 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	# 새 씬이 자리 잡고 첫 장면을 그릴 때까지 덮어 둔다
	for i in 4:
		await get_tree().process_frame
	if caption != "":
		await get_tree().create_timer(0.7).timeout
	_label.modulate.a = 0.0
	await _slide(0.0, 1.0, OPEN_TIME)
	queue_free()


func _slide(from: float, to: float, time: float) -> void:
	_cover.material.set_shader_parameter(&"aspect", _cover.size.x / maxf(_cover.size.y, 1.0))
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _cover.material.set_shader_parameter(&"open", v), from, to, time).set_trans(Tween.TRANS_SINE)
	await tween.finished
