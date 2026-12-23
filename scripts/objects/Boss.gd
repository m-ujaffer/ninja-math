class_name Boss
extends Node2D

# Uses the dedicated boss-{kind}-{suffix}.png sprite sheets, one set per
# story-mode operator group plus "final" (see StoryManager.GROUP_SLUGS) —
# same frame/fps conventions as Enemy.ANIM_FRAMES.
const SCALE_FACTOR := 3.2

var kind: String = "addition"
var hits_required: int = 10
var hits_taken: int = 0

@onready var _visual: AnimatedSprite2D = $AnimatedSprite2D

func setup(p_kind: String, p_hits_required: int) -> void:
	kind = p_kind
	hits_required = p_hits_required
	hits_taken = 0

	_visual.scale = Vector2(SCALE_FACTOR, SCALE_FACTOR)

	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for suffix in Enemy.ANIM_FRAMES.keys():
		SpriteSheetLoader.add_animation_from_sheet(
			frames, suffix, "res://assets/sprites/boss-%s-%s.png" % [kind, suffix],
			Enemy.ANIM_FRAMES[suffix], Enemy.ANIM_FPS[suffix], suffix == "fly"
		)
	_visual.sprite_frames = frames
	_visual.play("fly")

## Registers a correct hit against the boss. Returns true if this defeats it
## (caller is responsible for the death-animation timing/what happens next).
func register_hit() -> bool:
	hits_taken += 1
	if hits_taken >= hits_required:
		_visual.play("death")
		return true
	_visual.play("hurt")
	_visual.animation_finished.connect(func():
		if _visual.animation == "hurt":
			_visual.play("fly")
	, CONNECT_ONE_SHOT)
	return false

## Cosmetic flourish played each time the boss throws a new wave.
func play_attack_flourish() -> void:
	_visual.play("attack")
	_visual.animation_finished.connect(func():
		if _visual.animation == "attack":
			_visual.play("fly")
	, CONNECT_ONE_SHOT)
