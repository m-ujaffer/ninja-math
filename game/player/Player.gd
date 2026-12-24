class_name Player
extends CharacterBody3D

## Kiko, the ninja apprentice. Movement is camera-relative on the iso grid,
## the katana is a 3-hit combo with auto-aim toward the nearest enemy (kind
## to young players and to touch controls), and a dodge roll grants i-frames.
## Hits build Focus, which pays for math powers (see Level / MathChallenge).

signal health_changed(hp: int, max_hp: int)
signal focus_changed(focus: float, max_focus: float)
signal died
signal hit_enemy(enemy: Node, damage: int)

const HP_PER_HEART := 4
const MOVE_SPEED := 5.2
const ACCEL := 40.0
const DODGE_SPEED := 11.0
const DODGE_TIME := 0.28
const DODGE_COOLDOWN := 0.55
const HURT_IFRAMES := 0.9
const ATTACK_RANGE := 2.0
const ATTACK_ARC_DEG := 120.0
const AUTO_AIM_RANGE := 4.5
const COMBO := [
	{"damage": 1, "duration": 0.30, "lunge": 2.5},
	{"damage": 1, "duration": 0.30, "lunge": 2.5},
	{"damage": 2, "duration": 0.45, "lunge": 4.0},
]
const COMBO_RESET := 0.6
const MAX_FOCUS := 100.0
const FOCUS_PER_HIT := 14.0

## Camera yaw the input is relative to (IsoCamera uses 45°).
var camera_yaw_deg := 45.0

var max_hp := 20
var hp := 20
var focus := 0.0
var controls_locked := false

var _model: VoxelModel
var _facing := Vector3(0, 0, 1)
var _dodge_t := 0.0
var _dodge_cd := 0.0
var _dodge_dir := Vector3.ZERO
var _iframes := 0.0
var _attack_t := 0.0
var _combo_index := 0
var _combo_timer := 0.0
var _anim_t := 0.0
var _knockback := Vector3.ZERO
var _dead := false

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.5
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.75
	add_child(cs)
	_build_model()
	max_hp = Difficulty.get_max_hearts(GameState.mode) * HP_PER_HEART
	hp = max_hp
	health_changed.emit.call_deferred(hp, max_hp)
	focus_changed.emit.call_deferred(focus, MAX_FOCUS)

func _build_model() -> void:
	_model = VoxelModel.new()
	add_child(_model)
	var gi := Color("232c4a")
	var gi_dark := Color("161b30")
	var skin := Color("f0c29a")
	var band := Color("d23a2e")
	_model.pivot("body", Vector3(0, 0.62, 0))
	_model.box("body", Vector3(0.5, 0.55, 0.3), Vector3(0, 0.28, 0), gi)
	_model.box("body", Vector3(0.52, 0.08, 0.32), Vector3(0, 0.05, 0), band)  # belt
	_model.pivot("head", Vector3(0, 0.56, 0), "body")
	_model.box("head", Vector3(0.46, 0.44, 0.44), Vector3(0, 0.22, 0), skin)
	_model.box("head", Vector3(0.48, 0.2, 0.46), Vector3(0, 0.36, 0), gi_dark)  # hood
	_model.box("head", Vector3(0.48, 0.12, 0.46), Vector3(0, 0.02, 0), gi_dark)  # mask
	_model.box("head", Vector3(0.5, 0.07, 0.48), Vector3(0, 0.24, 0), band)     # headband
	_model.box("head", Vector3(0.08, 0.06, 0.3), Vector3(0.12, 0.26, -0.36), band)  # band tail
	_model.box("head", Vector3(0.08, 0.06, 0.24), Vector3(-0.06, 0.22, -0.32), band)
	_model.box("head", Vector3(0.08, 0.08, 0.02), Vector3(-0.11, 0.15, 0.225), Color.WHITE)  # eyes
	_model.box("head", Vector3(0.08, 0.08, 0.02), Vector3(0.11, 0.15, 0.225), Color.WHITE)
	_model.box("head", Vector3(0.04, 0.06, 0.03), Vector3(-0.1, 0.15, 0.23), Color.BLACK)
	_model.box("head", Vector3(0.04, 0.06, 0.03), Vector3(0.1, 0.15, 0.23), Color.BLACK)
	for side in [-1, 1]:
		var arm := "arm_l" if side < 0 else "arm_r"
		_model.pivot(arm, Vector3(0.33 * side, 0.5, 0), "body")
		_model.box(arm, Vector3(0.16, 0.48, 0.18), Vector3(0, -0.22, 0), gi)
		_model.box(arm, Vector3(0.17, 0.1, 0.19), Vector3(0, -0.44, 0), skin)
		var leg := "leg_l" if side < 0 else "leg_r"
		_model.pivot(leg, Vector3(0.13 * side, 0.62, 0))
		_model.box(leg, Vector3(0.2, 0.62, 0.22), Vector3(0, -0.31, 0), gi_dark)
	# Katana in the right hand, pointing forward.
	_model.pivot("katana", Vector3(0, -0.46, 0.05), "arm_r")
	_model.box("katana", Vector3(0.06, 0.06, 0.22), Vector3(0, 0, 0.08), Color("4a2a1a"))
	_model.box("katana", Vector3(0.16, 0.04, 0.04), Vector3(0, 0, 0.2), Color("c9a24a"))
	_model.box("katana", Vector3(0.04, 0.05, 0.85), Vector3(0, 0, 0.64), Color("dfe6ee"))

