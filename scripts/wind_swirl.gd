class_name WindSwirl
extends MeshInstance3D
## 카트를 휘감는 바람. 드리프트가 차오를 때 계속 돌고, 구슬을 먹거나 스프링으로 뛰면 한 번 확 돈다.

static var _material: ShaderMaterial

var _level := 0.0
var _color := WindRibbon.MINT
var _burst := 0.0 ## 1 → 0
var _burst_time := 0.5
var _from := 1.0
var _to := 1.0
var _spin := 0.0


func _ready() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/swirl.gdshader")
	mesh = ShapeKit.swirl()
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## 한 번 확 돈다. 반지름이 from 에서 to 로 바뀐다.
func burst(color: Color, from: float, to: float, time: float) -> void:
	_color = color
	_from = from
	_to = to
	_burst = 1.0
	_burst_time = time


## 매 프레임. level = 드리프트가 찬 정도 (0 이면 보이지 않음)
func update(delta: float, level: float, color: Color) -> void:
	_burst = move_toward(_burst, 0.0, delta / _burst_time)
	_level = lerpf(_level, level, 1.0 - exp(-7.0 * delta))
	visible = _burst > 0.0 or _level > 0.03
	if not visible:
		return
	var size := lerpf(1.5, 1.85, _level)
	var alpha := _level * 0.8
	var tint := color
	if _burst > 0.0:
		size = lerpf(_to, _from, _burst)
		alpha = minf(_burst * 2.0, 1.0) * 0.9
		tint = _color
	_spin = wrapf(_spin - delta * (9.0 if _burst > 0.0 else 5.0 + 4.0 * _level), 0.0, TAU)
	basis = Basis(Vector3.UP, _spin).scaled(Vector3(size, 1.0, size))
	tint.a = alpha
	set_instance_shader_parameter(&"tint", tint)
