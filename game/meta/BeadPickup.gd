class_name BeadPickup
extends Node3D

## Gold abacus bead dropped by enemies. Pops out, then magnets to the player.

signal collected

const MAGNET_RANGE := 4.5
const COLLECT_RANGE := 0.6

var player: Node3D
var _vel := Vector3.ZERO
var _age := 0.0

func _ready() -> void:
	var m := VoxelModel.new()
	add_child(m)
	m.pivot("b", Vector3.ZERO)
	m.box("b", Vector3(0.22, 0.16, 0.22), Vector3.ZERO, Color("ffcf4a"), true)
	m.box("b", Vector3(0.06, 0.24, 0.06), Vector3.ZERO, Color("7a4a1a"))
	_vel = Vector3(randf_range(-2, 2), randf_range(4, 6), randf_range(-2, 2))

func _physics_process(delta: float) -> void:
	_age += delta
	rotate_y(delta * 4.0)
	if _age < 0.5:
		_vel.y -= 18.0 * delta
		global_position += _vel * delta
		global_position.y = max(global_position.y, 1.15)
		return
	if not is_instance_valid(player):
		return
	var to := player.global_position + Vector3(0, 0.7, 0) - global_position
	var d := to.length()
	if d < COLLECT_RANGE:
		collected.emit()
		Sfx.play("res://assets/audio/sfx-tap.wav", 0.5)
		queue_free()
	elif d < MAGNET_RANGE or _age > 3.0:
		global_position += to.normalized() * min(d, (6.0 + _age * 6.0) * delta)
	else:
		global_position.y = 1.15 + sin(_age * 4.0) * 0.08