func _physics_process(delta: float) -> void:
	if _dead:
		return
	_iframes = max(0.0, _iframes - delta)
	_dodge_cd = max(0.0, _dodge_cd - delta)
	_combo_timer = max(0.0, _combo_timer - delta)
	if _combo_timer == 0.0 and _attack_t <= 0.0:
		_combo_index = 0

	var input := Vector2.ZERO
	if not controls_locked:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, deg_to_rad(camera_yaw_deg))
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	var target_vel := Vector3.ZERO
	if _dodge_t > 0.0:
		_dodge_t -= delta
		target_vel = _dodge_dir * DODGE_SPEED
		velocity.x = target_vel.x
		velocity.z = target_vel.z
	elif _attack_t > 0.0:
		_attack_t -= delta
		# Small forward lunge at the start of each swing, then plant the feet.
		velocity.x = move_toward(velocity.x, 0.0, ACCEL * 1.5 * delta)
		velocity.z = move_toward(velocity.z, 0.0, ACCEL * 1.5 * delta)
	else:
		target_vel = move_dir * MOVE_SPEED
		velocity.x = move_toward(velocity.x, target_vel.x, ACCEL * delta)
		velocity.z = move_toward(velocity.z, target_vel.z, ACCEL * delta)
		if move_dir.length() > 0.1:
			_facing = move_dir.normalized()

	velocity += _knockback
	_knockback = _knockback.move_toward(Vector3.ZERO, 30.0 * delta)
	if not is_on_floor():
		velocity.y -= 25.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	# Safety net: never let the player fall out of the world.
	if global_position.y < -5.0:
		global_position = get_meta("spawn", Vector3(0, 2, 0))
		velocity = Vector3.ZERO

	if not controls_locked:
		if Input.is_action_just_pressed("attack"):
			_try_attack()
		if Input.is_action_just_pressed("dodge"):
			_try_dodge(move_dir)

	_animate(delta, Vector2(velocity.x, velocity.z).length())

func _try_attack() -> void:
	if _dodge_t > 0.0 or _attack_t > 0.1:
		return
	var step: Dictionary = COMBO[_combo_index]
	var aim := _auto_aim_target()
	if aim:
		var to := aim.global_position - global_position
		to.y = 0
		if to.length() > 0.01:
			_facing = to.normalized()
	_attack_t = step["duration"]
	_combo_timer = step["duration"] + COMBO_RESET
	velocity += _facing * step["lunge"]
	Sfx.play("res://assets/audio/sfx-attack.wav", 0.5)
	# Swing arc visual, oriented to the facing direction.
	var arc_root := Node3D.new()
	get_parent().add_child(arc_root)
	arc_root.global_position = global_position
	arc_root.look_at(global_position + _facing, Vector3.UP)
	Fx.slash_arc(arc_root, ATTACK_RANGE, ATTACK_ARC_DEG, Color(1, 1, 1, 0.75) if _combo_index < 2 else Color(1, 0.85, 0.4, 0.85))
	get_tree().create_timer(0.3).timeout.connect(arc_root.queue_free)

	var damage: int = step["damage"]
	var landed := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.has_method("take_hit") or not e.is_alive():
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0
		if to.length() > ATTACK_RANGE + e.get_radius():
			continue
		if to.length() > 0.3 and rad_to_deg(_facing.angle_to(to.normalized())) > ATTACK_ARC_DEG * 0.5:
			continue
		e.take_hit(damage, to.normalized() * (6.0 if _combo_index == 2 else 3.5))
		hit_enemy.emit(e, damage)
		add_focus(FOCUS_PER_HIT)
		landed = true
	if landed:
		TimeFx.hitstop(0.05 if _combo_index < 2 else 0.09)
	_combo_index = (_combo_index + 1) % COMBO.size()

