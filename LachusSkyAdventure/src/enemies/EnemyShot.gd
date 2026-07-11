extends Area2D
class_name EnemyShot
## Enemy/boss projectile. Pool-friendly; damages the player on contact and is
## destroyed by the world or on expiry. Kept deliberately simple — enemy shots
## fly straight; variety comes from how bosses fan/aim them.

const SPEED := 300.0
const LIFETIME := 3.0

var direction := Vector2.LEFT
var damage := 1
var _life := 0.0

func _ready() -> void:
	collision_layer = 1 << 4          # enemy_projectile
	collision_mask = (1 << 1) | (1 << 0)   # player + world
	body_entered.connect(_on_body)
	area_entered.connect(_on_body)
	var sprite := get_node_or_null("Sprite")
	var tex := SpriteUtil.load_tex("res://assets/sprites/projectiles/enemy_shot.svg")
	if tex and sprite is Sprite2D:
		(sprite as Sprite2D).texture = tex

func launch(from: Vector2, dir: Vector2) -> void:
	global_position = from
	direction = dir.normalized()
	_life = 0.0
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	_life += delta
	if _life >= LIFETIME:
		_expire(); return
	global_position += direction * SPEED * delta

func _on_body(node: Node) -> void:
	if node.is_in_group("player") and node.has_method("take_damage"):
		node.take_damage(damage, self)
		_expire()
	elif node.is_in_group("world"):
		_expire()

func _expire() -> void:
	ObjectPoolManager.release(self)

func pool_reset() -> void:
	_life = 0.0; monitoring = true; monitorable = true

func pool_sleep() -> void:
	monitoring = false; monitorable = false
