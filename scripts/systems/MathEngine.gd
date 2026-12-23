class_name MathEngine
extends RefCounted

# Equation dict: {text: String, answer: int, choices: Array[int]}

## min_num/max_num bound add/subtract operands; mult_min_num/mult_max_num
## bound multiply/divide operands separately, since a flat operand range
## would blow multiply/divide answers up quadratically compared to add/
## subtract at the same bound (callers typically sqrt it down to match).
## The floors also keep questions from staying trivially easy once a level's
## ceiling has risen — not just the ceiling scaling up.
func generate(min_num: int, max_num: int, mult_min_num: int, mult_max_num: int, ops: Array) -> Dictionary:
	var op: String = ops[randi() % ops.size()]
	var a: int
	var b: int
	var answer: int
	var text: String
	var max_answer: int

	match op:
		"add":
			a = _rand(min_num, max_num)
			b = _rand(min_num, max_num)
			answer = a + b
			text = "%d + %d = ?" % [a, b]
			max_answer = max_num * 2
		"subtract":
			a = _rand(max(min_num + 1, 2), max_num)
			b = _rand(min_num, a)
			answer = a - b
			text = "%d - %d = ?" % [a, b]
			max_answer = max_num * 2
		"multiply":
			a = _rand(mult_min_num, mult_max_num)
			b = _rand(mult_min_num, mult_max_num)
			answer = a * b
			text = "%d × %d = ?" % [a, b]
			max_answer = mult_max_num * mult_max_num
		"divide":
			b = _rand(mult_min_num, mult_max_num)
			answer = _rand(mult_min_num, mult_max_num)
			a = answer * b
			text = "%d ÷ %d = ?" % [a, b]
			max_answer = mult_max_num * mult_max_num
		_:
			push_error("MathEngine: unknown operation '%s'" % op)
			return {}

	return {"text": text, "answer": answer, "choices": _build_choices(answer, max_answer)}

func _build_choices(correct: int, max_answer: int) -> Array:
	var chosen: Array = [correct]

	var candidates := [
		correct + 1, correct - 1,
		correct + 2, correct - 2,
		correct + 3, correct - 3,
	]
	candidates = candidates.filter(func(n): return n >= 0 and n != correct and n <= max_answer)

	for c in candidates:
		if chosen.size() >= 3:
			break
		if not chosen.has(c):
			chosen.append(c)

	while chosen.size() < 3:
		var r := _rand(0, max_answer)
		if not chosen.has(r):
			chosen.append(r)

	chosen.shuffle()
	return chosen

func _rand(min_val: int, max_val: int) -> int:
	return randi_range(min_val, max_val)
