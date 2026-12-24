class_name Nullling
extends CharacterBody3D

## Null's basic minion: a hopping shadow cube with glowing eyes.
## Chase → telegraph (red ground ring, it puffs up) → lunge → recover.
## The telegraph is long and obvious on purpose: the game is about math,
## not twitch reflexes, so every hit should feel avoidable.

signal died(enemy: Nullling)

enum State { SPAWN, CHASE, WINDUP, LUNGE, RECOVER, HURT, DEAD }

const RADIUS := 0.4
const BASE_SPEED := 2.6
const ATTACK_RANGE := 1.9
const WINDUP_TIME := 0.75
const LUNGE_TIME := 0.25
const LUNGE_SPEED := 9.0
const RECOVER_TIME := 0.8
const SEPARATION := 1.1
const DAMAGE := 2

var max_hp := 4
var hp := 4
var speed_mult := 1.0
var target: Node3D

var _state := State.SPAWN
var _state_t := 0.0
var _model: VoxelModel
var _ring: MeshInstance3D
var _knockback := Vector3.ZERO
var _lunge_dir := Vector3.ZERO
var _lunge_hit := false
var _bob_t := randf() * TAU

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.7, 0.8, 0.7)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.4
	add_child(cs)
	_build_model()
	_ring = Fx.ground_ring(ATTACK_RANGE * 0.6, Color(1, 0.15, 0.1, 0.0))
	add_child(_ring)
	speed_mult = Difficulty.get_enemy_speed_mult(GameState.mode)
	hp = max_hp
	# Rise out of the ground.
	_model.position.y = -0.9
	_model.scale = Vector3.ONE * 0.6
	var t := create_tween().set_parallel(true)
	t.tween_property(_model, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_model, "scale", Vector3.ONE, 0.6)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.2, 0), Color("5a2a7a"), 12, 3.0)

func _build_model() -> void:
	_model = VoxelModel.new()
	add_child(_model)
	var shadow := Color("452a5e")
	var shade := Color("6a3f8c")
	var eye := Color("ff4fd8")
	_model.pivot("body", Vector3(0, 0.15, 0))
	_model.box("body", Vector3(0.72, 0.62, 0.72), Vector3(0, 0.36, 0), shadow)
	_model.box("body", Vector3(0.76, 0.14, 0.76), Vector3(0, 0.7, 0), shade)          # brow ridge
	_model.box("body", Vector3(0.18, 0.14, 0.05), Vector3(-0.16, 0.48, 0.37), eye, true)
	_model.box("body", Vector3(0.18, 0.14, 0.05), Vector3(0.16, 0.48, 0.37), eye, true)
	# Faint magenta under-glow so the dark body reads against dark ground.
	var glow := OmniLight3D.new()
	glow.light_color = eye
	glow.light_energy = 0.8
	glow.omni_range = 1.6
	glow.position = Vector3(0, 0.5, 0.5)
	_model.parts["body"].add_child(glow)
	_model.box("body", Vector3(0.3, 0.05, 0.05), Vector3(0, 0.28, 0.37), Color("120a18"))  # mouth
	_model.box("body", Vector3(0.12, 0.22, 0.12), Vector3(-0.22, 0.82, -0.1), shade)   # horns
	_model.box("body", Vector3(0.12, 0.22, 0.12), Vector3(0.22, 0.82, -0.1), shade)
	for side in [-1, 1]:
		var leg := "leg_l" if side < 0 else "leg_r"
		_model.pivot(leg, Vector3(0.2 * side, 0.18, 0))
		_model.box(leg, Vector3(0.18, 0.2, 0.22), Vector3(0, -0.08, 0.02), shadow)

func is_alive() -> bool:
	return _state != State.DEAD

func get_radius() -> float:
	return RADIUS

func _set_state(s: State) -> void:
	_state = s
	_state_t = 0.0

