extends Node
## Global, read-only game constants and enumerations.
##
## Registered as the `Constants` autoload so every script can reference
## tuning values and shared enums without hard-coding magic numbers.
## Keeping these in one place is what lets designers rebalance the whole
## game (jump height, energy drain, damage) from a single file.

# ---------------------------------------------------------------------------
#  Meta
# ---------------------------------------------------------------------------
const GAME_TITLE := "Lachu's Sky Adventure"
const GAME_VERSION := "0.1.0"
const TOTAL_LEVELS := 100
const LEVELS_PER_WORLD := 10          ## every 10th level is a boss level
const TARGET_FPS := 60

# ---------------------------------------------------------------------------
#  Physics / movement tuning (pixels & seconds unless noted)
# ---------------------------------------------------------------------------
const GRAVITY := 1400.0
const MAX_FALL_SPEED := 900.0
const SLOW_FALL_SPEED := 140.0        ## capped fall speed while Slow Fall held
const RUN_SPEED := 260.0
const RUN_ACCEL := 2200.0
const RUN_FRICTION := 2600.0
const AIR_ACCEL := 1400.0
const JUMP_VELOCITY := -540.0
const DOUBLE_JUMP_VELOCITY := -480.0
const COYOTE_TIME := 0.10             ## grace window to jump after leaving ground
const JUMP_BUFFER := 0.12             ## grace window to register early jump press
const DASH_SPEED := 720.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.55
const FLY_LIFT := -520.0              ## upward accel applied while flying
const FLY_MAX_UP := -360.0
const FLY_MAX_DOWN := 300.0
const HOVER_DAMPING := 0.82

# ---------------------------------------------------------------------------
#  Energy (wing) system
# ---------------------------------------------------------------------------
const ENERGY_MAX := 100.0
const ENERGY_FLY_DRAIN := 28.0        ## per second while flying
const ENERGY_DASH_COST := 12.0
const ENERGY_BLAST_COST := 20.0
const ENERGY_REGEN := 16.0            ## per second when grounded / not flying
const ENERGY_REGEN_DELAY := 0.6       ## delay before regen kicks in

# ---------------------------------------------------------------------------
#  Combat
# ---------------------------------------------------------------------------
const PLAYER_MAX_HEARTS := 3
const PLAYER_INVULN_TIME := 1.2       ## after taking damage
const PROJECTILE_SPEED := 620.0
const PROJECTILE_LIFETIME := 1.4
const SHOOT_COOLDOWN := 0.22

# ---------------------------------------------------------------------------
#  Economy / progression
# ---------------------------------------------------------------------------
const COIN_VALUE := 1
const DIAMOND_VALUE := 25
const STAR_VALUE := 10
const XP_PER_ENEMY := 5
const XP_PER_LEVEL_CLEAR := 100
const XP_CURVE_BASE := 150            ## xp needed for level 2; scales quadratically

# ---------------------------------------------------------------------------
#  Enumerations
# ---------------------------------------------------------------------------
enum PlayerState { IDLE, RUN, JUMP, DOUBLE_JUMP, FALL, FLY, HOVER, DASH, SLOW_FALL, HURT, DEAD, CELEBRATE }

enum ShotType { NORMAL, TRIPLE, ICE, FIRE, LIGHTNING, RAINBOW, CHARGED, HOMING }

enum PowerupType {
	WING_UPGRADE, SHIELD, HEALTH_HEART, EXTRA_LIFE, SPEED_BOOTS, MAGNET,
	COIN_MULTIPLIER, INVINCIBILITY, MINI_LACHU, GIANT_LACHU, ROCKET_WINGS
}

enum CollectibleType { COIN, STAR, DIAMOND, MAGIC_FISH, GOLDEN_YARN, ANCIENT_SCROLL, HIDDEN_KEY, TREASURE_CHEST, PET }

enum EnemyType {
	CROW, ROBOTIC_OWL, GHOST_BAT, SPIDER, CRAB, SLIME, FIRE_SPIRIT,
	ICE_MONSTER, STONE_GOLEM, MECHANICAL_BEE, PLANT_MONSTER, SHADOW_WOLF
}

enum DamageElement { PHYSICAL, ICE, FIRE, LIGHTNING, MAGIC }

enum GameScreen { BOOT, MAIN_MENU, LEVEL_SELECT, GAMEPLAY, PAUSE, SHOP, ACHIEVEMENTS, COLLECTION, CHARACTER, STORY, CREDITS, GAME_OVER, VICTORY }

