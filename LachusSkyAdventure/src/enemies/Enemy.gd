extends CharacterBody2D
class_name Enemy
## Data-driven enemy. A single controller expresses all twelve enemy types by
## reading a config dictionary (from data/enemies.json) that selects a movement
## `behavior`, stats, and elemental weaknesses/resistances. This keeps one well-
## tested code path instead of twelve near-duplicate scripts, while still giving
## every enemy distinct movement, attacks and reactions.
##
## Behaviors: "walker" (patrols ledges), "flyer" (sine-wave hover), "jumper"
## (hops toward player), "chaser" (ground pursuit), "shooter" (ranged), and
## "drifter" (slow float, e.g. ghosts). Bosses extend this via Boss.gd.

@export var enemy_type: int = Constants.EnemyType.CROW
@export var config_id: String = "crow"

var max_health := 3
var health := 3
var move_speed := 60.0
var contact_damage := 1
var behavior := "walker"
var weaknesses: Array = []          ## DamageElement ints taking +damage
var resistances: Array = []         ## DamageElement ints taking -damage
var score_xp := Constants.XP_PER_ENEMY

var _player: Node2D = null
var _dir := -1
var _time := 0.0
var _home := Vector2.ZERO
var _frozen := 0.0                   ## slow/freeze remaining (from ICE)
var _burn := 0.0                     ## fire DoT remaining
var _burn_tick := 0.0
var _shoot_timer := 0.0
var _dead := false

@onready var sprite: AnimatedSprite2D = get_node_or_null("Sprite")

func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 1 << 2
	collision_mask = (1 << 0)        # collide with world only for movement
	_home = global_position
	_apply_config(EnemyDB.get_config(config_id))
	# Apply the generated original art for this enemy id.
	SpriteUtil.apply_art(sprite, "res://assets/sprites/enemies/%s.svg" % config_id,
		PackedStringArray(["idle", "run", "fly", "jump", "die"]))
	_player = _find_player()
	_play("idle")

func _apply_config(cfg: Dictionary) -> void:
	if cfg.is_empty():
		return
	enemy_type = cfg.get("type", enemy_type)
	max_health = int(cfg.get("health", max_health))
	health = max_health
	move_speed = float(cfg.get("speed", move_speed))
	contact_damage = int(cfg.get("damage", contact_damage))
	behavior = cfg.get("behavior", behavior)
	weaknesses = cfg.get("weaknesses", [])
	resistances = cfg.get("resistances", [])
	score_xp = int(cfg.get("xp", score_xp))

func _physics_process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	# Lazily (re)acquire the player so spawn order and respawns never matter.
	if not is_instance_valid(_player):
		_player = _find_player()
	_process_status_effects(delta)
	var speed_scale := 0.4 if _frozen > 0.0 else 1.0

	match behavior:
		"flyer":    _behave_flyer(delta, speed_scale)
		"jumper":   _behave_jumper(delta, speed_scale)
		"chaser":   _behave_chaser(delta, speed_scale)
		"shooter":  _behave_shooter(delta, speed_scale)
		"drifter":  _behave_drifter(delta, speed_scale)
		_:          _behave_walker(delta, speed_scale)

	move_and_slide()
	_check_contact_damage()
	if sprite:
		sprite.flip_h = _dir > 0

# ---------------------------------------------------------------------------
#  Movement behaviors
# ---------------------------------------------------------------------------

func _behave_walker(delta: float, scale: float) -> void:
	velocity.y += Constants.GRAVITY * delta
	velocity.x = _dir * move_speed * scale
	# Turn around at walls or ledges.
	if is_on_wall():
		_dir *= -1
	_play("run")

func _behave_flyer(_delta: float, scale: float) -> void:
	# Sine-wave hover that also tracks the player's horizontal position.
	var tx: float = _player.global_position.x if is_instance_valid(_player) else _home.x
	_dir = signi(int(tx - global_position.x))
	velocity.x = _dir * move_speed * 0.6 * scale
	velocity.y = sin(_time * 3.0) * move_speed * 0.7 * scale
	_play("fly")

func _behave_jumper(delta: float, scale: float) -> void:
	velocity.y += Constants.GRAVITY * delta
	if is_on_floor():
		if is_instance_valid(_player):
			_dir = signi(int(_player.global_position.x - global_position.x))
		velocity.x = _dir * move_speed * scale
		if fmod(_time, 1.2) < delta:            # hop periodically
			velocity.y = -420.0
	_play("jump")

