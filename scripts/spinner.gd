class_name Spinner
extends Node3D
## 제자리에서 천천히 도는 소품 (대관람차 등)

@export var axis := Vector3.BACK
@export var speed := 0.12


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	rotate(axis, speed * delta)
