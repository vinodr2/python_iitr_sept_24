extends GutTest
## Tests the level data pipeline: real levels load with all required fields, and
## a missing/invalid level degrades gracefully to a completable fallback.

func test_all_levels_present_and_valid() -> void:
	for n in [1, 2, 10, 50, 99, 100]:
		assert_true(LevelLoader.exists(n), "level %d file exists" % n)
		var d := LevelLoader.load_level(n)
		for key in ["number", "width", "player_spawn", "goal", "platforms"]:
			assert_has(d, key, "level %d has %s" % [n, key])
		assert_gt(d["platforms"].size(), 0, "level %d has ground" % n)

func test_boss_levels_declare_a_boss() -> void:
	for n in [10, 20, 100]:
		var d := LevelLoader.load_level(n)
		assert_true(d.has("boss") and String(d["boss"]) != "",
			"level %d should declare a boss" % n)

func test_fallback_for_missing_level() -> void:
	var d := LevelLoader.load_level(99999)   # no such file
	assert_has(d, "platforms")
	assert_gt(d["goal"][0], d["player_spawn"][0], "goal is reachable to the right")
