class_name BossProjectile
extends Area2D

signal selected(projectile: BossProjectile)
signal reached_target(projectile: BossProjectile)

var value: int = 0
var enabled: bool = false
var report_missed: bool = false

@onready var _visual: Sprite2D = $Sprite2D
@onready var _label: Label = $Label

var _move_tween: Tween

func _ready() -> void:
	z_index = 24
	input_event.connect(_on_input_event)

## Spawns at from_pos and slowly tweens to to_pos over distance/speed seconds.
## report_missed mirrors Enemy's lane-0 pattern — only one projectile per wave
## reports reaching the target, so a 3-wide miss doesn't triple-penalize.
func setup(value_in: int, from_pos: Vector2, to_pos: Vector2, speed: float, p_report_missed: bool) -> void:
	value = value_in
	report_missed = p_report_missed
	_label.text = str(value_in)
	_visual.texture = SpriteSheetLoader.load_texture_or_placeholder(
		"res://assets/sprites/fx-fireball.png", Color(1.0, 0.3, 0.1)
	)
	_visual.scale = Vector2(0.7, 0.7)
	global_position = from_pos
	modulate = Color(1, 1, 1)
	scale = Vector2(1, 1)
	enabled = true
	input_pickable = true

	var duration := from_pos.distance_to(to_pos) / speed
	_move_tween = create_tween()
	_move_tween.tween_property(self, "global_position", to_pos, duration).set_trans(Tween.TRANS_LINEAR)
	_move_tween.finished.connect(_on_move_finished, CONNECT_ONE_SHOT)

func freeze() -> void:
	enabled = false
	input_pickable = false
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()

## Correct answer — brief flourish then remove.
func flash_correct() -> void:
	freeze()
	var t := create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "scale", Vector2(1.4, 1.4), 0.35)
	t.tween_property(self, "modulate:a", 0.0, 0.35)
	t.chain().tween_callback(queue_free)

## Wrong answer — flash red then remove.
func shake_wrong() -> void:
	freeze()
	_visual.modulate = Color(1.0, 0.133, 0.0)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, "scale", Vector2(1.5, 1.5), 0.3)
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(queue_free)

## Wave resolved by a sibling projectile — just fade out quietly.
func fade_out() -> void:
	freeze()
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.2)
	t.tween_callback(queue_free)

func _on_move_finished() -> void:
	if not enabled:
		return
	if report_missed:
		reached_target.emit(self)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(self)
	elif event is InputEventScreenTouch and event.pressed:
		selected.emit(self)
