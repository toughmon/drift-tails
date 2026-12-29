class_name CameraRig
extends Node3D
## 3인칭 추적 카메라. 부드럽게 따라가고, 멀미가 나지 않도록 흔들림은 넣지 않는다.

@export var distance := 6.4
@export var height := 3.0
@export var look_ahead := 5.0
@export var look_height := 1.1
@export var turn_smooth := 5.0
@export var base_fov := 70.0
@export var boost_fov := 76.0

var _kart: Kart
var _yaw := 0.0
var _y := 0.0
var _orbit := 0.0
var _celebrating := false

@onready var camera: Camera3D = $Camera3D


func follow(kart: Kart) -> void:
	_kart = kart
	_yaw = kart.heading
	_y = kart.global_position.y
	_update(0.0)


## 완주 후: 천천히 앞쪽으로 돌아가 레이서 얼굴을 보여 준다.
func celebrate() -> void:
	_celebrating = true


func _process(delta: float) -> void:
	if _kart:
		_update(delta)


func _update(delta: float) -> void:
	var xf := _kart.get_global_transform_interpolated()
	_yaw = lerp_angle(_yaw, xf.basis.get_euler().y, 1.0 - exp(-turn_smooth * delta))
	_y = lerpf(_y, xf.origin.y, 1.0 - exp(-10.0 * delta))
	if _celebrating:
		_orbit = lerpf(_orbit, PI * 0.86, 1.0 - exp(-1.6 * delta))
	var anchor := Vector3(xf.origin.x, _y, xf.origin.z)
	var view := Basis(Vector3.UP, _yaw + _orbit)
	var near := lerpf(1.0, 0.72, _orbit / PI)
	camera.global_position = anchor + view * Vector3(0, height * near, distance * near)
	var ahead := look_ahead * (1.0 - _orbit / PI)
	camera.look_at(anchor + Basis(Vector3.UP, _yaw) * Vector3(0, 0, -ahead) + Vector3.UP * look_height)
	var fov := boost_fov if _kart.is_boosting() else base_fov
	# 결과판이 오른쪽에 뜨므로 카트는 화면 왼쪽에 둔다
	camera.h_offset = 1.9 * _orbit / PI
	camera.fov = lerpf(camera.fov, fov, 1.0 - exp(-6.0 * delta))