func _behave_chaser(delta: float, scale: float) -> void:
	velocity.y += Constants.GRAVITY * delta
	if is_instance_valid(_player):
		_dir = signi(int(_player.global_position.x - global_position.x))
	velocity.x = _dir * move_speed * 1.3 * scale
	_play("run")

func _behave_shooter(delta: float, scale: float) -> void:
	velocity.y += Constants.GRAVITY * delta
	velocity.x = move_toward(velocity.x, 0.0, 400 * delta)
	_shoot_timer -= delta
	if _shoot_timer <= 0.0 and is_instance_valid(_player) and _frozen <= 0.0:
		_shoot_timer = 2.0
		_fire_at_player()
	_play("idle")

func _behave_drifter(_delta: float, scale: float) -> void:
	# Ghost-like: ignores gravity, floats toward the player slowly.
	if is_instance_valid(_player):
		var to := (_player.global_position - global_position).normalized()
		velocity = to * move_speed * 0.7 * scale
		_dir = signi(int(to.x))
	_play("fly")

func _fire_at_player() -> void:
	# Lightweight enemy projectile via the pool (scene created in assets phase).
	var path := "res://scenes/enemies/EnemyShot.tscn"
	if not ResourceLoader.exists(path):
		return
	var shot := ObjectPoolManager.acquire_into(path, get_tree().current_scene)
	if shot.has_method("launch"):
		var dir := (_player.global_position - global_position).normalized()
		shot.launch(global_position, dir)

# ---------------------------------------------------------------------------
#  Combat: taking hits, elemental reactions, death
# ---------------------------------------------------------------------------

## Called by player projectiles. `element` is a Constants.DamageElement.
func apply_hit(amount: int, element: int, _source: Node) -> void:
	if _dead:
		return
	var dmg := amount
	if element in weaknesses:
		dmg = int(round(amount * 1.75))     # super effective
		EventBus.request_particles.emit("crit", global_position)
	elif element in resistances:
		dmg = maxi(0, int(amount * 0.5))     # resisted

	# Elemental side-effects give each enemy a distinct on-hit reaction.
	match element:
		Constants.DamageElement.ICE:
			_frozen = 2.0
			_tint(Color(0.7, 0.85, 1.0))
		Constants.DamageElement.FIRE:
			_burn = 2.5
		Constants.DamageElement.LIGHTNING:
			_chain_to_neighbors(amount)

	health -= dmg
	EventBus.request_sfx.emit("enemy_hit")
	_flash()
	if health <= 0:
		_die()

func _process_status_effects(delta: float) -> void:
	if _frozen > 0.0:
		_frozen -= delta
		if _frozen <= 0.0 and sprite:
			sprite.modulate = Color.WHITE
	if _burn > 0.0:
		_burn -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			health -= 1
			EventBus.request_particles.emit("burn", global_position)
			if health <= 0:
				_die()

func _chain_to_neighbors(amount: int) -> void:
	# Lightning arcs to up to two nearby enemies for reduced damage.
	var hit := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e == self or not is_instance_valid(e):
			continue
		if global_position.distance_to(e.global_position) < 140.0 and e.has_method("apply_hit"):
			e.apply_hit(maxi(1, amount - 1), Constants.DamageElement.PHYSICAL, self)
			EventBus.request_particles.emit("lightning_arc", e.global_position)
			hit += 1
			if hit >= 2:
				break

func _die() -> void:
	if _dead:
		return
	_dead = true
	EventBus.enemy_defeated.emit(enemy_type, global_position)
	EventBus.request_particles.emit("enemy_poof", global_position)
	EventBus.request_sfx.emit("enemy_defeat")
	_play("die")
	set_physics_process(false)
	# Small chance to drop a coin handled by the level's loot table via signal.
	await get_tree().create_timer(0.35).timeout
	queue_free()

func _check_contact_damage() -> void:
	if not is_instance_valid(_player):
		return
	if global_position.distance_to(_player.global_position) < 34.0 and _player.has_method("take_damage"):
		_player.take_damage(contact_damage, self)

# ---------------------------------------------------------------------------
#  Helpers
# ---------------------------------------------------------------------------

func _find_player() -> Node2D:
	var arr := get_tree().get_nodes_in_group("player")
	return arr[0] if arr.size() > 0 else null

func _play(anim: String) -> void:
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		if sprite.animation != anim:
			sprite.play(anim)

func _flash() -> void:
	if sprite:
		var tw := create_tween()
		sprite.modulate = Color(1.5, 1.5, 1.5)
		tw.tween_property(sprite, "modulate", Color.WHITE if _frozen <= 0 else Color(0.7,0.85,1.0), 0.12)

func _tint(c: Color) -> void:
	if sprite:
		sprite.modulate = c
