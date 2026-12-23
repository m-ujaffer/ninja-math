class_name HeartPickup
extends Area2D

signal collected(pickup: HeartPickup)

var enabled: bool = true

@onready var _sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	z_index = 30
	_sprite.texture = load("res://assets/sprites/heart.png")
	input_event.connect(_on_input_event)

	modulate.a = 0.0
	var fade_in := create_tween()
	fade_in.tween_property(self, "modulate:a", 1.0, 0.3)

	var spawn_y := position.y
	var bob := create_tween()
	bob.set_loops()
	bob.tween_property(self, "position:y", spawn_y - 12.0, 0.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(self, "position:y", spawn_y, 0.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not enabled:
		return
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed):
		enabled = false
		input_pickable = false
		collected.emit(self)
		var t := create_tween()
		t.set_parallel(true)
		t.tween_property(self, "scale", Vector2(1.5, 1.5), 0.2)
		t.tween_property(self, "modulate:a", 0.0, 0.2)
		t.chain().tween_callback(queue_free)

## Called when the boss fight/wave ends so a lingering pickup doesn't persist.
func expire() -> void:
	if not enabled:
		return
	enabled = false
	input_pickable = false
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	t.tween_callback(queue_free)
