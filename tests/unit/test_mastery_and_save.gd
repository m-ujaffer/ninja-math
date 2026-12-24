extends GutTest

func test_leitner_boxes() -> void:
	var m := MasteryTracker.new()
	for i in 6:
		m.record("add:1:2", true, 100)
	assert_eq(m.facts["add:1:2"]["box"], MasteryTracker.MAX_BOX)
	m.record("add:1:2", false, 101)
	assert_eq(m.facts["add:1:2"]["box"], 0)

func test_weak_facts_respect_bounds() -> void:
	var m := MasteryTracker.new()
	m.record("multiply:3:4", false)
	m.record("multiply:9:12", false)
	m.record("add:1:1", false)
	var weak := m.weak_facts("multiply", {"mult_max_num": 6})
	assert_eq(weak, ["multiply:3:4"])

func test_summary_accuracy() -> void:
	var m := MasteryTracker.new()
	m.record("add:1:2", true)
	m.record("add:1:3", false)
	assert_almost_eq(m.summary()["add"]["accuracy"], 0.5, 0.001)
	assert_eq(m.summary()["divide"]["seen"], 0)

func test_save_round_trip_through_json() -> void:
	var s := SaveData.new()
	s.mode = "expert"
	s.realms_cleared = 2
	s.mission_stars["1:3"] = 3
	s.beads = 42
	s.mastery.record("divide:12:4", true, 500)
	var json := JSON.stringify(s.to_dict())
	var back := SaveData.from_dict(JSON.parse_string(json))
	assert_eq(back.mode, "expert")
	assert_eq(back.realms_cleared, 2)
	assert_eq(back.mission_stars["1:3"], 3)
	assert_eq(back.beads, 42)
	assert_eq(back.mastery.facts["divide:12:4"]["box"], 1)
	assert_typeof(back.mastery.facts["divide:12:4"]["seen"], TYPE_INT)

func test_legacy_migration() -> void:
	var s := SaveData.from_legacy({
		"best_score": 1234, "mode": "beginner", "game_mode": "story",
		"music_enabled": false, "sfx_enabled": true, "music_volume": 0.3, "sfx_volume": 0.9,
	})
	assert_eq(s.legacy_best_score, 1234)
	assert_eq(s.mode, "beginner")
	assert_false(s.music_enabled)
	assert_almost_eq(s.music_volume, 0.3, 0.001)
	assert_eq(s.realms_cleared, 0)

func test_corrupt_values_are_clamped() -> void:
	var s := SaveData.from_dict({"settings": {"mode": "hacker", "music_volume": 9}, "progress": {"realms_cleared": 99, "beads": -5}})
	assert_eq(s.mode, "novice")
	assert_eq(s.music_volume, 1.0)
	assert_eq(s.realms_cleared, Realms.realm_count())
	assert_eq(s.beads, 0)
