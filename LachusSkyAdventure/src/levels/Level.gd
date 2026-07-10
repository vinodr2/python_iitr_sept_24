extends Node2D
class_name Level
## Runtime level host. Reads the level data for `GameManager.current_level`,
## builds the world (platforms, hazards, entities, collectibles, goal), tracks
## completion stats, and reports the result back to GameManager.
##
## All geometry is generated from data at load time using simple primitives
## (StaticBody2D + colored polygons) so the game is fully playable with the
## placeholder art in this repository; swapping in a real TileSet later only
## touches `_build_platform`.

const EnemyScene := "res://scenes/enemies/Enemy.tscn"
const BossScene := "res://scenes/bosses/Boss.tscn"
const CollectibleScene := "res://scenes/collectibles/Collectible.tscn"
const PowerupScene := "res://scenes/powerups/Powerup.tscn"
const PlayerScene := "res://scenes/player/Player.tscn"

var data: Dictionary = {}
var _player: Player
var _time := 0.0
var _coins_collected := 0
var _took_damage := false
var _finished := false
var _entities: Node2D
var _world_root: Node2D

@onready var camera_holder: Node2D = get_node_or_null("CameraHolder")

func _ready() -> void:
	data = LevelLoader.load_level(GameManager.current_level)
	_world_root = Node2D.new(); _world_root.name = "World"; add_child(_world_root)
	_entities = Node2D.new(); _entities.name = "Entities"; add_child(_entities)
	_apply_theme()
	_build_geometry()
	# Spawn the player first so enemies/bosses can find it on _ready.
	_spawn_player()
	_spawn_entities()
	_build_goal()
	_connect_signals()
	set_process(true)

func _process(delta: float) -> void:
	if not _finished:
		_time += delta

func _apply_theme() -> void:
	var world: Dictionary = Constants.world_for_level(int(data.get("number", 1)))
	RenderingServer.set_default_clear_color(world["tint"].darkened(0.15))
	# A parallax-friendly background band.
	var bg := ColorRect.new()
	bg.color = world["tint"].lightened(0.1)
	bg.size = Vector2(data["width"] + 400, data["height"] + 400)
	bg.position = Vector2(-200, -200)
	bg.z_index = -100
	_world_root.add_child(bg)

# ---------------------------------------------------------------------------
#  Geometry
# ---------------------------------------------------------------------------

func _build_geometry() -> void:
	for p in data.get("platforms", []):
		_build_platform(Rect2(p[0], p[1], p[2], p[3]), false)
	for h in data.get("hazards", []):
		_build_platform(Rect2(h[0], h[1], h[2], h[3]), true)

func _build_platform(rect: Rect2, is_hazard: bool) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	body.collision_layer = (1 << 7) if is_hazard else (1 << 0)   # hazard : world
	body.add_to_group("hazard" if is_hazard else "world")
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new(); rs.size = rect.size
	shape.shape = rs
	body.add_child(shape)
	var vis := ColorRect.new()
	vis.size = rect.size
	vis.position = -rect.size * 0.5
	vis.color = Color(0.85, 0.35, 0.25) if is_hazard else Color(0.35, 0.28, 0.22)
	body.add_child(vis)
	if is_hazard:
		# Hazards damage the player on contact via an Area2D overlay.
		var area := Area2D.new()
		area.collision_layer = 1 << 7
		area.collision_mask = 1 << 1
		var acs := CollisionShape2D.new(); acs.shape = rs.duplicate()
		area.add_child(acs)
		area.body_entered.connect(_on_hazard_body)
		body.add_child(area)
	_world_root.add_child(body)

## Damages anything with a health interface that touches a hazard.
func _on_hazard_body(n: Node) -> void:
	if n.has_method("take_damage"):
		n.take_damage(1, self)

# ---------------------------------------------------------------------------
#  Entities
# ---------------------------------------------------------------------------

func _spawn_entities() -> void:
	if data.has("boss") and String(data["boss"]) != "":
		_spawn_boss(String(data["boss"]))
	for e in data.get("enemies", []):
		_spawn_enemy(e)
	for c in data.get("collectibles", []):
		_spawn_collectible(c)
	for pu in data.get("powerups", []):
		_spawn_powerup(pu)

