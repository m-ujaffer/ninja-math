class_name IsoCamera
extends Camera3D

## Fixed-angle orthographic camera that follows a target with smoothing,
## the classic action-dungeon view. Screen shake is trauma-based.

const PITCH_DEG := -38.0
const YAW_DEG := 45.0
const DISTANCE := 30.0
const FOLLOW_SHARPNESS := 6.0

@export var view_size := 19.0

var target: Node3D
var _focus := Vector3.ZERO
var _trauma := 0.0

func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	size = view_size
	near = 0.5
	far = 120.0
	rotation_degrees = Vector3(PITCH_DEG, YAW_DEG, 0)
	if target:
		_focus = target.global_position
	_place(Vector3.ZERO)

func snap() -> void:
	if target:
		_focus = target.global_position
		_place(Vector3.ZERO)

func shake(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)

func _process(delta: float) -> void:
	if target and is_instance_valid(target):
		_focus = _focus.lerp(target.global_position, 1.0 - exp(-FOLLOW_SHARPNESS * delta))
	var offset := Vector3.ZERO
	if _trauma > 0.0:
		var s := _trauma * _trauma * 0.35
		offset = Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))
		_trauma = max(0.0, _trauma - delta * 1.8)
	_place(offset)

func _place(offset: Vector3) -> void:
	var back := global_transform.basis.z  # camera looks along -Z
	global_position = _focus + Vector3(0, 0.8, 0) + back * DISTANCE + offset
