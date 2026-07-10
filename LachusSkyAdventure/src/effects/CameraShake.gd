extends Camera2D
## Follow camera with trauma-based screen shake. Listens to
## `EventBus.request_screen_shake` and adds a decaying random offset, honouring
## the player's "screen shake" / "reduced motion" accessibility settings.
##
## Uses the classic "trauma squared" model so small hits nudge and big hits
## slam, with smooth falloff — feels good without being nauseating.

@export var decay := 1.6              ## trauma lost per second
@export var max_offset := Vector2(18, 12)
@export var max_roll := 0.06

var _trauma := 0.0
var _t := 0.0

func _ready() -> void:
	EventBus.request_screen_shake.connect(_add_trauma)

func _add_trauma(strength: float, _duration: float) -> void:
	if not SettingsManager.get_value("screen_shake") or SettingsManager.get_value("reduced_motion"):
		return
	_trauma = clampf(_trauma + strength / 16.0, 0.0, 1.0)

func _process(delta: float) -> void:
	if _trauma <= 0.0:
		offset = Vector2.ZERO
		rotation = 0.0
		return
	_t += delta * 30.0
	var amount := _trauma * _trauma       # trauma-squared falloff
	offset = Vector2(
		max_offset.x * amount * _noise(0),
		max_offset.y * amount * _noise(1)
	)
	rotation = max_roll * amount * _noise(2)
	_trauma = maxf(0.0, _trauma - decay * delta)

func _noise(seed_offset: int) -> float:
	# Cheap deterministic pseudo-noise in [-1, 1].
	return sin(_t * (1.0 + seed_offset) + seed_offset * 12.9898) * cos(_t * 0.7 + seed_offset)
