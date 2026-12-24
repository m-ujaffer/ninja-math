class_name TouchControls
extends CanvasLayer

## On-screen controls for tablets: a floating joystick on the left half and
## attack / dodge buttons on the right. They press the same InputMap actions
## the keyboard does, so gameplay code never knows the difference.
## The power button lives in the HUD (it's big and always visible).

const STICK_RADIUS := 90.0

var _stick_index := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _buttons := {}   # action -> {"pos": Vector2, "r": float, "label": String, "index": int}
var _canvas: Control

func _ready() -> void:
	layer = 6
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)
	visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var s := get_viewport().get_visible_rect().size
	_buttons = {
		"attack": {"pos": Vector2(s.x - 140, s.y - 170), "r": 72.0, "label": "ATK", "index": -1},
		"dodge": {"pos": Vector2(s.x - 290, s.y - 110), "r": 52.0, "label": "ROLL", "index": -1},
	}
	_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for action in _buttons:
				var b: Dictionary = _buttons[action]
				if event.position.distance_to(b["pos"]) < b["r"] * 1.2:
					b["index"] = event.index
					Input.action_press(action)
					_canvas.queue_redraw()
					return
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.45 and _stick_index == -1:
				_stick_index = event.index
				_stick_origin = event.position
				_stick_pos = event.position
				_canvas.queue_redraw()
		else:
			for action in _buttons:
				if _buttons[action]["index"] == event.index:
					_buttons[action]["index"] = -1
					Input.action_release(action)
			if event.index == _stick_index:
				_stick_index = -1
				for a in ["move_left", "move_right", "move_up", "move_down"]:
					Input.action_release(a)
			_canvas.queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_index:
		_stick_pos = event.position
		var v := (_stick_pos - _stick_origin).limit_length(STICK_RADIUS) / STICK_RADIUS
		_set_axis("move_left", "move_right", v.x)
		_set_axis("move_up", "move_down", v.y)
		_canvas.queue_redraw()

func _set_axis(neg: String, pos: String, v: float) -> void:
	if v < -0.15:
		Input.action_press(neg, -v)
		Input.action_release(pos)
	elif v > 0.15:
		Input.action_press(pos, v)
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos)

func _draw_controls() -> void:
	if _stick_index != -1:
		_canvas.draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.12))
		var knob := _stick_origin + (_stick_pos - _stick_origin).limit_length(STICK_RADIUS)
		_canvas.draw_circle(knob, 38, Color(1, 1, 1, 0.35))
	var font := ThemeDB.fallback_font
	for action in _buttons:
		var b: Dictionary = _buttons[action]
		var pressed: bool = b["index"] != -1
		_canvas.draw_circle(b["pos"], b["r"], Color(0, 0, 0, 0.45) if not pressed else Color(1, 0.8, 0.3, 0.5))
		_canvas.draw_arc(b["pos"], b["r"], 0, TAU, 32, Color(1, 1, 1, 0.6), 4)
		_canvas.draw_string(font, b["pos"] + Vector2(-b["r"], 8), b["label"], HORIZONTAL_ALIGNMENT_CENTER, b["r"] * 2, 18)
