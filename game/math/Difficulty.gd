class_name Difficulty
extends RefCounted

## Difficulty curve shared by Story missions and Chaos Dojo.
## Ported from the 2D game's LevelManager (tag v1-2d): the answer-band ramp
## and per-mode tables are unchanged so the learning curve stays familiar.
##
## Tier T's answer band is:
##   min = START[mode] + (T - 1) * STEP[mode]
##   max = min + WIDTH[mode]
## A "tier" is the absolute mission index (Story) or floor number (Chaos Dojo).

const MODES := ["beginner", "novice", "expert"]

const ANSWER_BAND_START := {"beginner": 0, "novice": 5, "expert": 10}
const ANSWER_BAND_WIDTH := {"beginner": 20, "novice": 30, "expert": 40}
const ANSWER_BAND_STEP := {"beginner": 10, "novice": 25, "expert": 40}

## Player max HP per mode (was MODE_STARTING_LIVES; HP is now hearts x 4).
const MODE_MAX_HEARTS := {"beginner": 6, "novice": 5, "expert": 4}

## Scales enemy move/attack speed. Beginner enemies are noticeably slower.
const MODE_ENEMY_SPEED := {"beginner": 0.6, "novice": 0.85, "expert": 1.0}

## Seconds the Math Challenge panel waits before it counts as "slow".
## Only affects the speed bonus — there is never a fail timer unless
## GameState.timer_enabled is on (expert opt-in).
const MODE_SPEED_BONUS_WINDOW := {"beginner": 6.0, "novice": 4.0, "expert": 2.5}

## Answer tiles shown in the Math Challenge panel.
const MODE_CHOICE_COUNT := {"beginner": 3, "novice": 3, "expert": 4}

## Which problem formats a mode may use (see MathEngine.FORMAT_*).
const MODE_FORMATS := {
	"beginner": ["standard"],
	"novice": ["standard", "standard", "missing_operand"],
	"expert": ["standard", "missing_operand", "missing_operand"],
}

static func _mode(mode: String) -> String:
	return mode if mode in MODES else "novice"

static func get_answer_band(tier: int, mode: String) -> Vector2i:
	var m := _mode(mode)
	var band_min: int = ANSWER_BAND_START[m] + (max(tier, 1) - 1) * ANSWER_BAND_STEP[m]
	return Vector2i(band_min, band_min + ANSWER_BAND_WIDTH[m])

## Turns an answer band into operand bounds. Multiply/divide operands are
## sqrt'd so their answers land in the same band as add/subtract.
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

## Everything MathEngine.generate() needs for one tier + mode + operator set.
static func get_problem_settings(tier: int, mode: String, ops: Array) -> Dictionary:
	var m := _mode(mode)
	var settings := derive_operand_bounds(get_answer_band(tier, m))
	settings["ops"] = ops.duplicate()
	settings["formats"] = MODE_FORMATS[m].duplicate()
	settings["choice_count"] = MODE_CHOICE_COUNT[m]
	return settings

static func get_max_hearts(mode: String) -> int:
	return MODE_MAX_HEARTS[_mode(mode)]

static func get_enemy_speed_mult(mode: String) -> float:
	return MODE_ENEMY_SPEED[_mode(mode)]

static func get_speed_bonus_window(mode: String) -> float:
	return MODE_SPEED_BONUS_WINDOW[_mode(mode)]
