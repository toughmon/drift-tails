@tool
class_name Quality
extends RefCounted
## 화질. 외장 그래픽이면 전부 켜고, 내장 그래픽이면 무거운 것만 뺀다.
## 트랙 씬에는 좋은 쪽 값을 적어 두고, 약한 컴퓨터에서만 여기서 내린다.

## 3D 를 이 높이(세로 픽셀)까지 크게 그린 뒤 화면에 맞게 줄인다. 자잘한 무늬와 먼 곳이 또렷해진다.
const FINE_LINES := 2160.0
const MAX_SCALE := 1.5
## 내장 그래픽에서 3D 를 그리는 높이. 글자와 버튼은 언제나 화면 그대로 또렷하다.
const LIGHT_LINES := 600.0

## 잎과 풀을 빽빽하게 그릴지
static var rich := not _is_weak()


static func _is_weak() -> bool:
	return RenderingServer.get_video_adapter_type() in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU]


## 3D 가 나오는 씬마다 처음에 한 번 부른다
static func apply(scene: Node) -> void:
	if Engine.is_editor_hint():
		return
	var window := scene.get_tree().root
	ScreenKeys.install(window)
	if not window.size_changed.is_connected(_fit):
		window.size_changed.connect(_fit)
	_fit()
	if rich:
		return
	window.msaa_3d = Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	for node: WorldEnvironment in scene.find_children("*", "WorldEnvironment", true, false):
		node.environment.ssao_enabled = false
		node.environment.ssr_enabled = false
	# 그림자는 가까운 데만, 한 번에 그린다
	for sun: DirectionalLight3D in scene.find_children("*", "DirectionalLight3D", true, false):
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = minf(sun.directional_shadow_max_distance, 60.0)


static func _fit() -> void:
	var window := (Engine.get_main_loop() as SceneTree).root
	var tall := maxf(window.size.y, 1.0)
	window.scaling_3d_scale = clampf(FINE_LINES / tall, 1.0, MAX_SCALE) if rich else clampf(LIGHT_LINES / tall, 0.4, 1.0)
