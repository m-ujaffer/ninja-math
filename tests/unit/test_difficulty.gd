extends GutTest

func test_bands_match_v1_curve() -> void:
	assert_eq(Difficulty.get_answer_band(1, "expert"), Vector2i(10, 50))
	assert_eq(Difficulty.get_answer_band(2, "expert"), Vector2i(50, 90))
	assert_eq(Difficulty.get_answer_band(1, "beginner"), Vector2i(0, 20))
	assert_eq(Difficulty.get_answer_band(3, "beginner"), Vector2i(20, 40))

func test_unknown_mode_falls_back_to_novice() -> void:
	assert_eq(Difficulty.get_answer_band(1, "bogus"), Difficulty.get_answer_band(1, "novice"))

func test_operand_bounds_are_ordered() -> void:
	for mode in Difficulty.MODES:
		for tier in range(1, 21):
			var b := Difficulty.derive_operand_bounds(Difficulty.get_answer_band(tier, mode))
			assert_true(b["min_num"] < b["max_num"])
			assert_true(b["mult_min_num"] < b["mult_max_num"])
			assert_true(b["min_num"] >= 1 and b["mult_min_num"] >= 1)

func test_realm_tiers_and_ops() -> void:
	assert_eq(Realms.tier_for(0, 0), 1)
	assert_eq(Realms.tier_for(4, 3), Realms.total_missions())
	assert_eq(Realms.ops_for(2, 1), ["multiply"])
	assert_eq(Realms.ops_for(4, 0).size(), 2)
	assert_eq(Realms.ops_for(4, 0), Realms.ops_for(4, 0), "final realm ops are stable")
	assert_eq(Realms.ops_for(4, 3).size(), 4, "Null fight uses all ops")
	assert_eq(Realms.powers_unlocked(0), ["sum_volley"])
	assert_eq(Realms.powers_unlocked(5).size(), 4)
