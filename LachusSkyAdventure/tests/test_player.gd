extends GutTest
## Tests the player's combat/energy invariants by instancing the real Player
## scene. Movement physics are covered by manual/QA passes (see
## docs/TESTING_CHECKLIST.md); here we assert the deterministic state that unit
## tests can reliably check.

const PlayerScene := preload("res://scenes/player/Player.tscn")

var _player: Player

func before_each() -> void:
	GameManager.current_save = SaveManager.new_game_data()
	_player = PlayerScene.instantiate()
	add_child_autofree(_player)
	await wait_frames(1)

func test_initial_state() -> void:
	assert_eq(_player.hearts, _player.max_hearts)
	assert_almost_eq(_player.energy, Constants.ENERGY_MAX, 0.01)

func test_take_damage_reduces_hearts() -> void:
	var start := _player.hearts
	_player.invulnerable = false
	_player.take_damage(1)
	assert_eq(_player.hearts, start - 1)
	assert_true(_player.invulnerable, "i-frames start after a hit")

func test_shield_absorbs_one_hit() -> void:
	_player.shielded = true
	_player.invulnerable = false
	var start := _player.hearts
	_player.take_damage(1)
	assert_eq(_player.hearts, start, "shield absorbs the hit")
	assert_false(_player.shielded, "shield is consumed")

func test_heal_caps_at_max() -> void:
	_player.hearts = 1
	_player.heal(10)
	assert_eq(_player.hearts, _player.max_hearts)

func test_invincible_ignores_damage() -> void:
	_player.invincible = true
	_player.invulnerable = false
	var start := _player.hearts
	_player.take_damage(2)
	assert_eq(_player.hearts, start)
