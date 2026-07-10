extends Node2D
## Lightweight particle spawner. Listens to `EventBus.request_particles` and
## emits a short CPUParticles2D burst tinted per effect name. CPUParticles are
## used (not GPUParticles) because they are the safe choice across the low-end
## Android GPUs this game targets.
##
## Effects are pooled implicitly by CPUParticles' one-shot auto-recycle: each
## burst frees itself after its lifetime. Colours/counts live in `_PRESETS`.

const _PRESETS := {
	"hit_spark":      { "color": Color(1, 1, 0.6),   "count": 8,  "speed": 160 },
	"crit":           { "color": Color(1, 0.4, 0.4), "count": 14, "speed": 220 },
	"enemy_poof":     { "color": Color(0.7, 0.7, 0.8),"count": 16, "speed": 140 },
	"sparkle":        { "color": Color(1, 0.95, 0.5), "count": 10, "speed": 120 },
	"double_jump":    { "color": Color(0.8, 0.9, 1),  "count": 12, "speed": 130 },
	"dash_trail":     { "color": Color(0.6, 1, 0.9),  "count": 10, "speed": 90 },
	"powerup_burst":  { "color": Color(1, 0.6, 1),    "count": 20, "speed": 200 },
	"boss_explosion": { "color": Color(1, 0.5, 0.2),  "count": 40, "speed": 320 },
	"burn":           { "color": Color(1, 0.5, 0.15), "count": 6,  "speed": 80 },
	"lightning_arc":  { "color": Color(1, 1, 0.5),    "count": 6,  "speed": 100 },
}

func _ready() -> void:
	EventBus.request_particles.connect(_spawn)

func _spawn(effect_name: String, pos: Vector2) -> void:
	if SettingsManager.get_value("reduced_motion") and effect_name not in ["boss_explosion"]:
		return
	var preset: Dictionary = _PRESETS.get(effect_name, _PRESETS["sparkle"])
	var p := CPUParticles2D.new()
	p.global_position = pos
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = int(preset["count"])
	p.lifetime = 0.6
	p.initial_velocity_min = preset["speed"] * 0.5
	p.initial_velocity_max = preset["speed"]
	p.direction = Vector2.UP
	p.spread = 180.0
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = preset["color"]
	add_child(p)
	# Auto-clean once the burst finishes.
	get_tree().create_timer(1.0).timeout.connect(func():
		if is_instance_valid(p): p.queue_free())
