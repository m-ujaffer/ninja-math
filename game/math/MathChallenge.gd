class_name MathChallenge
extends CanvasLayer

## The heart of the game: casting a power opens this panel, time slows to a
## crawl, and the player picks the answer. Correct → the power fires
## (stronger if fast / on a streak). Wrong → the power fizzles and the
## correct tile is highlighted so every miss teaches. Never costs HP.

signal answered(correct: bool, elapsed_sec: float, problem: Dictionary)

const FEEDBACK_SEC := 0.75

var is_open := false
var _problem: Dictionary
var _opened_ms := 0
var _locked := false

var _dim: ColorRect
var _panel: PanelContainer
var _title: Label
var _equation: Label
var _tiles: HBoxContainer
var _hint: Label
var _buttons: Array[Button] = []

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0.03, 0.02, 0.08, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.box(Color(0.1, 0.08, 0.14, 0.94), UiStyle.GOLD, 6, 28))
	center.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	_panel.add_child(vb)
	_title = UiStyle.label("", 22, UiStyle.GOLD, 6)
	vb.add_child(_title)
	_equation = UiStyle.label("", 72, Color.WHITE, 12)
	vb.add_child(_equation)
	_tiles = HBoxContainer.new()
	_tiles.alignment = BoxContainer.ALIGNMENT_CENTER
	_tiles.add_theme_constant_override("separation", 20)
	vb.add_child(_tiles)
	_hint = UiStyle.label("", 14, Color(1, 1, 1, 0.7), 4)
	vb.add_child(_hint)
	visible = false

func open(problem: Dictionary, title: String, tint: Color) -> void:
	_problem = problem
	is_open = true
	_locked = false
	visible = true
	_title.text = title
	_title.add_theme_color_override("font_color", tint)
	_equation.text = problem["text"]
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	var choices: Array = problem["choices"]
	for i in choices.size():
		var b := Button.new()
		b.text = str(choices[i])
		b.custom_minimum_size = Vector2(150, 120)
		b.focus_mode = Control.FOCUS_NONE
		UiStyle.style_button(b, UiStyle.STONE_LIGHT, Color("1a1622"), 48)
		var key_hint := UiStyle.label(str(i + 1), 14, Color(1, 1, 1, 0.55), 4)
		key_hint.position = Vector2(8, 6)
		b.add_child(key_hint)
		b.pressed.connect(_choose.bind(i))
		_tiles.add_child(b)
		_buttons.append(b)
	_hint.text = "Tap the answer  -  or press 1-%d" % choices.size()
	_opened_ms = Time.get_ticks_msec()
	TimeFx.set_slowmo("math", TimeFx.MATH_SLOWMO)
	# Pop-in.
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.7, 0.7)
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _unhandled_input(event: InputEvent) -> void:
	if not is_open or _locked:
		return
	for i in _buttons.size():
		if event.is_action_pressed("answer_%d" % (i + 1)):
			get_viewport().set_input_as_handled()
			_choose(i)
			return

func _choose(index: int) -> void:
	if _locked:
		return
	_locked = true
	var elapsed := (Time.get_ticks_msec() - _opened_ms) / 1000.0
	var value: int = _problem["choices"][index]
	var correct: bool = value == _problem["answer"]
	var picked := _buttons[index]
	if correct:
		UiStyle.style_button(picked, UiStyle.GOOD, Color.WHITE, 48)
		_equation.text = _problem["text"].replace("?", str(_problem["answer"]))
		Sfx.play("res://assets/audio/sfx-correct.wav")
	else:
		UiStyle.style_button(picked, UiStyle.BAD, Color.WHITE, 48)
		# Show the right answer: every miss should teach.
		var right: int = _problem["choices"].find(_problem["answer"])
		if right >= 0:
			UiStyle.style_button(_buttons[right], UiStyle.GOOD.darkened(0.2), UiStyle.GOOD, 48)
		_equation.text = _problem["text"].replace("?", str(_problem["answer"]))
		Sfx.play("res://assets/audio/sfx-wrong.wav")
	for b in _buttons:
		b.disabled = true
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(picked, "scale", Vector2(1.12, 1.12), 0.08)
	t.tween_property(picked, "scale", Vector2.ONE, 0.08)
	get_tree().create_timer(FEEDBACK_SEC if correct else FEEDBACK_SEC * 1.8, true, false, true).timeout.connect(func():
		_close()
		answered.emit(correct, elapsed, _problem))

func _close() -> void:
	is_open = false
	visible = false
	TimeFx.clear_slowmo("math")
