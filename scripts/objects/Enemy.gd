class_name Enemy
extends Area2D

signal selected(enemy: Enemy)
signal missed(enemy: Enemy)
signal attack_landed(enemy: Enemy)

const ANIM_FRAMES := {"fly": 8, "attack": 6, "death": 8, "hurt": 4}
const ANIM_FPS := {"fly": 10.0, "attack": 14.0, "death": 16.0, "hurt": 12.0}

var kind: String = "dragon"
var base_y: float = 0.0
var bob_duration_sec: float = 1.2
var report_missed: bool = false
var speed: float = 220.0

var value: int = 0
var enabled: bool = false

var is_attacking: bool = false

var _visual: AnimatedSprite2D
var _label: Label
var _move_tween: Tween
var _bob_tween: Tween
var _telegraph_tween: Tween
var _attack_tween: Tween
var _projectile: Sprite2D

func _ready() -> void:
	_visual = $AnimatedSprite2D
	_label = $Label
	z_index = 20
	modulate.a = 0.0
	input_event.connect(_on_input_event)

## Configures this enemy's kind/lane and builds its SpriteFrames.
## report_missed is true only for the topmost lane (see Game.gd) — matches
## createEnemies() in the original Enemy.ts, where only enemies[0] gets an
## onMissed callback; the other lanes recycle silently forever.
func setup(p_kind: String, p_base_y: float, p_bob_duration_ms: float, p_report_missed: bool, p_speed: float = 220.0) -> void:
	kind = p_kind
	base_y = p_base_y
	bob_duration_sec = p_bob_duration_ms / 1000.0
	report_missed = p_report_missed
	speed = p_speed

	var scale_factor := 1.8 if kind in ["dragon", "phoenix"] else 1.1
	_visual.scale = Vector2(scale_factor, scale_factor)

	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for suffix in ANIM_FRAMES.keys():
		SpriteSheetLoader.add_animation_from_sheet(
			frames, suffix, "res://assets/sprites/%s-%s.png" % [kind, suffix],
			ANIM_FRAMES[suffix], ANIM_FPS[suffix], suffix == "fly"
		)
	_visual.sprite_frames = frames
	_visual.play("fly")

func get_target_position() -> Vector2:
	return global_position

func show_value(value_in: int) -> void:
	value = value_in
	_label.text = str(value_in)
	_visual.modulate = Color(1, 1, 1)
	_visual.play("fly")

	var spawn_y := base_y + (randf() - 0.5) * 70.0
	var spawn_x := Constants.GAME_WIDTH + 60.0 + randf() * 500.0

	stop_movement()
	cancel_attack()
	enabled = true

	position = Vector2(spawn_x, spawn_y)
	modulate.a = 1.0
	scale = Vector2(1, 1)

	_start_move(spawn_x)

	_bob_tween = create_tween()
	_bob_tween.set_loops()
	_bob_tween.tween_property(self, "position:y", spawn_y + 20.0, bob_duration_sec) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bob_tween.tween_property(self, "position:y", spawn_y, bob_duration_sec) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func hide_enemy() -> void:
	enabled = false
	stop_movement()
	cancel_attack()
	var t := create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "scale", Vector2.ZERO, 0.2)
	t.tween_property(self, "modulate:a", 0.0, 0.2)

func enable_input() -> void:
	enabled = true
	input_pickable = true

func disable_input() -> void:
	enabled = false
	input_pickable = false

func freeze() -> void:
	stop_movement()
	cancel_attack()
	_visual.stop()

## Correct answer — the enemy is defeated: play its dissolve animation and fade out.
func flash_correct() -> void:
	enabled = false
	stop_movement()
	cancel_attack()
	_visual.play("death")
	var t := create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "scale", Vector2(1.3, 1.3), 0.5)
	t.tween_property(self, "modulate:a", 0.0, 0.5)

## Wrong answer — the picked enemy lunges at the ninja before fading out.
func shake_wrong() -> void:
	enabled = false
	stop_movement()
	_visual.modulate = Color(1.0, 0.133, 0.0)
	_visual.play("attack")
	var t := create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "scale", Vector2(1.6, 1.6), 0.43)
	t.tween_property(self, "modulate:a", 0.0, 0.43)

## Expert-mode enemy attack: telegraphs with a pulsing tint, then fires a
## projectile toward target_pos. Emits attack_landed if not cancelled first
## (cancel_attack() is called whenever this enemy is answered/hidden/reset).
func start_attack(telegraph_sec: float, travel_sec: float, target_pos: Vector2) -> void:
	if is_attacking:
		return
	is_attacking = true

	_telegraph_tween = create_tween()
	_telegraph_tween.set_loops()
	_telegraph_tween.tween_property(_visual, "modulate", Color(1.0, 0.35, 0.15), telegraph_sec * 0.25) \
		.set_trans(Tween.TRANS_SINE)
	_telegraph_tween.tween_property(_visual, "modulate", Color(1, 1, 1), telegraph_sec * 0.25) \
		.set_trans(Tween.TRANS_SINE)

	get_tree().create_timer(telegraph_sec).timeout.connect(
		_fire_projectile.bind(travel_sec, target_pos), CONNECT_ONE_SHOT
	)

func _fire_projectile(travel_sec: float, target_pos: Vector2) -> void:
	if not is_attacking:
		return
	if _telegraph_tween and _telegraph_tween.is_valid():
		_telegraph_tween.kill()
	_visual.modulate = Color(1, 1, 1)

	_projectile = Sprite2D.new()
	_projectile.z_index = 24
	_projectile.scale = Vector2(0.5, 0.5)
	_projectile.texture = SpriteSheetLoader.load_texture_or_placeholder(
		"res://assets/sprites/fx-fireball.png", Color(1.0, 0.3, 0.1)
	)
	_projectile.global_position = global_position
	get_parent().add_child(_projectile)

	_attack_tween = create_tween()
	_attack_tween.tween_property(_projectile, "global_position", target_pos, travel_sec) \
		.set_trans(Tween.TRANS_LINEAR)
	_attack_tween.finished.connect(_on_projectile_landed, CONNECT_ONE_SHOT)

func _on_projectile_landed() -> void:
	if _projectile:
		_projectile.queue_free()
		_projectile = null
	if is_attacking:
		is_attacking = false
		attack_landed.emit(self)

## Stops a pending/in-flight attack (telegraph or projectile) without it
## landing — called whenever this enemy is answered, hidden, or reset.
func cancel_attack() -> void:
	if not is_attacking:
		return
	is_attacking = false
	if _telegraph_tween and _telegraph_tween.is_valid():
		_telegraph_tween.kill()
	if _attack_tween and _attack_tween.is_valid():
		_attack_tween.kill()
	if _projectile:
		_projectile.queue_free()
		_projectile = null
	_visual.modulate = Color(1, 1, 1)

func stop_movement() -> void:
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	if _bob_tween and _bob_tween.is_valid():
		_bob_tween.kill()
	_move_tween = null
	_bob_tween = null

func _start_move(from_x: float) -> void:
	var duration := (from_x + 100.0) / speed
	_move_tween = create_tween()
	_move_tween.tween_property(self, "position:x", -100.0, duration).set_trans(Tween.TRANS_LINEAR)
	_move_tween.finished.connect(_on_move_finished, CONNECT_ONE_SHOT)

func _on_move_finished() -> void:
	if not enabled:
		return
	if report_missed:
		missed.emit(self)
	else:
		var next_x := Constants.GAME_WIDTH + 60.0 + randf() * 500.0
		position.x = next_x
		_start_move(next_x)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(self)
	elif event is InputEventScreenTouch and event.pressed:
		selected.emit(self)
