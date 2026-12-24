class_name MasteryTracker
extends RefCounted

## Per-fact learning record with Leitner-box spaced repetition.
##
## Every answered problem is recorded against its fact_key (MathEngine).
## Correct answers move the fact up a box; a wrong answer drops it to box 0.
## Facts in low boxes are "weak" and MathEngine re-asks them more often.
## Also powers the parent/teacher Progress screen (accuracy per operator).

const MAX_BOX := 4
## Facts at or below this box are offered for review.
const WEAK_BOX := 1
## Cap stored facts so the save file can't grow without bound.
const MAX_FACTS := 2000

## fact_key -> {"seen": int, "correct": int, "box": int, "last": int (unix sec)}
var facts: Dictionary = {}

func record(fact_key: String, was_correct: bool, now: int = -1) -> void:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var f: Dictionary = facts.get(fact_key, {"seen": 0, "correct": 0, "box": 0, "last": 0})
	f["seen"] += 1
	f["last"] = now
	if was_correct:
		f["correct"] += 1
		f["box"] = min(f["box"] + 1, MAX_BOX)
	else:
		f["box"] = 0
	facts[fact_key] = f
	if facts.size() > MAX_FACTS:
		_evict_oldest()

## Weak facts for op whose operands fit the current difficulty bounds, so a
## review never jumps far above (or below) the player's current tier.
func weak_facts(op: String, bounds: Dictionary) -> Array:
	var out: Array = []
	for key in facts:
		var f: Dictionary = facts[key]
		if f["box"] > WEAK_BOX:
			continue
		var p := MathEngine.parse_fact_key(key)
		if p.is_empty() or p["op"] != op:
			continue
		if _fits(p, bounds):
			out.append(key)
	return out

func _fits(p: Dictionary, s: Dictionary) -> bool:
	var a: int = p["a"]
	var b: int = p["b"]
	match p["op"]:
		"add":
			return max(a, b) <= s.get("max_num", 10)
		"subtract":
			return a <= s.get("max_num", 10)
		"multiply":
			return max(a, b) <= s.get("mult_max_num", 10)
		"divide":
			return b <= s.get("mult_max_num", 10) and (b != 0 and a / b <= s.get("mult_max_num", 10))
	return false

## {op: {"seen": int, "correct": int, "accuracy": float, "mastered": int}}
func summary() -> Dictionary:
	var out := {}
	for op in MathEngine.OP_SYMBOLS.keys():
		out[op] = {"seen": 0, "correct": 0, "accuracy": 0.0, "mastered": 0}
	for key in facts:
		var p := MathEngine.parse_fact_key(key)
		if p.is_empty() or not out.has(p["op"]):
			continue
		var f: Dictionary = facts[key]
		var row: Dictionary = out[p["op"]]
		row["seen"] += f["seen"]
		row["correct"] += f["correct"]
		if f["box"] >= MAX_BOX:
			row["mastered"] += 1
	for op in out:
		var row: Dictionary = out[op]
		row["accuracy"] = float(row["correct"]) / row["seen"] if row["seen"] > 0 else 0.0
	return out

func _evict_oldest() -> void:
	var oldest_key := ""
	var oldest := 1 << 62
	for key in facts:
		if facts[key]["last"] < oldest:
			oldest = facts[key]["last"]
			oldest_key = key
	facts.erase(oldest_key)

func to_dict() -> Dictionary:
	return facts.duplicate(true)

func from_dict(data: Dictionary) -> void:
	facts = {}
	for key in data:
		var f = data[key]
		if f is Dictionary:
			# JSON numbers load as float; normalise back to int.
			facts[key] = {
				"seen": int(f.get("seen", 0)),
				"correct": int(f.get("correct", 0)),
				"box": clampi(int(f.get("box", 0)), 0, MAX_BOX),
				"last": int(f.get("last", 0)),
			}