func _auto_aim_target() -> Node3D:
	var best: Node3D = null
	var best_d := AUTO_AIM_RANGE
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var d := global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best

func _try_dodge(move_dir: Vector3) -> void:
	if _dodge_cd > 0.0 or _dodge_t > 0.0:
		return
	_dodge_dir = move_dir.normalized() if move_dir.length() > 0.1 else _facing
	_facing = _dodge_dir
	_dodge_t = DODGE_TIME
	_dodge_cd = DODGE_TIME + DODGE_COOLDOWN
	_iframes = max(_iframes, DODGE_TIME + 0.05)
	_attack_t = 0.0
	Fx.burst(get_parent(), global_position + Vector3(0, 0.2, 0), Color("c8c0a8"), 8, 2.0, -4.0)

func add_focus(amount: float) -> void:
	focus = clampf(focus + amount, 0.0, MAX_FOCUS)
	focus_changed.emit(focus, MAX_FOCUS)

func spend_focus(amount: float) -> bool:
	if focus < amount:
		return false
	focus -= amount
	focus_changed.emit(focus, MAX_FOCUS)
	return true

func is_invulnerable() -> bool:
	return _iframes > 0.0 or _dead

func take_damage(amount: int, from_dir: Vector3 = Vector3.ZERO) -> void:
	if is_invulnerable():
		return
	hp = max(0, hp - amount)
	_iframes = HURT_IFRAMES
	_knockback = from_dir.normalized() * 7.0
	_model.flash(Color(1, 0.2, 0.2, 0.6), 0.15)
	Sfx.play("res://assets/audio/sfx-hurt.wav")
	TimeFx.hitstop(0.08)
	health_changed.emit(hp, max_hp)
	if hp <= 0:
		_die()

func heal(amount: int) -> void:
	hp = min(max_hp, hp + amount)
	health_changed.emit(hp, max_hp)

func _die() -> void:
	_dead = true
	died.emit()
	var t := create_tween()
	t.tween_property(_model, "rotation_degrees:x", -90.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## A happy hop, used when a room is cleared.
func celebrate() -> void:
	controls_locked = true
	var t := create_tween()
	for i in 3:
		t.tween_property(_model, "position:y", 0.5, 0.15).set_ease(Tween.EASE_OUT)
		t.tween_property(_model, "position:y", 0.0, 0.15).set_ease(Tween.EASE_IN)

func get_facing() -> Vector3:
	return _facing

## Procedural limb animation: walk cycle, swing, dodge tuck, idle breathing.
func _animate(delta: float, speed: float) -> void:
	var target_yaw := atan2(_facing.x, _facing.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw, 1.0 - exp(-18.0 * delta))
	var p := _model.parts
	if _dodge_t > 0.0:
		var spin := 1.0 - _dodge_t / DODGE_TIME
		p["body"].rotation.x = spin * TAU
		p["body"].position.y = 0.45
		return
	p["body"].rotation.x = 0.0
	p["body"].position.y = 0.62
	_anim_t += delta * (2.0 + speed * 1.8)
	var walk := clampf(speed / MOVE_SPEED, 0.0, 1.0)
	var swing := sin(_anim_t) * 0.9 * walk
	p["leg_l"].rotation.x = swing
	p["leg_r"].rotation.x = -swing
	p["arm_l"].rotation.x = -swing * 0.8
	p["body"].position.y = 0.62 + abs(sin(_anim_t)) * 0.05 * walk + sin(_anim_t * 0.5) * 0.01
	if _attack_t > 0.0:
		var dur: float = COMBO[(_combo_index + COMBO.size() - 1) % COMBO.size()]["duration"]
		var k := 1.0 - _attack_t / dur
		var side := 1.0 if _combo_index % 2 == 1 else -1.0
		p["arm_r"].rotation.x = lerp(-2.2, -0.6, k)
		p["arm_r"].rotation.z = lerp(0.9 * side, -1.1 * side, k)
		p["body"].rotation.y = lerp(0.5 * side, -0.4 * side, k)
	else:
		p["arm_r"].rotation.x = lerp(p["arm_r"].rotation.x, swing * 0.8 - 0.3, 0.3)
		p["arm_r"].rotation.z = lerp(p["arm_r"].rotation.z, 0.0, 0.3)
		p["body"].rotation.y = lerp(p["body"].rotation.y, 0.0, 0.3)
	# Blink while invulnerable after a hit.
	_model.visible = _iframes <= 0.0 or _dodge_t > 0.0 or int(_iframes * 20.0) % 2 == 0
