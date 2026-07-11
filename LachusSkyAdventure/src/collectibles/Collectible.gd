extends Area2D
class_name Collectible
## Pickup for every collectible type (coins, stars, diamonds, magic fish,
## golden yarn, scrolls, hidden keys, treasure chests, pets). Type-specific
## value and behaviour come from the exported `type`. Supports the Magnet
## powerup by homing toward the player when magnetism is active.

@export var type: int = Constants.CollectibleType.COIN
@export var value: int = 1
@export var floaty := true           ## gentle bob animation

var _magnet_target: Node2D = null
var _base_y := 0.0
var _t := 0.0
var _collected := false

@onready var sprite: Node2D = get_node_or_null("Sprite")

func _ready() -> void:
	collision_layer = 1 << 5
	collision_mask = 1 << 1           # detect the player (layer 2)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_base_y = position.y
	add_to_group("collectible")
	# Apply the generated original art for this collectible type.
	var tex := SpriteUtil.load_tex("res://assets/sprites/collectibles/%s.svg" % Constants.collectible_name(type))
	if tex and sprite is Sprite2D:
		(sprite as Sprite2D).texture = tex
		sprite.modulate = Color.WHITE

func _physics_process(delta: float) -> void:
	if _collected:
		return
	_t += delta
	if _magnet_target and is_instance_valid(_magnet_target):
		global_position = global_position.move_toward(_magnet_target.global_position, 420.0 * delta)
	elif floaty and sprite:
		sprite.position.y = sin(_t * 3.0) * 4.0

## Called by the Magnet powerup to start attracting this pickup.
func attract_to(player: Node2D) -> void:
	_magnet_target = player

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_collect(body)

func _on_area_entered(area: Node) -> void:
	if area.is_in_group("player"):
		_collect(area)

func _collect(player: Node) -> void:
	if _collected:
		return
	_collected = true
	EventBus.collectible_gathered.emit(type, value, global_position)
	EventBus.request_sfx.emit(_sfx_for_type())
	EventBus.request_particles.emit("sparkle", global_position)
	# Special collectibles feed the collection screen.
	match type:
		Constants.CollectibleType.DIAMOND:
			ProgressManager.add_diamonds(value)
		Constants.CollectibleType.MAGIC_FISH:
			GameManager.current_save["collection"]["magic_fish"] += value
			GameManager.mark_dirty()
		Constants.CollectibleType.PET:
			_register_unique("pets")
		Constants.CollectibleType.ANCIENT_SCROLL:
			_register_unique("scrolls")
	_play_collect_tween()

func _register_unique(key: String) -> void:
	var col: Dictionary = GameManager.current_save.get("collection", {})
	var arr: Array = col.get(key, [])
	var id := name
	if id not in arr:
		arr.append(id)
		col[key] = arr
		GameManager.mark_dirty()

func _play_collect_tween() -> void:
	set_deferred("monitoring", false)
	if sprite:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(sprite, "scale", Vector2(1.6, 1.6), 0.15)
		tw.tween_property(sprite, "modulate:a", 0.0, 0.15)
		tw.chain().tween_callback(queue_free)
	else:
		queue_free()

func _sfx_for_type() -> String:
	match type:
		Constants.CollectibleType.COIN: return "coin"
		Constants.CollectibleType.DIAMOND, Constants.CollectibleType.STAR: return "gem"
		Constants.CollectibleType.TREASURE_CHEST: return "treasure"
		Constants.CollectibleType.PET: return "pet"
		_: return "pickup"
