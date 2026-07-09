extends RefCounted
class_name EnemyDB
## Static loader/cache for enemy definitions in `res://data/enemies.json`.
## Keeps enemy tuning as data so designers can rebalance without touching code.

const PATH := "res://data/enemies.json"
static var _cache: Dictionary = {}
static var _loaded := false

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		push_warning("EnemyDB: %s missing" % PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		_cache = parsed

## Returns the config dict for an enemy id, or {} if unknown.
static func get_config(id: String) -> Dictionary:
	_ensure_loaded()
	return _cache.get(id, {})

static func all_ids() -> Array:
	_ensure_loaded()
	return _cache.keys()
