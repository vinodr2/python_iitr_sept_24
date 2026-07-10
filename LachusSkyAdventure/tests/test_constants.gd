extends GutTest
## Unit tests for the Constants singleton: world mapping, boss cadence and the
## XP progression curve. These guard the tuning maths the whole game relies on.

func test_total_levels_and_worlds() -> void:
	assert_eq(Constants.TOTAL_LEVELS, 100)
	assert_true(Constants.WORLDS.size() >= 1)

func test_world_for_level_bounds() -> void:
	# Levels 1-10 belong to world 0, 11-20 to world 1, etc.
	assert_eq(Constants.world_for_level(1)["id"], 0)
	assert_eq(Constants.world_for_level(10)["id"], 0)
	assert_eq(Constants.world_for_level(11)["id"], 1)
	# Out-of-range clamps rather than crashing.
	assert_eq(Constants.world_for_level(0)["id"], 0)
	assert_eq(Constants.world_for_level(999)["id"], Constants.world_for_level(100)["id"])

func test_boss_levels_every_tenth() -> void:
	for n in range(1, 101):
		assert_eq(Constants.is_boss_level(n), n % 10 == 0,
			"level %d boss flag" % n)

func test_xp_curve_is_increasing() -> void:
	var prev := 0
	for lvl in range(1, 20):
		var need := Constants.xp_for_player_level(lvl)
		assert_gt(need, prev, "xp requirement should grow at level %d" % lvl)
		prev = need
