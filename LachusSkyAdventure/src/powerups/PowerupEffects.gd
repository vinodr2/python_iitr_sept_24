extends Node
class_name PowerupEffects
## Player component that applies and reverts timed power-up buffs. Attach as a
## child named "PowerupEffects" under the Player. Keeps all buff bookkeeping out
## of the player controller (single-responsibility) and guarantees effects are
## cleanly reverted even if the player picks up the same buff twice.

var _player: Player
var _active: Dictionary = {}          ## type -> time remaining

func _ready() -> void:
	_player = get_parent() as Player
	set_process(true)

func _process(delta: float) -> void:
	if _active.is_empty():
		return
	for type in _active.keys():
		_active[type] -= delta
		if _active[type] <= 0.0:
			_revert(type)
			_active.erase(type)
			EventBus.powerup_expired.emit(type)

func apply(type: int, duration: float, magnitude: float) -> void:
	if _player == null:
		return
	var refreshed := _active.has(type)
	_active[type] = duration
	if refreshed:
		return                        # already applied, just extend the timer
	match type:
		Constants.PowerupType.SHIELD:
			_player.shielded = true
		Constants.PowerupType.INVINCIBILITY:
			_player.invincible = true
		Constants.PowerupType.SPEED_BOOTS:
			_player.speed_multiplier = 1.6
		Constants.PowerupType.MAGNET:
			set_meta("magnet", true)
		Constants.PowerupType.COIN_MULTIPLIER:
			set_meta("coin_mult", int(maxf(2.0, magnitude)))
		Constants.PowerupType.MINI_LACHU:
			_player.scale = Vector2(0.6, 0.6)
		Constants.PowerupType.GIANT_LACHU:
			_player.scale = Vector2(1.5, 1.5)
			_player.invulnerable = true
		Constants.PowerupType.ROCKET_WINGS:
			_player.energy = Constants.ENERGY_MAX      # infinite-ish flight burst
			set_meta("rocket", true)
		Constants.PowerupType.WING_UPGRADE:
			_player.can_double_jump = true
			_player.can_dash = true
			_apply_wing_tier()
		Constants.PowerupType.HEALTH_HEART:
			_player.heal(1); _active.erase(type)       # instant, no timer
		Constants.PowerupType.EXTRA_LIFE:
			GameManager.current_save["profile"]["lives"] += 1
			GameManager.mark_dirty(); _active.erase(type)

func _process_magnet() -> void:
	if not has_meta("magnet"):
		return
	for c in get_tree().get_nodes_in_group("collectible"):
		if c.has_method("attract_to") and _player.global_position.distance_to(c.global_position) < 220.0:
			c.attract_to(_player)

func _physics_process(_delta: float) -> void:
	_process_magnet()
	if has_meta("rocket"):
		# Keep energy topped up while Rocket Wings are active.
		_player.energy = Constants.ENERGY_MAX

func is_active(type: int) -> bool:
	return _active.has(type)

func coin_multiplier() -> int:
	return int(get_meta("coin_mult", 1)) if has_meta("coin_mult") else 1

func _apply_wing_tier() -> void:
	var tier: int = int(GameManager.current_save.get("unlocks", {}).get("wing_tier", 1))
	GameManager.current_save["unlocks"]["wing_tier"] = mini(tier + 1, 5)
	GameManager.mark_dirty()

func _revert(type: int) -> void:
	if _player == null:
		return
	match type:
		Constants.PowerupType.SHIELD:
			_player.shielded = false
		Constants.PowerupType.INVINCIBILITY:
			_player.invincible = false
		Constants.PowerupType.SPEED_BOOTS:
			_player.speed_multiplier = 1.0
		Constants.PowerupType.MAGNET:
			remove_meta("magnet")
		Constants.PowerupType.COIN_MULTIPLIER:
			remove_meta("coin_mult")
		Constants.PowerupType.MINI_LACHU, Constants.PowerupType.GIANT_LACHU:
			_player.scale = Vector2.ONE
			if type == Constants.PowerupType.GIANT_LACHU:
				_player.invulnerable = false
		Constants.PowerupType.ROCKET_WINGS:
			remove_meta("rocket")
