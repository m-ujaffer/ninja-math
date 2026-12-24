class_name Shuriken
extends Node3D

## Homing shuriken thrown by Sum Volley. Launches outward in a fan, then
## curves onto its target. Re-targets if its enemy dies mid-flight.

const SPEED := 14.0
const TURN := 9.0
const LIFETIME := 2.5

var damage := 1
var target: Node3D
var velocity := Vector3.ZERO
var _age := 0.0

func _ready() -> void:
	var m := VoxelModel.new()
	add_child(m)
	m.pivot("star", Vector3.ZERO)
	var steel := Color("dfe6ee")
	m.box("star", Vector3(0.5, 0.05, 0.12), Vector3.ZERO, steel, true)
	m.box("star", Vector3(0.12, 0.05, 0.5), Vector3.ZERO, steel, true)
	m.box("star", Vector3(0.14, 0.07, 0.14), Vector3.ZERO, Color("ffcf6a"), true)
	m.parts["star"].rotation.y = PI / 4

func _physics_process(delta: float) -> void:
	_age += delta
	rotate_y(delta * 25.0)
	if not is_instance_valid(target) or not target.is_alive():
		target = _nearest_enemy()
	if target:
		var aim: Vector3 = target.global_position + Vector3(0, 0.5, 0) - global_position
		velocity = velocity.lerp(aim.normalized() * SPEED, 1.0 - exp(-TURN * delta))
		if aim.length() < 0.45:
			target.take_hit(damage, velocity.normalized() * 2.0)
			queue_free()
			return
	global_position += velocity * delta
	if _age > LIFETIME:
		queue_free()

func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_d := 12.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var d := global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best
