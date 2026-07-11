extends Area2D
class_name Powerup
## A power-up pickup. On contact it hands its effect to the player's
## PowerupEffects component, which applies timed buffs and reverts them on
## expiry. Effect parameters (duration, magnitude) are exported so the same
## scene serves every power-up type.

@export var type: int = Constants.PowerupType.SHIELD
@export var duration: float = 8.0
@export var magnitude: float = 1.0

var _taken := false

func _ready() -> void:
	collision_layer = 1 << 6
	collision_mask = 1 << 1
	body_entered.connect(_on_body)
	area_entered.connect(_on_body)
	add_to_group("powerup")
	var sprite := get_node_or_null("Sprite")
	var tex := SpriteUtil.load_tex("res://assets/sprites/powerups/%s.svg" % Constants.powerup_name(type))
	if tex and sprite is Sprite2D:
		(sprite as Sprite2D).texture = tex
		sprite.modulate = Color.WHITE

func _on_body(node: Node) -> void:
	if _taken or not node.is_in_group("player"):
		return
	_taken = true
	var fx: Node = node.get_node_or_null("PowerupEffects")
	if fx and fx.has_method("apply"):
		fx.apply(type, duration, magnitude)
	EventBus.powerup_activated.emit(type, duration)
	EventBus.request_sfx.emit("powerup")
	EventBus.request_particles.emit("powerup_burst", global_position)
	queue_free()
