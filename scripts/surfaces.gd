@tool
class_name Surfaces
extends RefCounted
## 배경의 재질. 물체는 MeshKit 에 재질 종류(Kind)를 적어 넣기만 하면 되고, 그림은 셰이더가 입힌다.
## 텍스처는 tools/make_textures.py 가 만든다.

## 순서는 shaders/surface_kinds.gdshaderinc 와 같아야 한다
enum Kind { PAINT, ROCK, SNOW, WOOD, METAL, CONCRETE, BARK, SHINGLE, ICE, LEAF, PLANK, SOIL, GLASS, LINE }
## 결의 방향(UV)을 메시가 정해 줘야 하는 재질
const GRAINED: Array[int] = [Kind.WOOD, Kind.PLANK, Kind.SHINGLE]

const DETAIL := preload("res://assets/textures/surfaces.png")
const GRAIN: Texture2D = preload("res://assets/textures/noise.png")

static var _shared: Dictionary[StringName, ShaderMaterial] = {}


static func _make(shader: Shader, values := {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter(&"detail", DETAIL)
	mat.set_shader_parameter(&"grain", GRAIN)
	for key: StringName in values:
		mat.set_shader_parameter(key, values[key])
	return mat


## 각진 물체 모두가 함께 쓴다
static func solid() -> ShaderMaterial:
	if not _shared.has(&"solid"):
		_shared[&"solid"] = _make(preload("res://shaders/surface.gdshader"))
	return _shared[&"solid"]


## 나무·덤불·풀
static func foliage() -> ShaderMaterial:
	if not _shared.has(&"foliage"):
		_shared[&"foliage"] = _make(preload("res://shaders/foliage.gdshader"))
	return _shared[&"foliage"]


## 땅. colors = [평지 셋, 비탈 둘]
static func ground(kind: TrackTheme.Ground, colors: Array[Color], shore := Color.WHITE, shore_y := -1000.0) -> ShaderMaterial:
	var values := {&"flat_a": colors[0], &"flat_b": colors[1], &"flat_c": colors[2], &"steep_a": colors[3], &"steep_b": colors[4], &"shore": shore, &"shore_y": shore_y}
	match kind:
		TrackTheme.Ground.GRASS:
			values.merge({&"flat_layer": 1.0, &"flat_tile": 2.4})
		TrackTheme.Ground.LITTER:
			values.merge({&"flat_layer": 6.0, &"flat_tile": 3.4, &"flat_bump": 0.8})
		TrackTheme.Ground.SNOW:
			values.merge({&"flat_layer": 3.0, &"flat_tile": 4.2, &"flat_bump": 0.9, &"flat_rough": 0.62, &"steep_from": 0.33, &"glitter": 0.9})
	return _make(preload("res://shaders/ground.gdshader"), values)


static func road(theme: TrackTheme, half_width: float) -> ShaderMaterial:
	return _make(preload("res://shaders/road.gdshader"), {&"asphalt": theme.asphalt, &"dust": theme.skirt, &"half_width": half_width,
		&"wet": 1.0 if theme.wet else 0.0, &"left_light": RailBuilder.NEON_LEFT, &"right_light": RailBuilder.NEON_RIGHT})
