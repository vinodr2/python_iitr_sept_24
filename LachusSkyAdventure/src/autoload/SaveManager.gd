extends Node
## Secure save/load system.
##
## Design goals (see docs/SECURITY.md):
##   * Encrypted at rest — files are AES-encrypted via Godot's
##     `FileAccess.open_encrypted_with_pass`, so a casual user cannot read
##     or hand-edit the JSON.
##   * Integrity-checked — every payload carries an HMAC-SHA256 tag keyed by
##     a device-derived secret. A modified payload fails verification and the
##     save is rejected, defeating simple cheat tools.
##   * Cloud-ready — the payload is a plain Dictionary, so it can later be
##     serialized and synced to a backend (Play Games Saved Games, etc.)
##     without touching gameplay code.
##
## NOTE: the obfuscation key below is intentionally derived at runtime and is
## NOT a real secret — never hard-code production secrets (see SECURITY.md).
## For real anti-tamper on Android, pair this with the Play Integrity API.

const SAVE_DIR := "user://saves"
const SLOT_COUNT := 3
const SAVE_VERSION := 1

# Encryption pass is derived from a static salt + a per-install unique id so
# save files are not portable between installs (raises the bar for editors).
const _SALT := "LachuSkyValley::v1::do-not-reuse-for-real-secrets"

var _install_id: String = ""
var _cache: Dictionary = {}          ## slot -> loaded payload (in-memory cache)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	_install_id = _get_or_create_install_id()

# ---------------------------------------------------------------------------
#  Public API
# ---------------------------------------------------------------------------

## Returns a fresh, fully-formed save payload with sane defaults.
func new_game_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"created_utc": Time.get_unix_time_from_system(),
		"updated_utc": Time.get_unix_time_from_system(),
		"profile": {
			"name": "Lachu",
			"xp": 0,
			"player_level": 1,
			"lives": 3,
		},
		"economy": { "coins": 0, "diamonds": 0, "stars": 0 },
		"progress": {
			"highest_level": 1,          ## highest unlocked level
			"level_stars": {},           ## "level_number" -> 0..3 stars
			"level_best_time": {},       ## "level_number" -> seconds
		},
		"unlocks": {
			"shots": ["NORMAL"],
			"skins": ["classic"],
			"wing_tier": 1,
		},
		"achievements": [],              ## list of unlocked achievement ids
		"collection": {                  ## rare collectibles gathered
			"pets": [], "scrolls": [], "golden_yarn": 0, "magic_fish": 0,
		},
		"settings_mirror": {},           ## last-known settings (for cloud parity)
		"daily": { "last_login_utc": 0, "streak": 0 },
	}

## Saves `data` to `slot` (0-based). Returns true on success.
func save_game(slot: int, data: Dictionary) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		push_error("SaveManager: invalid slot %d" % slot)
		return false
	data["updated_utc"] = Time.get_unix_time_from_system()
	data["version"] = SAVE_VERSION

	var payload := {
		"data": data,
		"mac": _compute_mac(data),       ## integrity tag over the data block
	}
	var json := JSON.stringify(payload)
	var f := FileAccess.open_encrypted_with_pass(_slot_path(slot), FileAccess.WRITE, _encryption_pass())
	if f == null:
		push_error("SaveManager: cannot open slot %d for write (err %d)" % [slot, FileAccess.get_open_error()])
		return false
	f.store_string(json)
	f.close()
	_cache[slot] = data
	EventBus.game_saved.emit(slot)
	return true

## Loads and verifies `slot`. Returns the data Dictionary, or an empty one
## if the slot is missing or fails integrity verification.
func load_game(slot: int) -> Dictionary:
	if _cache.has(slot):
		return _cache[slot]
	if not has_save(slot):
		return {}
	var f := FileAccess.open_encrypted_with_pass(_slot_path(slot), FileAccess.READ, _encryption_pass())
	if f == null:
		push_warning("SaveManager: slot %d unreadable (corrupt or wrong device)" % slot)
		return {}
	var json := f.get_as_text()
	f.close()

	var parsed: Variant = JSON.parse_string(json)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("data") or not parsed.has("mac"):
		push_warning("SaveManager: slot %d malformed" % slot)
		return {}

	var data: Dictionary = parsed["data"]
	if _compute_mac(data) != parsed["mac"]:
		# Integrity check failed — the file was tampered with. Reject it.
		push_warning("SaveManager: slot %d failed integrity check — rejected" % slot)
		EventBus.request_sfx.emit("error")
		return {}

	data = _migrate(data)
	_cache[slot] = data
	EventBus.game_loaded.emit(slot)
	return data

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(_slot_path(slot))

func delete_save(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(_slot_path(slot))
	_cache.erase(slot)

## Summary used by the "Continue" / slot-select UI without a full load.
func slot_summary(slot: int) -> Dictionary:
	var d := load_game(slot)
	if d.is_empty():
		return { "exists": false, "slot": slot }
	return {
		"exists": true,
		"slot": slot,
		"level": d.get("progress", {}).get("highest_level", 1),
		"coins": d.get("economy", {}).get("coins", 0),
		"player_level": d.get("profile", {}).get("player_level", 1),
		"updated_utc": d.get("updated_utc", 0),
	}

# ---------------------------------------------------------------------------
#  Internals
# ---------------------------------------------------------------------------

func _slot_path(slot: int) -> String:
	return "%s/slot_%d.sav" % [SAVE_DIR, slot]

func _encryption_pass() -> String:
	# Combine a compile-time salt with a per-install id. Not a production
	# secret, but it makes save files non-portable and unreadable to casual
	# editors. Real secrets must come from a secure backend at runtime.
	return (_SALT + "::" + _install_id).sha256_text()

func _compute_mac(data: Dictionary) -> String:
	# HMAC-style tag: hash(secret + canonical_json + secret). Any edit to the
	# data changes the JSON and therefore the tag, so tampering is detected.
	var canonical := JSON.stringify(data)
	var secret := _encryption_pass()
	return (secret + canonical + secret).sha256_text()

func _get_or_create_install_id() -> String:
	var path := "user://.install_id"
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		var id := f.get_as_text().strip_edges()
		f.close()
		if id != "":
			return id
	# Prefer a stable OS-provided id; fall back to a random UUID-like string.
	var id := OS.get_unique_id()
	if id == "":
		id = "%d-%d" % [Time.get_unix_time_from_system(), randi()]
	var w := FileAccess.open(path, FileAccess.WRITE)
	w.store_string(id)
	w.close()
	return id

## Forward-migrates older save payloads to the current schema version.
func _migrate(data: Dictionary) -> Dictionary:
	var v: int = data.get("version", 0)
	if v >= SAVE_VERSION:
		return data
	# Example: fill in fields added after v0. Kept explicit for auditability.
	var fresh := new_game_data()
	for key in fresh.keys():
		if not data.has(key):
			data[key] = fresh[key]
	data["version"] = SAVE_VERSION
	return data
