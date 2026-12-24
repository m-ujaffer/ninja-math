extends GutTest

const OPS := ["add", "subtract", "multiply", "divide"]

func _settings(tier: int, mode: String, ops: Array) -> Dictionary:
	return Difficulty.get_problem_settings(tier, mode, ops)

func test_answers_are_correct_and_choices_valid() -> void:
	var engine := MathEngine.new(1234)
	for mode in Difficulty.MODES:
		for tier in range(1, 21):
			for op in OPS:
				var s := _settings(tier, mode, [op])
				for i in 20:
					var p := engine.generate(s)
					assert_false(p.is_empty(), "problem generated")
					assert_eq(MathEngine.apply_op(p["op"], p["a"], p["b"]), p["result"], "result matches operands")
					var expected: int = p["b"] if p["format"] == MathEngine.FORMAT_MISSING_OPERAND else p["result"]
					assert_eq(p["answer"], expected, "answer matches format: %s" % p["text"])
					assert_eq(p["choices"].size(), s["choice_count"], "choice count")
					assert_has(p["choices"], p["answer"], "choices include answer")
					var uniq := {}
					for c in p["choices"]:
						assert_true(c >= 0, "non-negative choice")
						uniq[c] = true
					assert_eq(uniq.size(), p["choices"].size(), "unique choices")

func test_subtract_never_negative() -> void:
	var engine := MathEngine.new(7)
	for tier in range(1, 21):
		var s := _settings(tier, "beginner", ["subtract"])
		for i in 50:
			assert_true(engine.generate(s)["result"] >= 0)

func test_divide_is_whole() -> void:
	var engine := MathEngine.new(9)
	for tier in range(1, 21):
		var s := _settings(tier, "expert", ["divide"])
		for i in 50:
			var p := engine.generate(s)
			assert_true(p["b"] > 0, "no divide by zero")
			assert_eq(p["a"] % p["b"], 0, "whole quotient: %s" % p["text"])

func test_missing_operand_text() -> void:
	var engine := MathEngine.new(1)
	var p := engine.build_problem("add", 7, 5, MathEngine.FORMAT_MISSING_OPERAND)
	assert_eq(p["text"], "7 + ? = 12")
	assert_eq(p["answer"], 5)

func test_build_for_target_hits_target() -> void:
	var engine := MathEngine.new(3)
	for op in OPS:
		for target in [1, 6, 12, 17, 24, 36]:
			var p := engine.build_problem_for_target(op, target)
			assert_eq(p["result"], target, "%s -> %d (%s)" % [op, target, p["text"]])

func test_fact_key_is_commutative() -> void:
	assert_eq(MathEngine.fact_key("multiply", 7, 3), MathEngine.fact_key("multiply", 3, 7))
	assert_ne(MathEngine.fact_key("subtract", 7, 3), MathEngine.fact_key("subtract", 3, 7))
	assert_eq(MathEngine.parse_fact_key("divide:12:4"), {"op": "divide", "a": 12, "b": 4})

func test_review_draws_weak_facts() -> void:
	var engine := MathEngine.new(5)
	var mastery := MasteryTracker.new()
	mastery.record("add:2:3", false)
	var s := _settings(1, "beginner", ["add"])
	var hits := 0
	for i in 400:
		if engine.generate(s, mastery)["fact_key"] == "add:2:3":
			hits += 1
	# REVIEW_CHANCE is 0.35 -> expect ~140; random chance alone is tiny.
	assert_between(hits, 90, 200, "weak fact is re-asked often")
