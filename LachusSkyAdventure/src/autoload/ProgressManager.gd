extends Node
## Owns the meta-progression layer: XP & player level, achievements,
## unlockables, economy and daily rewards. It reads/writes the active save
## payload held by GameManager and emits EventBus signals so the UI stays
## in sync without direct coupling.
##
## Achievements are defined declaratively in `res://data/achievements.json`
## and evaluated against gameplay events routed through the EventBus.

var _achievement_defs: Array = []
var _run_stats: Dictionary = {}      ## per-run counters for achievement checks
var _coin_mult: int = 1              ## active Coin Multiplier power-up factor

func _ready() -> void:
	_load_achievement_defs()
	_reset_run_stats()
	# Subscribe to the events that drive progression.
	EventBus.enemy_defeated.connect(_on_enemy_defeated)
	EventBus.collectible_gathered.connect(_on_collectible_gathered)
	EventBus.level_completed.connect(_on_level_completed)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.level_started.connect(func(_n): _reset_run_stats())
	EventBus.powerup_activated.connect(_on_powerup_activated)
	EventBus.powerup_expired.connect(_on_powerup_expired)

func _on_powerup_activated(type: int, _duration: float) -> void:
	if type == Constants.PowerupType.COIN_MULTIPLIER:
		_coin_mult = 2

func _on_powerup_expired(type: int) -> void:
	if type == Constants.PowerupType.COIN_MULTIPLIER:
		_coin_mult = 1

# ---------------------------------------------------------------------------
#  XP & levelling
# ---------------------------------------------------------------------------

func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	var profile: Dictionary = _profile()
	profile["xp"] = int(profile.get("xp", 0)) + amount
	EventBus.xp_gained.emit(amount)
	# Level up as many times as the new XP total allows.
	while profile["xp"] >= Constants.xp_for_player_level(profile.get("player_level", 1)):
		profile["xp"] -= Constants.xp_for_player_level(profile["player_level"])
		profile["player_level"] = int(profile.get("player_level", 1)) + 1
		EventBus.player_level_up.emit(profile["player_level"])
		EventBus.request_sfx.emit("level_up")
	GameManager.mark_dirty()

# ---------------------------------------------------------------------------
#  Economy
# ---------------------------------------------------------------------------

func add_coins(amount: int) -> void:
	var eco: Dictionary = _economy()
	eco["coins"] = maxi(0, int(eco.get("coins", 0)) + amount)
	EventBus.coins_changed.emit(eco["coins"])
	GameManager.mark_dirty()

func spend_coins(amount: int) -> bool:
	var eco: Dictionary = _economy()
	if int(eco.get("coins", 0)) < amount:
		return false
	eco["coins"] -= amount
	EventBus.coins_changed.emit(eco["coins"])
	GameManager.mark_dirty()
	return true

func add_diamonds(amount: int) -> void:
	var eco: Dictionary = _economy()
	eco["diamonds"] = maxi(0, int(eco.get("diamonds", 0)) + amount)
	GameManager.mark_dirty()

# ---------------------------------------------------------------------------
#  Level completion / unlocking
# ---------------------------------------------------------------------------

## Records a cleared level: unlocks the next one, stores best stars & time.
func record_level_result(level_number: int, stars: int, time_seconds: float) -> void:
	var prog: Dictionary = _progress()
	var key := str(level_number)
	var best_stars: int = int(prog["level_stars"].get(key, 0))
	prog["level_stars"][key] = maxi(best_stars, stars)
	var best_time: float = float(prog["level_best_time"].get(key, 1e9))
	prog["level_best_time"][key] = minf(best_time, time_seconds)
	prog["highest_level"] = maxi(int(prog.get("highest_level", 1)), mini(level_number + 1, Constants.TOTAL_LEVELS))
	add_xp(Constants.XP_PER_LEVEL_CLEAR)
	GameManager.mark_dirty()

func is_level_unlocked(level_number: int) -> bool:
	return level_number <= int(_progress().get("highest_level", 1))

func level_stars(level_number: int) -> int:
	return int(_progress().get("level_stars", {}).get(str(level_number), 0))

func total_stars() -> int:
	var sum := 0
	for v in _progress().get("level_stars", {}).values():
		sum += int(v)
	return sum

