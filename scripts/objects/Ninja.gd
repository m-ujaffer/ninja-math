class_name Ninja
extends AnimatedSprite2D

const ANIM_SPECS := {
	"run":       {"frames": 8, "fps": 12.0, "loop": true},
	"attack":    {"frames": 8, "fps": 14.0, "loop": false},
	"hurt":      {"frames": 6, "fps": 10.0, "loop": false},
	"celebrate": {"frames": 8, "fps": 12.0, "loop": false},
	"idle":      {"frames": 6, "fps": 6.0,  "loop": true},
}

var _current_state := "run"
var _default_state := "run"

func _ready() -> void:
	position = Vector2(Constants.NINJA_X, Constants.GROUND_Y - 16)
	scale = Vector2(1.5, 1.5)
	z_index = 10

	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for state in ANIM_SPECS.keys():
		var spec: Dictionary = ANIM_SPECS[state]
		SpriteSheetLoader.add_animation_from_sheet(
			frames, state, "res://assets/sprites/ninja-%s.png" % state,
			spec["frames"], spec["fps"], spec["loop"]
		)
	sprite_frames = frames
	play("run")
	animation_finished.connect(_on_animation_finished)

func _on_animation_finished() -> void:
	# Loop animations (run/idle) re-fire this every cycle; only react when a
	# one-shot animation (attack/hurt/celebrate) has actually completed —
	# reverting to whichever state is the current default (run or idle).
	if animation != _default_state:
		_set_state(_default_state)

func _set_state(state: String) -> void:
	if _current_state == state:
		return
	_current_state = state
	play(state)

func attack() -> void:
	_set_state("attack")

func hurt() -> void:
	_set_state("hurt")

func celebrate() -> void:
	_set_state("celebrate")

## Stationary stance used during boss fights, when the parallax pauses.
func idle() -> void:
	_default_state = "idle"
	_set_state("idle")

## Resumes the normal running stance (e.g. after a boss fight ends).
func run() -> void:
	_default_state = "run"
	_set_state("run")
