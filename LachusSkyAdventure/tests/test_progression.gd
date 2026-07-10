extends GutTest
## Tests the meta-progression: coins, XP/level-up, and level unlocking. Uses a
## throwaway save payload injected into GameManager so it never touches disk.

func before_each() -> void:
	GameManager.current_save = SaveManager.new_game_data()

func test_coins_add_and_spend() -> void:
	ProgressManager.add_coins(100)
	assert_eq(GameManager.current_save["economy"]["coins"], 100)
	assert_true(ProgressManager.spend_coins(60))
	assert_eq(GameManager.current_save["economy"]["coins"], 40)
	assert_false(ProgressManager.spend_coins(1000), "cannot overspend")
	assert_eq(GameManager.current_save["economy"]["coins"], 40)

func test_xp_triggers_level_up() -> void:
	watch_signals(EventBus)
	var needed := Constants.xp_for_player_level(1)
	ProgressManager.add_xp(needed + 5)
	assert_eq(GameManager.current_save["profile"]["player_level"], 2)
	assert_signal_emitted(EventBus, "player_level_up")

func test_level_result_unlocks_next() -> void:
	ProgressManager.record_level_result(1, 3, 42.0)
	assert_eq(GameManager.current_save["progress"]["highest_level"], 2)
	assert_eq(ProgressManager.level_stars(1), 3)
	assert_true(ProgressManager.is_level_unlocked(2))
	assert_false(ProgressManager.is_level_unlocked(3))

func test_stars_only_increase() -> void:
	ProgressManager.record_level_result(5, 3, 30.0)
	ProgressManager.record_level_result(5, 1, 90.0)   # worse result
	assert_eq(ProgressManager.level_stars(5), 3, "best stars are kept")