func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return
	_state_t += delta
	var to_target := Vector3.ZERO
	var dist := INF
	if is_instance_valid(target):
		to_target = target.global_position - global_position
		to_target.y = 0
		dist = to_target.length()

	var desired := Vector3.ZERO
	match _state:
		State.SPAWN:
			if _state_t > 0.6:
				_set_state(State.CHASE)
		State.CHASE:
			if dist < ATTACK_RANGE:
				_set_state(State.WINDUP)
				Sfx.play("res://assets/audio/sfx-tap.wav", 0.4)
			elif dist < INF:
				desired = to_target.normalized() * BASE_SPEED * speed_mult + _separation()
		State.WINDUP:
			var k := _state_t / (WINDUP_TIME / speed_mult)
			(_ring.mesh.material as StandardMaterial3D).albedo_color.a = 0.15 + 0.35 * k
			_model.scale = Vector3(1.0 + 0.15 * k, 1.0 - 0.15 * k, 1.0 + 0.15 * k)
			if dist < INF:
				_face(to_target)
			if k >= 1.0:
				_lunge_dir = to_target.normalized() if dist > 0.01 else Vector3.FORWARD
				_lunge_hit = false
				_model.scale = Vector3.ONE
				_set_state(State.LUNGE)
		State.LUNGE:
			desired = _lunge_dir * LUNGE_SPEED
			if not _lunge_hit and dist < RADIUS + 0.55 and target.has_method("take_damage"):
				_lunge_hit = true
				target.take_damage(DAMAGE, _lunge_dir)
			if _state_t > LUNGE_TIME:
				(_ring.mesh.material as StandardMaterial3D).albedo_color.a = 0.0
				_set_state(State.RECOVER)
		State.RECOVER:
			if _state_t > RECOVER_TIME / speed_mult:
				_set_state(State.CHASE)
		State.HURT:
			if _state_t > 0.25:
				_set_state(State.CHASE)

	velocity.x = desired.x + _knockback.x
	velocity.z = desired.z + _knockback.z
	velocity.y = -5.0 if not is_on_floor() else -0.5
	_knockback = _knockback.move_toward(Vector3.ZERO, 25.0 * delta)
	move_and_slide()
	if desired.length() > 0.1 and _state == State.CHASE:
		_face(desired)
	_animate(delta, desired.length())

func _separation() -> Vector3:
	var push := Vector3.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not e.is_alive():
			continue
		var away: Vector3 = global_position - e.global_position
		away.y = 0
		var d := away.length()
		if d < SEPARATION and d > 0.001:
			push += away / d * (SEPARATION - d) * 3.0
	return push

func _face(dir: Vector3) -> void:
	if dir.length() > 0.01:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(dir.x, dir.z), 0.25)

func _animate(delta: float, speed: float) -> void:
	_bob_t += delta * (4.0 + speed * 2.5)
	if _state == State.CHASE or _state == State.LUNGE:
		_model.parts["body"].position.y = 0.15 + abs(sin(_bob_t)) * 0.18
		_model.parts["leg_l"].rotation.x = sin(_bob_t) * 0.7
		_model.parts["leg_r"].rotation.x = -sin(_bob_t) * 0.7
	else:
		_model.parts["body"].position.y = lerp(_model.parts["body"].position.y, 0.15, 0.2)

func take_hit(damage: int, knockback: Vector3) -> void:
	if _state == State.DEAD:
		return
	hp -= damage
	_knockback = knockback
	_model.flash(Color(1, 1, 1, 0.8), 0.1)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color("b06aff"), 6, 3.0)
	Fx.popup_text(get_parent(), global_position + Vector3(0, 1.3, 0), str(damage), Color("fff27a"))
	(_ring.mesh.material as StandardMaterial3D).albedo_color.a = 0.0
	if hp <= 0:
		_die()
	elif _state != State.LUNGE:
		_set_state(State.HURT)

func _die() -> void:
	_set_state(State.DEAD)
	remove_from_group("enemies")
	collision_layer = 0
	died.emit(self)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color("6a3a8a"), 22, 5.0)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color("ff4fd8"), 8, 3.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(_model, "scale", Vector3(1.4, 0.05, 1.4), 0.2)
	t.tween_property(_model, "position:y", -0.2, 0.2)
	t.chain().tween_callback(queue_free)
