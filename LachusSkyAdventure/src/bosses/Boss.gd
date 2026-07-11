extends CharacterBody2D
class_name Boss
## Multi-phase boss base. Every 10th level spawns one of these. A boss is a
## bigger, scripted enemy with a health bar (shown via EventBus.boss_* signals)
## and a sequence of phases, each changing its attack pattern and speed.
##
## Concrete bosses (Giant Crow King, Ice Dragon, ... Dark Emperor Raven) are
## defined by data in `res://data/bosses.json`: name, health, phase thresholds
## and the attack pattern id used in each phase. This mirrors the enemy system's
## data-driven design so all eight+ bosses share one robust code path.

@export var boss_id := "crow_king"

var boss_name := "Giant Crow King"
var max_health := 60
var health := 60
var phases: Array = []               ## [{ "hp_pct": 0.66, "pattern": "dive", "speed": 1.2 }, ...]
var current_phase := 0
var _player: Node2D = null
var _time := 0.0
var _attack_timer := 0.0
var _dead := false

@onready var sprite: AnimatedSprite2D = get_node_or_null("Sprite")

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	collision_layer = 1 << 2
	collision_mask = 1 << 0
	_apply_config(_load_config())
	SpriteUtil.apply_art(sprite, "res://assets/sprites/bosses/%s.svg" % boss_id,
		PackedStringArray(["idle"]))
	_player = _find_player()
	EventBus.boss_spawned.emit(boss_name, max_health)
	EventBus.boss_phase_changed.emit(current_phase)

func _load_config() -> Dictionary:
	var path := "res://data/bosses.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed.get(boss_id, {})
	return {}

func _apply_config(cfg: Dictionary) -> void:
	if cfg.is_empty():
		return
	boss_name = cfg.get("name", boss_name)
	max_health = int(cfg.get("health", max_health))
	health = max_health
	phases = cfg.get("phases", phases)

func _physics_process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	if not is_instance_valid(_player):
		_player = _find_player()
	_attack_timer -= delta
	_update_phase()
	var pat := _current_pattern()
	_run_pattern(pat, delta)
	move_and_slide()
	# Melee/charge patterns hurt the player on contact (i-frames prevent spam).
	if is_instance_valid(_player) and global_position.distance_to(_player.global_position) < 90.0:
		if _player.has_method("take_damage"):
			_player.take_damage(1, self)

# ---------------------------------------------------------------------------
#  Phase management
# ---------------------------------------------------------------------------

func _update_phase() -> void:
	var pct := float(health) / float(max_health)
	var target_phase := 0
	for i in phases.size():
		if pct <= float(phases[i].get("hp_pct", 1.0)):
			target_phase = i
	if target_phase != current_phase:
		current_phase = target_phase
		EventBus.boss_phase_changed.emit(current_phase)
		EventBus.request_screen_shake.emit(10.0, 0.5)
		EventBus.request_sfx.emit("boss_roar")

func _current_pattern() -> String:
	if phases.is_empty():
		return "chase"
	return phases[clampi(current_phase, 0, phases.size() - 1)].get("pattern", "chase")

func _phase_speed() -> float:
	if phases.is_empty():
		return 1.0
	return float(phases[clampi(current_phase, 0, phases.size() - 1)].get("speed", 1.0))

# ---------------------------------------------------------------------------
#  Attack patterns (extendable per boss)
# ---------------------------------------------------------------------------

func _run_pattern(pattern: String, delta: float) -> void:
	var spd := 90.0 * _phase_speed()
	match pattern:
		"dive":
			# Swoop toward the player in an arc.
			if is_instance_valid(_player):
				var to := (_player.global_position - global_position).normalized()
				velocity = velocity.lerp(to * spd * 2.5, 0.05)
		"hover_shoot":
			velocity.y = sin(_time * 2.0) * 60.0
			velocity.x = move_toward(velocity.x, 0.0, 200 * delta)
			if _attack_timer <= 0.0:
				_attack_timer = 1.1 / _phase_speed()
				_spawn_projectile_fan(5)
		"charge":
			if is_instance_valid(_player):
				var dir := signf(_player.global_position.x - global_position.x)
				velocity.x = dir * spd * 3.0
				velocity.y += Constants.GRAVITY * delta
		_:  # "chase"
			if is_instance_valid(_player):
				var to := (_player.global_position - global_position).normalized()
				velocity = to * spd

func _spawn_projectile_fan(count: int) -> void:
	var path := "res://scenes/enemies/EnemyShot.tscn"
	if not ResourceLoader.exists(path):
		return
	var base := Vector2.LEFT if is_instance_valid(_player) and _player.global_position.x < global_position.x else Vector2.RIGHT
	for i in count:
		var ang := lerpf(-0.5, 0.5, float(i) / maxf(1, count - 1))
		var shot := ObjectPoolManager.acquire_into(path, get_tree().current_scene)
		if shot.has_method("launch"):
			shot.launch(global_position, base.rotated(ang))

# ---------------------------------------------------------------------------
#  Damage & defeat
# ---------------------------------------------------------------------------

func apply_hit(amount: int, _element: int, _source: Node) -> void:
	if _dead:
		return
	health = maxi(0, health - amount)
	EventBus.boss_health_changed.emit(health, max_health)
	EventBus.request_sfx.emit("enemy_hit")
	if sprite:
		var tw := create_tween()
		sprite.modulate = Color(1.6, 1.6, 1.6)
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.12)
	if health <= 0:
		_defeat()

func _defeat() -> void:
	_dead = true
	set_physics_process(false)
	EventBus.boss_defeated.emit(boss_name)
	EventBus.request_screen_shake.emit(16.0, 1.0)
	EventBus.request_music.emit("victory")
	EventBus.request_particles.emit("boss_explosion", global_position)
	await get_tree().create_timer(1.5).timeout
	queue_free()

func _find_player() -> Node2D:
	var arr := get_tree().get_nodes_in_group("player")
	return arr[0] if arr.size() > 0 else null
