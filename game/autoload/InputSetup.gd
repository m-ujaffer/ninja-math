extends Node

## Registers the game's input actions in code, so project.godot stays
## readable and bindings live in one reviewable place. Touch controls
## (game/ui/TouchControls) drive these same actions via Input.action_press().

const KEYS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"dodge": [KEY_SPACE],
	"interact": [KEY_E],
	"power_1": [KEY_Q],
	"power_2": [KEY_R],
	"power_3": [KEY_F],
	"power_4": [KEY_C],
	"answer_1": [KEY_1, KEY_KP_1],
	"answer_2": [KEY_2, KEY_KP_2],
	"answer_3": [KEY_3, KEY_KP_3],
	"answer_4": [KEY_4, KEY_KP_4],
	"pause": [KEY_ESCAPE, KEY_P],
}

const MOUSE := {
	"attack": [MOUSE_BUTTON_LEFT],
	"dodge": [MOUSE_BUTTON_RIGHT],
}

const PAD_BUTTONS := {
	"attack": [JOY_BUTTON_X],
	"dodge": [JOY_BUTTON_B],
	"interact": [JOY_BUTTON_A],
	"power_1": [JOY_BUTTON_LEFT_SHOULDER],
	"power_2": [JOY_BUTTON_RIGHT_SHOULDER],
	"power_3": [JOY_BUTTON_Y],
	"pause": [JOY_BUTTON_START],
	"answer_1": [JOY_BUTTON_DPAD_LEFT],
	"answer_2": [JOY_BUTTON_DPAD_UP],
	"answer_3": [JOY_BUTTON_DPAD_RIGHT],
	"answer_4": [JOY_BUTTON_DPAD_DOWN],
}

const PAD_AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	"move_down": [JOY_AXIS_LEFT_Y, 1.0],
}

func _enter_tree() -> void:
	var actions := {}
	for dict in [KEYS, MOUSE, PAD_BUTTONS, PAD_AXES]:
		for a in dict:
			actions[a] = true
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
	for action in KEYS:
		for k in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
	for action in MOUSE:
		for b in MOUSE[action]:
			var e := InputEventMouseButton.new()
			e.button_index = b
			InputMap.action_add_event(action, e)
	for action in PAD_BUTTONS:
		for b in PAD_BUTTONS[action]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			InputMap.action_add_event(action, e)
	for action in PAD_AXES:
		var e := InputEventJoypadMotion.new()
		e.axis = PAD_AXES[action][0]
		e.axis_value = PAD_AXES[action][1]
		InputMap.action_add_event(action, e)