# ---------------------------------------------------------------------------
#  World theme table — one entry per 10-level world (15 worlds > 100 levels,
#  so worlds cycle their extra themes into later level bands).
# ---------------------------------------------------------------------------
var WORLDS := [
	{ "id": 0,  "name": "Green Meadows",     "tint": Color(0.62, 0.86, 0.45), "music": "world_meadows" },
	{ "id": 1,  "name": "Whispering Forest", "tint": Color(0.30, 0.62, 0.34), "music": "world_forest" },
	{ "id": 2,  "name": "River & Waterfalls","tint": Color(0.36, 0.72, 0.86), "music": "world_river" },
	{ "id": 3,  "name": "Snowfields",        "tint": Color(0.85, 0.92, 0.98), "music": "world_snow" },
	{ "id": 4,  "name": "Ice Caves",         "tint": Color(0.58, 0.78, 0.92), "music": "world_ice" },
	{ "id": 5,  "name": "Golden Desert",     "tint": Color(0.94, 0.82, 0.48), "music": "world_desert" },
	{ "id": 6,  "name": "Ancient Temple",    "tint": Color(0.78, 0.68, 0.45), "music": "world_temple" },
	{ "id": 7,  "name": "Volcano",           "tint": Color(0.86, 0.36, 0.24), "music": "world_volcano" },
	{ "id": 8,  "name": "Sky Islands",       "tint": Color(0.66, 0.84, 0.98), "music": "world_sky" },
	{ "id": 9,  "name": "Cloud Kingdom",     "tint": Color(0.92, 0.92, 1.00), "music": "world_cloud" },
	{ "id": 10, "name": "Haunted Castle",    "tint": Color(0.42, 0.36, 0.52), "music": "world_haunted" },
	{ "id": 11, "name": "Mechanical Factory","tint": Color(0.58, 0.58, 0.64), "music": "world_factory" },
	{ "id": 12, "name": "Dark Realm",        "tint": Color(0.28, 0.22, 0.36), "music": "world_dark" },
	{ "id": 13, "name": "Crystal Expanse",   "tint": Color(0.72, 0.60, 0.92), "music": "world_crystal" },
	{ "id": 14, "name": "Final Sky Palace",  "tint": Color(0.98, 0.90, 0.66), "music": "world_palace" },
]

# Name->enum maps, built once at startup. Using explicit String keys avoids any
# String/StringName ambiguity when looking up enum values from JSON data.
var _collectible_map: Dictionary = {}
var _powerup_map: Dictionary = {}

func _ready() -> void:
	for k in CollectibleType.keys():
		_collectible_map[String(k)] = CollectibleType[k]
	for k in PowerupType.keys():
		_powerup_map[String(k)] = PowerupType[k]

## Maps a collectible type name (from level JSON) to its enum value.
func collectible_from_name(n: String) -> int:
	return _collectible_map.get(n, CollectibleType.COIN)

## Maps a power-up type name (from level JSON) to its enum value.
func powerup_from_name(n: String) -> int:
	return _powerup_map.get(n, PowerupType.SHIELD)

## Lowercase enum-key name for a collectible/power-up type (matches art & data
## file names, e.g. CollectibleType.GOLDEN_YARN -> "golden_yarn").
func collectible_name(type: int) -> String:
	var keys := CollectibleType.keys()
	return String(keys[type]).to_lower() if type >= 0 and type < keys.size() else "coin"

func powerup_name(type: int) -> String:
	var keys := PowerupType.keys()
	return String(keys[type]).to_lower() if type >= 0 and type < keys.size() else "shield"

## Human-readable label for a shot type enum value.
func shot_name(shot: int) -> String:
	var keys := ShotType.keys()
	return String(keys[shot]).capitalize() if shot >= 0 and shot < keys.size() else "Normal"

## Returns the world descriptor for a 1-based level number.
func world_for_level(level_number: int) -> Dictionary:
	var idx := int((clampi(level_number, 1, TOTAL_LEVELS) - 1) / LEVELS_PER_WORLD)
	return WORLDS[idx % WORLDS.size()]

## True when the given 1-based level is a boss level (every 10th).
func is_boss_level(level_number: int) -> bool:
	return level_number % LEVELS_PER_WORLD == 0

## XP required to advance FROM the given player level (quadratic curve).
func xp_for_player_level(player_level: int) -> int:
	return int(XP_CURVE_BASE * player_level * (1.0 + player_level * 0.15))
