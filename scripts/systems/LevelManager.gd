class_name LevelManager
extends RefCounted

# enemy_type: "karasu" | "tengu" | "dragon" | "phoenix" | "mix"
# LevelSettings dict: {level, level_name, ops, min_num, max_num, mult_min_num, mult_max_num, scroll_speed, questions_to_pass, enemy_type}

const CHAOS_ENEMY_POOL := ["karasu", "tengu", "dragon", "phoenix"]

const LEVELS := [
	{"level_name": "Rookie Dojo",       "ops": ["add"],                                       "scroll_speed": 120, "questions_to_pass": Constants.QUESTIONS_PER_LEVEL_BASE,     "enemy_type": "karasu"},
	{"level_name": "Shadow Strike",     "ops": ["add", "subtract"],                            "scroll_speed": 160, "questions_to_pass": Constants.QUESTIONS_PER_LEVEL_BASE,     "enemy_type": "tengu"},
	{"level_name": "Dragon Apprentice", "ops": ["add", "subtract", "multiply"],                "scroll_speed": 200, "questions_to_pass": Constants.QUESTIONS_PER_LEVEL_BASE + 2, "enemy_type": "dragon"},
	{"level_name": "Four Elements",     "ops": ["add", "subtract", "multiply", "divide"],      "scroll_speed": 220, "questions_to_pass": Constants.QUESTIONS_PER_LEVEL_BASE + 2, "enemy_type": "phoenix"},
]

# Per-difficulty progression of the target *answer* range across Endless mode
# levels — tune the ramp-up here. Level L's answer band is:
#   min = START[mode] + (L - 1) * STEP[mode]
#   max = min + WIDTH[mode]
# e.g. expert:   L1 -> (10, 50), L2 -> (50, 90), L3 -> (90, 130) ... (steep,
#                contiguous bands: each level is strictly harder than the last)
#      beginner: L1 -> (0, 20), L2 -> (10, 30), L3 -> (20, 40) ... (gentler,
#                overlapping bands so the difficulty climbs gradually)
# get_answer_band() exposes this as (answer_min, answer_max); get_settings()
# derives per-operator operand bounds from it (e.g. sqrt'd for
# multiply/divide, since a flat operand range would blow their answers up
# quadratically compared to add/subtract).
const ANSWER_BAND_START := {"beginner": 0,  "novice": 5,  "expert": 10}
const ANSWER_BAND_WIDTH := {"beginner": 20, "novice": 30, "expert": 40}
const ANSWER_BAND_STEP := {"beginner": 10,  "novice": 25, "expert": 40}

const CHAOS_SCROLL_START := 230
const CHAOS_SCROLL_STEP := 10
const CHAOS_SCROLL_CAP := 300
const CHAOS_QUESTIONS := Constants.QUESTIONS_PER_LEVEL_BASE + 4

# Base enemy horizontal flight speed (px/sec) at 1.0x mode multiplier —
# matches the effective speed of the old hardcoded 7-second traversal formula.
const BASE_ENEMY_SPEED := 220.0

# Game modes: "beginner" (ages 5-8), "novice" (ages 8-10, standard), "expert" (ages 8-12)
const MODE_STARTING_LIVES := {
	"beginner": 5,
	"novice": 4,
	"expert": 4,
}
const MODE_SPEED_MULTIPLIER := {
	"beginner": 0.4,
	"novice": 1.0,
	"expert": 1.1,
}
# Separate from MODE_SPEED_MULTIPLIER (which also drives background scroll)
# so enemy pacing can be tuned independently of the background.
const MODE_ENEMY_SPEED_MULTIPLIER := {
	"beginner": 0.25,
	"novice": 0.75,
	"expert": 1.1,
}

static func get_max_lives(mode: String) -> int:
	return MODE_STARTING_LIVES.get(mode, Constants.LIVES_MAX)

## Returns the target (answer_min, answer_max) range for this level, derived
## from the mode's answer-band config above. This describes the *equation's
## result*, not operand bounds — get_settings() below turns it into separate
## add/subtract vs. multiply/divide operand bounds (sqrt'd for the latter,
## since a flat operand range would blow those answers up quadratically).
static func get_answer_band(level: int, mode: String) -> Vector2i:
	var start: int = ANSWER_BAND_START.get(mode, ANSWER_BAND_START["novice"])
	var width: int = ANSWER_BAND_WIDTH.get(mode, ANSWER_BAND_WIDTH["novice"])
	var step: int = ANSWER_BAND_STEP.get(mode, ANSWER_BAND_STEP["novice"])
	var band_min := start + (level - 1) * step
	return Vector2i(band_min, band_min + width)

## Turns an answer band into the four operand-bound fields MathEngine.generate
## expects. Shared by Endless (get_settings below) and Story Mode
## (StoryManager.get_settings) so both progress on the same curve.
static func derive_operand_bounds(band: Vector2i) -> Dictionary:
	var min_num: int = max(1, int(band.x / 2.0))
	var max_num: int = max(min_num + 1, int(band.y / 2.0))
	var mult_min_num: int = max(1, int(sqrt(band.x)))
	var mult_max_num: int = max(mult_min_num + 1, int(sqrt(band.y)))
	return {
		"min_num": min_num,
		"max_num": max_num,
		"mult_min_num": mult_min_num,
		"mult_max_num": mult_max_num,
	}

## Deterministic per-level random subset of operators (2-4 of the 4 basics),
## seeded by level number so repeated calls for the same level (LevelIntro vs.
## Game) always agree without needing to persist anything extra.
static func _random_ops_for_level(level: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = level
	var pool: Array = ["add", "subtract", "multiply", "divide"]
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var count := rng.randi_range(2, 4)
	return pool.slice(0, count)

func get_settings(level: int, mode: String = "novice") -> Dictionary:
	var settings: Dictionary
	var idx := level - 1
	if idx < LEVELS.size():
		settings = LEVELS[idx].duplicate()
		settings["level"] = level
	else:
		var chaos_index := idx - LEVELS.size()
		settings = {
			"level": level,
			"level_name": "Chaos Dojo",
			"ops": _random_ops_for_level(level),
			"scroll_speed": min(CHAOS_SCROLL_CAP, CHAOS_SCROLL_START + chaos_index * CHAOS_SCROLL_STEP),
			"questions_to_pass": CHAOS_QUESTIONS,
			"enemy_type": "mix",
		}

	# Beginner mode: cap equation complexity to add/subtract only through level 4
	# (the fixed intro stages), regardless of a stage's normal operator set.
	# Only the operator pool changes here — max_num/scroll_speed/lives are untouched.
	if mode == "beginner" and level < 5:
		var ops: Array = settings["ops"]
		settings["ops"] = ops.filter(func(op): return op == "add" or op == "subtract")

	var bounds := derive_operand_bounds(get_answer_band(level, mode))
	settings.merge(bounds)

	var speed_mult: float = MODE_SPEED_MULTIPLIER.get(mode, 1.0)
	settings["scroll_speed"] = int(round(settings["scroll_speed"] * speed_mult))
	# Enemy horizontal flight speed (px/sec) — previously a hardcoded constant in
	# Enemy.gd, unaffected by level/mode. Now driven by its own mode multiplier,
	# independent of scroll_speed's multiplier.
	var enemy_speed_mult: float = MODE_ENEMY_SPEED_MULTIPLIER.get(mode, 1.0)
	settings["enemy_speed"] = int(round(BASE_ENEMY_SPEED * enemy_speed_mult))
	return settings
