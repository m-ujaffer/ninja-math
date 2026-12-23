class_name EquationDisplay
extends Node2D

var _box: Sprite2D
var _label: Label

func _ready() -> void:
	position = Vector2(Constants.GAME_WIDTH / 2.0, 60)
	z_index = 20
	modulate.a = 0.0

	_box = $Box
	_box.texture = load("res://assets/sprites/equation-box.png")
	_box.scale = Vector2(0.55, 0.55)

	_label = $Label

func show_equation(text: String) -> void:
	_label.text = text
	var t := create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "modulate:a", 1.0, 0.25)
	t.tween_property(self, "position:y", 70.0, 0.25)

func hide_equation(on_complete: Callable = Callable()) -> void:
	var t := create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(self, "modulate:a", 0.0, 0.2)
	t.tween_property(self, "position:y", 50.0, 0.2)
	if on_complete.is_valid():
		t.chain().tween_callback(on_complete)

func set_tint(color: Color) -> void:
	_box.modulate = color

func clear_tint() -> void:
	_box.modulate = Color(1, 1, 1)

func reset() -> void:
	modulate.a = 0.0
	position.y = 60.0
	clear_tint()
