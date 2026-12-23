class_name StoryManager
extends RefCounted

# Story Mode: 25 stages in 5 groups of 5. Each group locks to one operator
# (add/subtract/multiply/divide) except the final group, which mixes 2
# operators per stage. The 5th stage of every group is a boss fight.
# StorySettings dict: same shape as LevelManager's LevelSettings, plus
# is_boss, boss_hits_required, boss_kind, journey_group.

const GROUP_SIZE := 5
const GROUP_COUNT := 5
const TOTAL_STAGES := GROUP_SIZE * GROUP_COUNT

const GROUP_OPS := [
	["add"],
	["subtract"],
	["multiply"],
	["divide"],
]

const GROUP_NAMES := [
	"Path of Addition",
	"Path of Subtraction",
	"Path of Multiplication",
	"Path of Division",
	"Final Trials",
]

const BOSS_NAMES := [
	"Addition Warden",
	"Subtraction Warden",
	"Multiplication Warden",
	"Division Warden",
	"The Elemental Master",
]

# Filename-safe slugs, one per group/boss — used for per-group and per-boss
# music file lookups (e.g. bgm-story-group0.wav, bgm-boss-addition.wav).
const GROUP_SLUGS := [
	"addition",
	"subtraction",
	"multiplication",
	"division",
	"final",
]

const BOSS_BASE_HITS := 10
const BOSS_HITS_STEP := 5

const BASE_SCROLL_SPEED := 150

static func is_final_stage(stage: int) -> bool:
	return stage >= TOTAL_STAGES

## Deterministic 2-operator subset for the mixed final group, seeded by
## stage number so repeated calls (LevelIntro vs. Game) always agree.
static func _random_two_ops_for_stage(stage: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = stage
	var pool: Array = ["add", "subtract", "multiply", "divide"]
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, 2)

func get_settings(stage: int, mode: String = "novice") -> Dictionary:
	# Clamp past the end so an off-by-one caller can't index out of bounds —
	# a real "Story Complete" celebration lands in the boss-combat sub-phase.
	var clamped_stage: int = min(stage, TOTAL_STAGES)
	var idx := clamped_stage - 1
	var group_index := idx / GROUP_SIZE
	var stage_in_group := idx % GROUP_SIZE
	var is_boss := stage_in_group == GROUP_SIZE - 1
	var boss_index := group_index

	var ops: Array
	if group_index < GROUP_OPS.size():
		ops = GROUP_OPS[group_index].duplicate()
	else:
		ops = _random_two_ops_for_stage(clamped_stage)
	if is_boss and group_index == GROUP_COUNT - 1:
		ops = ["add", "subtract", "multiply", "divide"]

	var enemy_type: String = (
		LevelManager.CHAOS_ENEMY_POOL[group_index] if group_index < LevelManager.CHAOS_ENEMY_POOL.size()
		else "phoenix"
	)

	var boss_hits := BOSS_BASE_HITS + boss_index * BOSS_HITS_STEP
	var boss_kind: String = GROUP_SLUGS[boss_index] if boss_index < GROUP_SLUGS.size() else GROUP_SLUGS[-1]

	var settings := {
		"level": clamped_stage,
		"level_name": BOSS_NAMES[boss_index] if is_boss else "%s %d" % [GROUP_NAMES[group_index], stage_in_group + 1],
		"ops": ops,
		"scroll_speed": BASE_SCROLL_SPEED,
		"questions_to_pass": boss_hits if is_boss else Constants.QUESTIONS_PER_LEVEL_BASE,
		"enemy_type": enemy_type,
		"is_boss": is_boss,
		"boss_hits_required": boss_hits if is_boss else 0,
		"boss_kind": boss_kind,
		"journey_group": group_index,
	}

	# Same answer-band ramp Endless mode uses (see LevelManager), keyed off
	# the absolute stage number so both modes progress on the same curve.
	var bounds := LevelManager.derive_operand_bounds(LevelManager.get_answer_band(clamped_stage, mode))
	settings.merge(bounds)

	# Reuse the same mode multipliers Endless mode uses, for consistency.
	var speed_mult: float = LevelManager.MODE_SPEED_MULTIPLIER.get(mode, 1.0)
	var enemy_speed_mult: float = LevelManager.MODE_ENEMY_SPEED_MULTIPLIER.get(mode, 1.0)
	settings["scroll_speed"] = int(round(settings["scroll_speed"] * speed_mult))
	settings["enemy_speed"] = int(round(LevelManager.BASE_ENEMY_SPEED * enemy_speed_mult))

	return settings
