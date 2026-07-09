extends Node
## Player-facing settings: audio, graphics, language, controls, accessibility.
##
## Persisted separately from the game save (settings survive a "delete save"
## and are shared across all slots). Applies changes live and broadcasts them
## through `EventBus.settings_changed` so any listener (AudioManager, HUD,
## accessibility layers) can react without polling.

const SETTINGS_PATH := "user://settings.cfg"

var _defaults := {
	# Audio (0..1 linear)
	"music_volume": 0.8,
	"sfx_volume": 0.9,
	"master_volume": 1.0,
	# Graphics
	"graphics_quality": 2,        # 0 low, 1 med, 2 high
	"show_fps": false,
	"bloom": true,
	"screen_shake": true,
	# Localization
	"language": "en",
	# Controls
	"control_layout": "right_handed",   # right_handed | left_handed | float
	"vibration": true,
	# Accessibility
	"colorblind_mode": 0,         # 0 none, 1 protanopia, 2 deuteranopia, 3 tritanopia
	"large_text": false,
	"subtitles": true,
	"reduced_motion": false,
}

var _values: Dictionary = {}

func _ready() -> void:
	load_settings()
	_apply_all()

func get_value(key: String) -> Variant:
	return _values.get(key, _defaults.get(key))

func set_value(key: String, value: Variant) -> void:
	if _values.get(key) == value:
		return
	_values[key] = value
	_apply_one(key, value)
	save_settings()
	EventBus.settings_changed.emit(key, value)

func reset_to_defaults() -> void:
	_values = _defaults.duplicate(true)
	save_settings()
	_apply_all()

func load_settings() -> void:
	_values = _defaults.duplicate(true)
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for key in _defaults.keys():
		if cfg.has_section_key("settings", key):
			_values[key] = cfg.get_value("settings", key)

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in _values.keys():
		cfg.set_value("settings", key, _values[key])
	cfg.save(SETTINGS_PATH)

# ---------------------------------------------------------------------------
#  Applying settings to engine state
# ---------------------------------------------------------------------------

func _apply_all() -> void:
	for key in _values.keys():
		_apply_one(key, _values[key])

func _apply_one(key: String, value: Variant) -> void:
	match key:
		"music_volume", "sfx_volume", "master_volume":
			# AudioManager owns the buses; it also reads these on _ready.
			if Engine.has_singleton("AudioManager") or has_node("/root/AudioManager"):
				AudioManager.apply_volumes()
		"graphics_quality":
			_apply_graphics_quality(int(value))
		"reduced_motion", "screen_shake":
			pass  # consumed by the FX layer via EventBus / get_value at use-site
		"large_text", "colorblind_mode":
			pass  # consumed by the UI theme layer

func _apply_graphics_quality(level: int) -> void:
	# Scale the rendering resolution to hit 60 FPS on weaker devices.
	match level:
		0:
			get_tree().root.scaling_3d_scale = 0.75
			get_tree().root.set("gui_embed_subwindows", true)
		1:
			get_tree().root.scaling_3d_scale = 0.85
		_:
			get_tree().root.scaling_3d_scale = 1.0