func _spawn_enemy(e: Dictionary) -> void:
	if not ResourceLoader.exists(EnemyScene):
		return
	var node: Enemy = load(EnemyScene).instantiate()
	node.config_id = String(e.get("id", "crow"))
	node.position = Vector2(e.get("x", 0), e.get("y", 0))
	_entities.add_child(node)

func _spawn_boss(boss_id: String) -> void:
	if not ResourceLoader.exists(BossScene):
		return
	var node: Boss = load(BossScene).instantiate()
	node.boss_id = boss_id
	node.position = Vector2(data["width"] - 400, data["height"] * 0.4)
	_entities.add_child(node)

func _spawn_collectible(c: Dictionary) -> void:
	if not ResourceLoader.exists(CollectibleScene):
		return
	var node: Collectible = load(CollectibleScene).instantiate()
	node.type = Constants.collectible_from_name(String(c.get("type", "COIN")))
	node.value = int(c.get("value", 1))
	node.position = Vector2(c.get("x", 0), c.get("y", 0))
	_entities.add_child(node)

func _spawn_powerup(p: Dictionary) -> void:
	if not ResourceLoader.exists(PowerupScene):
		return
	var node: Powerup = load(PowerupScene).instantiate()
	node.type = Constants.powerup_from_name(String(p.get("type", "SHIELD")))
	node.duration = float(p.get("duration", 8.0))
	node.position = Vector2(p.get("x", 0), p.get("y", 0))
	_entities.add_child(node)

func _spawn_player() -> void:
	if not ResourceLoader.exists(PlayerScene):
		return
	_player = load(PlayerScene).instantiate()
	var s: Array = data.get("player_spawn", [120, 400])
	_player.position = Vector2(s[0], s[1])
	add_child(_player)
	_attach_camera_to_player()

func _attach_camera_to_player() -> void:
	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	cam.limit_left = 0
	cam.limit_top = -400
	cam.limit_right = int(data["width"])
	cam.limit_bottom = int(data["height"]) + 200
	# Attach the trauma-based shake behaviour (CameraShake extends Camera2D).
	cam.set_script(load("res://src/effects/CameraShake.gd"))
	_player.add_child(cam)
	cam.make_current()

# ---------------------------------------------------------------------------
#  Goal & completion
# ---------------------------------------------------------------------------

func _build_goal() -> void:
	var goal := Area2D.new()
	goal.name = "Goal"
	var g: Array = data.get("goal", [data["width"] - 120, 400])
	goal.position = Vector2(g[0], g[1])
	goal.collision_layer = 1 << 8
	goal.collision_mask = 1 << 1
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new(); rs.size = Vector2(64, 200)
	cs.shape = rs
	goal.add_child(cs)
	var flag := ColorRect.new()
	flag.size = Vector2(20, 200); flag.position = Vector2(-10, -100)
	flag.color = Color(1.0, 0.85, 0.2)
	goal.add_child(flag)
	goal.body_entered.connect(_on_goal_reached)
	_world_root.add_child(goal)

func _connect_signals() -> void:
	EventBus.collectible_gathered.connect(_on_collectible)
	EventBus.player_damaged.connect(func(_a, _s): _took_damage = true)
	EventBus.boss_defeated.connect(_on_boss_defeated)

func _on_collectible(type: int, amount: int, _pos: Vector2) -> void:
	if type == Constants.CollectibleType.COIN:
		_coins_collected += amount

func _on_boss_defeated(_name: String) -> void:
	# Clearing a boss opens the goal automatically.
	await get_tree().create_timer(1.6).timeout
	if not _finished and is_instance_valid(_player):
		_complete()

func _on_goal_reached(body: Node) -> void:
	if body.is_in_group("player"):
		# Boss levels require the boss to be defeated first.
		if data.has("boss") and get_tree().get_nodes_in_group("boss").size() > 0:
			return
		_complete()

func _complete() -> void:
	if _finished:
		return
	_finished = true
	if _player:
		_player.set_physics_process(false)
	var stars := _compute_stars()
	EventBus.request_sfx.emit("level_clear")
	GameManager.complete_level(stars, _time)

## Star rating: 1 for finishing, +1 for beating par time, +1 for no damage.
func _compute_stars() -> int:
	var stars := 1
	if _time <= float(data.get("par_time", 90)):
		stars += 1
	if not _took_damage:
		stars += 1
	return clampi(stars, 1, 3)
