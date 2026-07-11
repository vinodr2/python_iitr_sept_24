extends Area2D
class_name EnergyBall
## Player projectile ("magical energy ball"). One reusable scene covers every
## shot type; behaviour and appearance vary by `Constants.ShotType`.
##
## Pool-friendly: implements `pool_reset()` / `pool_sleep()` and returns itself
## to `ObjectPoolManager` when it expires or hits something, so combat never
## allocates during play.
##
## Element table (drives how enemies react — see Enemy.apply_hit):
##   NORMAL/TRIPLE/RAINBOW -> PHYSICAL/MAGIC   ICE -> freeze/slow
##   FIRE -> burn (dot)     LIGHTNING -> chain  HOMING -> tracks nearest enemy

const SPEED := Constants.PROJECTILE_SPEED
const HOMING_TURN := 6.0             ## radians/sec steering for homing shots

var direction := Vector2.RIGHT
var shot_type: int = Constants.ShotType.NORMAL
var element: int = Constants.DamageElement.MAGIC
var damage: int = 1
var owner_node: Node = null
var _life := 0.0
var _target: Node2D = null

@onready var sprite: Sprite2D = get_node_or_null("Sprite")

func _ready() -> void:
	# Player projectiles live on layer 4, hit enemies (layer 3) & world (1).
	collision_layer = 1 << 3
	collision_mask = (1 << 2) | (1 << 0) | (1 << 7)   # enemy, world, hazard
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	var tex := SpriteUtil.load_tex("res://assets/sprites/projectiles/energy_ball.svg")
	if tex and sprite:
		sprite.texture = tex

## Configure and fire. Called by the shooter right after acquiring from pool.
func launch(from: Vector2, dir: Vector2, type: int, shooter: Node) -> void:
	global_position = from
	direction = dir.normalized()
	shot_type = type
	owner_node = shooter
	_life = 0.0
	_target = null
	_configure_for_type()
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	_life += delta
	if _life >= Constants.PROJECTILE_LIFETIME:
		_expire()
		return
	if shot_type == Constants.ShotType.HOMING:
		_steer_toward_target(delta)
	global_position += direction * SPEED * delta

# ---------------------------------------------------------------------------
#  Type configuration
# ---------------------------------------------------------------------------

func _configure_for_type() -> void:
	var color := Color.WHITE
	damage = 1
	match shot_type:
		Constants.ShotType.ICE:
			element = Constants.DamageElement.ICE; color = Color(0.6, 0.85, 1.0)
		Constants.ShotType.FIRE:
			element = Constants.DamageElement.FIRE; color = Color(1.0, 0.55, 0.2); damage = 2
		Constants.ShotType.LIGHTNING:
			element = Constants.DamageElement.LIGHTNING; color = Color(1.0, 0.95, 0.4)
		Constants.ShotType.CHARGED:
			element = Constants.DamageElement.MAGIC; color = Color(0.8, 0.4, 1.0); damage = 3
		Constants.ShotType.RAINBOW:
			element = Constants.DamageElement.MAGIC; color = Color.from_hsv(randf(), 0.8, 1.0); damage = 2
		Constants.ShotType.HOMING:
			element = Constants.DamageElement.MAGIC; color = Color(0.5, 1.0, 0.7)
		_:
			element = Constants.DamageElement.PHYSICAL; color = Color(0.7, 0.9, 1.0)
	if sprite:
		sprite.modulate = color
		var s := 1.5 if shot_type == Constants.ShotType.CHARGED else 1.0
		sprite.scale = Vector2(s, s)

func _steer_toward_target(delta: float) -> void:
	if not is_instance_valid(_target):
		_target = _find_nearest_enemy()
	if is_instance_valid(_target):
		var desired := (_target.global_position - global_position).normalized()
		direction = direction.slerp(desired, clampf(HOMING_TURN * delta, 0.0, 1.0)).normalized()
		rotation = direction.angle()

func _find_nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_d := 1e9
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e):
			continue
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d; best = e
	return best

# ---------------------------------------------------------------------------
#  Collision
# ---------------------------------------------------------------------------

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("enemy") and body.has_method("apply_hit"):
		body.apply_hit(damage, element, self)
		_impact()
	elif body.is_in_group("world"):
		_impact()

func _on_area_entered(area: Node) -> void:
	if area.is_in_group("enemy") and area.has_method("apply_hit"):
		area.apply_hit(damage, element, self)
		_impact()

func _impact() -> void:
	EventBus.request_particles.emit("hit_spark", global_position)
	# Piercing shots (charged/rainbow) keep going; others stop.
	if shot_type != Constants.ShotType.CHARGED and shot_type != Constants.ShotType.RAINBOW:
		_expire()

func _expire() -> void:
	ObjectPoolManager.release(self)

# ---------------------------------------------------------------------------
#  Pool hooks
# ---------------------------------------------------------------------------

func pool_reset() -> void:
	_life = 0.0
	monitoring = true
	monitorable = true

func pool_sleep() -> void:
	monitoring = false
	monitorable = false
	direction = Vector2.RIGHT