# ---------------------------------------------------------------------------
#  Unlocks (shots, skins, wing tiers)
# ---------------------------------------------------------------------------

func unlock_shot(shot_name: String) -> void:
	var shots: Array = _unlocks().get("shots", [])
	if shot_name not in shots:
		shots.append(shot_name)
		GameManager.mark_dirty()

func has_shot(shot_name: String) -> bool:
	return shot_name in _unlocks().get("shots", [])

func unlock_skin(skin: String) -> void:
	var skins: Array = _unlocks().get("skins", [])
	if skin not in skins:
		skins.append(skin)
		GameManager.mark_dirty()

# ---------------------------------------------------------------------------
#  Daily reward / login streak
# ---------------------------------------------------------------------------

## Call on entering the main menu. Returns the reward dict if a new day's
## bonus is available, else an empty dict.
func claim_daily_if_available() -> Dictionary:
	var daily: Dictionary = _data().get("daily", {})
	var now := Time.get_unix_time_from_system()
	var last: float = float(daily.get("last_login_utc", 0))
	var one_day := 86400.0
	if now - last < one_day and _same_calendar_day(now, last):
		return {}
	# Continue streak if within 48h, else reset.
	if now - last <= 2 * one_day:
		daily["streak"] = int(daily.get("streak", 0)) + 1
	else:
		daily["streak"] = 1
	daily["last_login_utc"] = now
	_data()["daily"] = daily
	var reward := { "coins": 50 * int(daily["streak"]), "streak": int(daily["streak"]) }
	add_coins(reward["coins"])
	GameManager.mark_dirty()
	return reward

# ---------------------------------------------------------------------------
#  Achievements
# ---------------------------------------------------------------------------

func unlock_achievement(id: String) -> void:
	var list: Array = _data().get("achievements", [])
	if id in list:
		return
	list.append(id)
	_data()["achievements"] = list
	EventBus.achievement_unlocked.emit(id)
	EventBus.request_sfx.emit("achievement")
	GameManager.mark_dirty()

func is_achievement_unlocked(id: String) -> bool:
	return id in _data().get("achievements", [])

func _on_enemy_defeated(_type: int, _pos: Vector2) -> void:
	_run_stats["enemies"] = int(_run_stats.get("enemies", 0)) + 1
	add_xp(Constants.XP_PER_ENEMY)
	_check_threshold_achievements()

func _on_collectible_gathered(type: int, amount: int, _pos: Vector2) -> void:
	if type == Constants.CollectibleType.COIN:
		add_coins(amount * Constants.COIN_VALUE * _coin_mult)
	_run_stats["collected"] = int(_run_stats.get("collected", 0)) + amount
	_check_threshold_achievements()

func _on_level_completed(level_number: int, _stats: Dictionary) -> void:
	if level_number == 1:
		unlock_achievement("first_flight")
	if level_number == Constants.TOTAL_LEVELS:
		unlock_achievement("sky_saved")

func _on_boss_defeated(_name: String) -> void:
	unlock_achievement("boss_slayer")

func _check_threshold_achievements() -> void:
	for def in _achievement_defs:
		if is_achievement_unlocked(def.get("id", "")):
			continue
		var stat: String = def.get("stat", "")
		if stat != "" and int(_run_stats.get(stat, 0)) >= int(def.get("threshold", 1 << 30)):
			unlock_achievement(def["id"])

# ---------------------------------------------------------------------------
#  Helpers into the active save payload
# ---------------------------------------------------------------------------

func _data() -> Dictionary:      return GameManager.current_save
func _profile() -> Dictionary:   return _data().get("profile", {})
func _economy() -> Dictionary:   return _data().get("economy", {})
func _progress() -> Dictionary:  return _data().get("progress", {})
func _unlocks() -> Dictionary:   return _data().get("unlocks", {})

func _reset_run_stats() -> void:
	_run_stats = { "enemies": 0, "collected": 0 }

func _load_achievement_defs() -> void:
	var path := "res://data/achievements.json"
	if not FileAccess.file_exists(path):
		return
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Array:
		_achievement_defs = parsed

func _same_calendar_day(a: float, b: float) -> bool:
	var da := Time.get_date_dict_from_unix_time(int(a))
	var db := Time.get_date_dict_from_unix_time(int(b))
	return da.year == db.year and da.month == db.month and da.day == db.day
