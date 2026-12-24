class_name MathEngine
extends RefCounted

## Generates arithmetic problems for the Math Challenge panel, number-shield
## enemies, locks and chests. Ported from the 2D game's MathEngine (tag v1-2d)
## and extended with:
##   - a "missing operand" format (7 + ? = 12)
##   - operator-aware distractors (common mistakes, not just ±1..3)
##   - an optional Mastery bias that re-asks facts the player has missed
##
## Problem dict:
##   text: String       what to display, e.g. "7 + ? = 12"
##   answer: int        correct value
##   choices: Array     answer tiles (shuffled, includes answer, all >= 0, unique)
##   op: String         "add" | "subtract" | "multiply" | "divide"
##   a, b: int          the two operands of the underlying fact a <op> b
##   result: int        a <op> b
##   format: String     FORMAT_STANDARD | FORMAT_MISSING_OPERAND
##   fact_key: String   canonical key for Mastery tracking, e.g. "multiply:3:7"

const FORMAT_STANDARD := "standard"
const FORMAT_MISSING_OPERAND := "missing_operand"

const OP_SYMBOLS := {"add": "+", "subtract": "-", "multiply": "×", "divide": "÷"}

## Chance a problem is drawn from the player's weak facts, when Mastery is given.
const REVIEW_CHANCE := 0.35

var rng := RandomNumberGenerator.new()

func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()

## settings: output of Difficulty.get_problem_settings().
## mastery: optional object with weak_facts(op: String, bounds: Dictionary) -> Array[String].
func generate(settings: Dictionary, mastery: Object = null) -> Dictionary:
	var ops: Array = settings.get("ops", ["add"])
	if ops.is_empty():
		push_error("MathEngine: empty ops")
		return {}
	var op: String = ops[rng.randi_range(0, ops.size() - 1)]

	var fact := {}
	if mastery != null and mastery.has_method("weak_facts") and rng.randf() < REVIEW_CHANCE:
		var weak: Array = mastery.weak_facts(op, settings)
		if not weak.is_empty():
			fact = parse_fact_key(weak[rng.randi_range(0, weak.size() - 1)])
	if fact.is_empty():
		fact = _random_fact(op, settings)
	if fact.is_empty():
		return {}

	var formats: Array = settings.get("formats", [FORMAT_STANDARD])
	var format: String = formats[rng.randi_range(0, formats.size() - 1)]
	return build_problem(fact["op"], fact["a"], fact["b"], format, settings.get("choice_count", 3))

## Builds a problem for a known fact. Public so puzzles can ask for a specific
## target, e.g. a number-shield of 12 builds "7 + ? = 12".
func build_problem(op: String, a: int, b: int, format: String = FORMAT_STANDARD, choice_count: int = 3) -> Dictionary:
	var result := apply_op(op, a, b)
	var sym: String = OP_SYMBOLS[op]
	var text: String
	var answer: int
	if format == FORMAT_MISSING_OPERAND:
		# Hide the right operand: "a + ? = result". Always a whole number
		# because the fact itself was generated whole.
		text = "%d %s ? = %d" % [a, sym, result]
		answer = b
	else:
		text = "%d %s %d = ?" % [a, sym, b]
		answer = result
	return {
		"text": text,
		"answer": answer,
		"choices": build_choices(op, a, b, answer, choice_count),
		"op": op,
		"a": a,
		"b": b,
		"result": result,
		"format": format,
		"fact_key": fact_key(op, a, b),
	}

## Builds a problem whose result equals target, for number-shields and locks.
## Falls back to addition if the operator can't reach target with the bounds.
func build_problem_for_target(op: String, target: int, format: String = FORMAT_MISSING_OPERAND, choice_count: int = 3) -> Dictionary:
	target = max(target, 0)
	match op:
		"add":
			var a := rng.randi_range(0, target)
			return build_problem("add", a, target - a, format, choice_count)
		"subtract":
			var b := rng.randi_range(0, max(target, 5))
			return build_problem("subtract", target + b, b, format, choice_count)
		"multiply":
			var divisors: Array = []
			for d in range(2, int(sqrt(target)) + 1):
				if target % d == 0:
					divisors.append(d)
			if target >= 2 and not divisors.is_empty():
				var d: int = divisors[rng.randi_range(0, divisors.size() - 1)]
				if rng.randf() < 0.5:
					return build_problem("multiply", d, target / d, format, choice_count)
				return build_problem("multiply", target / d, d, format, choice_count)
		"divide":
			if target >= 1:
				var b := rng.randi_range(2, 9)
				return build_problem("divide", target * b, b, format, choice_count)
	var a2 := rng.randi_range(0, target)
	return build_problem("add", a2, target - a2, format, choice_count)

func _random_fact(op: String, s: Dictionary) -> Dictionary:
	var min_num: int = s.get("min_num", 1)
	var max_num: int = s.get("max_num", 10)
	var mult_min: int = s.get("mult_min_num", 1)
	var mult_max: int = s.get("mult_max_num", 10)
	var a: int
	var b: int
	match op:
		"add":
			a = rng.randi_range(min_num, max_num)
			b = rng.randi_range(min_num, max_num)
		"subtract":
			a = rng.randi_range(max(min_num + 1, 2), max(max_num, 2))
			b = rng.randi_range(min(min_num, a), a)
		"multiply":
			a = rng.randi_range(mult_min, mult_max)
			b = rng.randi_range(mult_min, mult_max)
		"divide":
			# Generate as multiplication so the quotient is always whole.
			b = rng.randi_range(max(mult_min, 1), max(mult_max, 1))
			var quotient := rng.randi_range(mult_min, mult_max)
			a = quotient * b
		_:
			push_error("MathEngine: unknown operation '%s'" % op)
			return {}
	return {"op": op, "a": a, "b": b}

func build_choices(op: String, a: int, b: int, answer: int, count: int) -> Array:
	count = max(count, 2)
	var chosen: Array = [answer]
	var candidates: Array = []
	# Operator-specific "classic mistakes" first, so wrong tiles teach something.
	match op:
		"add":
			candidates += [answer + 10, answer - 10, abs(a - b)]
		"subtract":
			candidates += [a + b, answer + 10, answer - 10]
		"multiply":
			candidates += [a + b, answer + a, answer - a, answer + b, answer - b]
		"divide":
			candidates += [a - b, answer * 2, b]
	candidates.shuffle()
	candidates = [answer + 1, answer - 1] + candidates + [answer + 2, answer - 2, answer + 3, answer - 3]
	for c in candidates:
		if chosen.size() >= count:
			break
		if c >= 0 and not chosen.has(c):
			chosen.append(c)
	var spread: int = max(10, answer)
	while chosen.size() < count:
		var r := rng.randi_range(0, answer + spread)
		if not chosen.has(r):
			chosen.append(r)
	_shuffle(chosen)
	return chosen

func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

static func apply_op(op: String, a: int, b: int) -> int:
	match op:
		"add": return a + b
		"subtract": return a - b
		"multiply": return a * b
		"divide": return a / b if b != 0 else 0
	return 0

## Commutative facts share a key (3×7 == 7×3) so mastery isn't split.
static func fact_key(op: String, a: int, b: int) -> String:
	if op == "add" or op == "multiply":
		return "%s:%d:%d" % [op, min(a, b), max(a, b)]
	return "%s:%d:%d" % [op, a, b]

static func parse_fact_key(key: String) -> Dictionary:
	var parts := key.split(":")
	if parts.size() != 3:
		return {}
	return {"op": parts[0], "a": int(parts[1]), "b": int(parts[2])}
