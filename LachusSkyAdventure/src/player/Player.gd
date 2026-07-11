extends CharacterBody2D
class_name Player
## Lachu — the player character. A single, highly-tuned controller that owns
## movement, the wing/energy system, and shooting. Responsiveness is the top
## priority, so it implements the tricks players *feel* even if they can't
## name them: coyote time, jump buffering, variable jump height, and instant
## dash cancels.
##
## State is tracked with `Constants.PlayerState` and broadcast via the EventBus
## so the animation, HUD and audio layers react without polling this node.
##
## Expected child nodes (see scenes/player/Player.tscn):
##   AnimatedSprite2D  "Sprite"
##   CollisionShape2D  "Collision"
##   Node2D            "Muzzle"      (projectile spawn point)
##   Marker2D          "GroundRay"   (optional, for ledge fx)

signal died

@export var max_hearts: int = Constants.PLAYER_MAX_HEARTS

# --- movement state ---
var state: int = Constants.PlayerState.IDLE
var facing: int = 1                 ## 1 = right, -1 = left
var hearts: int = Constants.PLAYER_MAX_HEARTS
var energy: float = Constants.ENERGY_MAX
var invulnerable: bool = false

# --- ability flags (modified by powerups / wing upgrades) ---
var can_double_jump: bool = true
var can_fly: bool = true
var can_dash: bool = true
var can_slow_fall: bool = true
var speed_multiplier: float = 1.0
var invincible: bool = false        ## from Invincibility powerup
var shielded: bool = false          ## from Shield powerup (absorbs one hit)

# --- internal timers ---
var _coyote := 0.0
var _jump_buffer := 0.0
var _dash_timer := 0.0
var _dash_cooldown := 0.0
var _shoot_cooldown := 0.0
var _energy_regen_delay := 0.0
var _invuln_timer := 0.0
var _used_double_jump := false
var _current_shot: int = Constants.ShotType.NORMAL

@onready var sprite: AnimatedSprite2D = get_node_or_null("Sprite")
@onready var muzzle: Node2D = get_node_or_null("Muzzle")

const PROJECTILE_SCENE := "res://scenes/projectiles/EnergyBall.tscn"

func _ready() -> void:
	hearts = max_hearts
	energy = Constants.ENERGY_MAX
	# Player occupies the "player" physics layer and only physically collides
	# with the solid world; enemies/hazards/pickups are Area2Ds that detect the
	# player via their own masks (see layer_names in project.godot).
	collision_layer = 1 << 1
	collision_mask = 1 << 0
	add_to_group("player")
	# Apply the generated original art (falls back to the scene's placeholder
	# frames if the SVG is absent).
	SpriteUtil.apply_art(sprite, "res://assets/sprites/characters/lachu.svg",
		PackedStringArray(["idle", "run", "jump", "double_jump", "fall", "fly",
			"hover", "dash", "slow_fall", "hurt", "celebrate"]))
	# Pre-warm the projectile pool so the first shot never hitches.
	ObjectPoolManager.prewarm(PROJECTILE_SCENE, 24)
	EventBus.player_spawned.emit(self)
	EventBus.player_hearts_changed.emit(hearts, max_hearts)
	EventBus.player_energy_changed.emit(energy, Constants.ENERGY_MAX)

func _physics_process(delta: float) -> void:
	if state == Constants.PlayerState.DEAD:
		return
	_tick_timers(delta)

	var input_dir := Input.get_axis("move_left", "move_right")
	var flying := can_fly and Input.is_action_pressed("fly") and energy > 0.0

	if flying:
		_process_flight(delta, input_dir)
	else:
		_process_ground_air(delta, input_dir)

	_process_shooting()
	_regen_energy(delta, flying)
	move_and_slide()
	_update_facing(input_dir)
	_update_state(flying, input_dir)

# ---------------------------------------------------------------------------
#  Ground & air movement (walk, run, jump, double jump, dash, slow fall)
# ---------------------------------------------------------------------------

func _process_ground_air(delta: float, input_dir: float) -> void:
	var on_floor := is_on_floor()
	if on_floor:
		_coyote = Constants.COYOTE_TIME
		_used_double_jump = false

	# Horizontal acceleration with distinct ground/air feel.
	var target := input_dir * Constants.RUN_SPEED * speed_multiplier
	var accel := Constants.RUN_ACCEL if on_floor else Constants.AIR_ACCEL
	if input_dir == 0.0 and on_floor:
		velocity.x = move_toward(velocity.x, 0.0, Constants.RUN_FRICTION * delta)
	else:
		velocity.x = move_toward(velocity.x, target, accel * delta)

	# Dash overrides normal control for its short duration.
	if _dash_timer > 0.0:
		velocity.x = facing * Constants.DASH_SPEED
		velocity.y = 0.0
		return

	# Gravity — capped, with optional Slow Fall.
	if not on_floor:
		var max_fall := Constants.MAX_FALL_SPEED
		if can_slow_fall and Input.is_action_pressed("move_down") == false and Input.is_action_pressed("fly") == false and velocity.y > 0 and Input.is_action_pressed("jump"):
			max_fall = Constants.SLOW_FALL_SPEED   # hold jump at apex to glide
		velocity.y = minf(velocity.y + Constants.GRAVITY * delta, max_fall)

	# Jump (with coyote time + input buffering for responsiveness).
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = Constants.JUMP_BUFFER
	if _jump_buffer > 0.0:
		if _coyote > 0.0:
			_do_jump(Constants.JUMP_VELOCITY)
		elif can_double_jump and not _used_double_jump:
			_used_double_jump = true
			_do_jump(Constants.DOUBLE_JUMP_VELOCITY)
			_set_state(Constants.PlayerState.DOUBLE_JUMP)
			EventBus.request_particles.emit("double_jump", global_position)

	# Variable jump height: releasing jump early cuts the rise.
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.45

	# Dash (costs energy, has cooldown).
	if can_dash and Input.is_action_just_pressed("dash") and _dash_cooldown <= 0.0 and energy >= Constants.ENERGY_DASH_COST:
		_start_dash()

func _do_jump(power: float) -> void:
	velocity.y = power
	_jump_buffer = 0.0
	_coyote = 0.0
	EventBus.request_sfx.emit("jump")

func _start_dash() -> void:
	_dash_timer = Constants.DASH_TIME
	_dash_cooldown = Constants.DASH_COOLDOWN
	energy = maxf(0.0, energy - Constants.ENERGY_DASH_COST)
	_energy_regen_delay = Constants.ENERGY_REGEN_DELAY
	_set_state(Constants.PlayerState.DASH)
	invulnerable = true            # brief i-frames during the dash
	EventBus.request_sfx.emit("dash")
	EventBus.request_particles.emit("dash_trail", global_position)
	EventBus.player_energy_changed.emit(energy, Constants.ENERGY_MAX)

# ---------------------------------------------------------------------------
#  Flight (hover / climb / dive) — consumes energy continuously
# ---------------------------------------------------------------------------

func _process_flight(delta: float, input_dir: float) -> void:
	energy = maxf(0.0, energy - Constants.ENERGY_FLY_DRAIN * delta)
	_energy_regen_delay = Constants.ENERGY_REGEN_DELAY
	EventBus.player_energy_changed.emit(energy, Constants.ENERGY_MAX)

	# Horizontal control is fully responsive in the air while flying.
	var target := input_dir * Constants.RUN_SPEED * 1.1 * speed_multiplier
	velocity.x = move_toward(velocity.x, target, Constants.AIR_ACCEL * 1.4 * delta)

	# Vertical: up climbs, down dives, neutral gently hovers.
	var vy_input := Input.get_axis("move_up", "move_down")
	if vy_input < 0.0:
		velocity.y = move_toward(velocity.y, Constants.FLY_MAX_UP, -Constants.FLY_LIFT * 2.0 * delta)
	elif vy_input > 0.0:
		velocity.y = move_toward(velocity.y, Constants.FLY_MAX_DOWN, Constants.GRAVITY * delta)
	else:
		# Hover: damp toward zero so Lachu floats in place.
		velocity.y = lerpf(velocity.y, 0.0, 1.0 - Constants.HOVER_DAMPING)

	if energy <= 0.0:
		EventBus.request_sfx.emit("energy_empty")

# ---------------------------------------------------------------------------
#  Shooting
# ---------------------------------------------------------------------------

func _process_shooting() -> void:
	if _shoot_cooldown > 0.0:
		return
	if Input.is_action_pressed("shoot"):
		_fire()

func _fire() -> void:
	_shoot_cooldown = Constants.SHOOT_COOLDOWN
	var origin := muzzle.global_position if muzzle else global_position
	var dirs := _shot_directions(_current_shot)
	var scene := get_tree().current_scene
	for d in dirs:
		# Pull a projectile from the pool straight into the active level; it
		# returns itself to the pool on expiry.
		var ball := ObjectPoolManager.acquire_into(PROJECTILE_SCENE, scene)
		if ball.has_method("launch"):
			ball.launch(origin, d, _current_shot, self)
	EventBus.shot_fired.emit(_current_shot)
	EventBus.request_sfx.emit("shoot")

## Returns the set of unit directions for a given shot type (triple spreads, etc.)
func _shot_directions(shot: int) -> Array[Vector2]:
	var fwd := Vector2(facing, 0)
	match shot:
		Constants.ShotType.TRIPLE:
			return [fwd.rotated(-0.18), fwd, fwd.rotated(0.18)]
		Constants.ShotType.RAINBOW:
			return [fwd.rotated(-0.28), fwd.rotated(-0.14), fwd, fwd.rotated(0.14), fwd.rotated(0.28)]
		_:
			return [fwd]

func set_shot_type(shot: int) -> void:
	_current_shot = shot
	EventBus.shot_type_changed.emit(shot)

# ---------------------------------------------------------------------------
#  Damage & death
# ---------------------------------------------------------------------------

func take_damage(amount: int, source: Node = null) -> void:
	if invulnerable or invincible or state == Constants.PlayerState.DEAD:
		return
	if shielded:
		shielded = false
		EventBus.powerup_expired.emit(Constants.PowerupType.SHIELD)
		_begin_invuln()
		EventBus.request_sfx.emit("shield_break")
		return
	hearts = maxi(0, hearts - amount)
	EventBus.player_damaged.emit(amount, source)
	EventBus.player_hearts_changed.emit(hearts, max_hearts)
	EventBus.request_screen_shake.emit(6.0, 0.25)
	EventBus.request_sfx.emit("player_hit")
	if hearts <= 0:
		_die()
	else:
		_begin_invuln()
		_set_state(Constants.PlayerState.HURT)

func heal(amount: int) -> void:
	hearts = mini(max_hearts, hearts + amount)
	EventBus.player_hearts_changed.emit(hearts, max_hearts)

func _begin_invuln() -> void:
	invulnerable = true
	_invuln_timer = Constants.PLAYER_INVULN_TIME

func _die() -> void:
	_set_state(Constants.PlayerState.DEAD)
	velocity = Vector2.zero
	EventBus.player_died.emit()
	EventBus.request_sfx.emit("player_die")
	died.emit()
	# Give the death animation a beat before the Level scene handles failure.
	await get_tree().create_timer(1.1).timeout
	GameManager.fail_level()

# ---------------------------------------------------------------------------
#  Timers, energy regen, facing, state/animation
# ---------------------------------------------------------------------------

func _tick_timers(delta: float) -> void:
	_coyote = maxf(0.0, _coyote - delta)
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_shoot_cooldown = maxf(0.0, _shoot_cooldown - delta)
	_energy_regen_delay = maxf(0.0, _energy_regen_delay - delta)
	if _dash_timer > 0.0:
		_dash_timer -= delta
		if _dash_timer <= 0.0 and not (invincible or _invuln_timer > 0.0):
			invulnerable = false
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
		if sprite:
			sprite.modulate.a = 0.4 if int(_invuln_timer * 20) % 2 == 0 else 1.0
		if _invuln_timer <= 0.0:
			invulnerable = false
			if sprite:
				sprite.modulate.a = 1.0

func _regen_energy(delta: float, flying: bool) -> void:
	if flying or _energy_regen_delay > 0.0 or energy >= Constants.ENERGY_MAX:
		return
	energy = minf(Constants.ENERGY_MAX, energy + Constants.ENERGY_REGEN * delta)
	EventBus.player_energy_changed.emit(energy, Constants.ENERGY_MAX)

func _update_facing(input_dir: float) -> void:
	if input_dir != 0.0:
		facing = signi(int(input_dir))
	if sprite:
		sprite.flip_h = facing < 0

func _update_state(flying: bool, input_dir: float) -> void:
	if state == Constants.PlayerState.DEAD or state == Constants.PlayerState.HURT and _invuln_timer > 0.9:
		return
	var new_state := state
	if flying:
		new_state = Constants.PlayerState.HOVER if absf(velocity.y) < 20.0 else Constants.PlayerState.FLY
	elif _dash_timer > 0.0:
		new_state = Constants.PlayerState.DASH
	elif not is_on_floor():
		if velocity.y < 0.0:
			new_state = Constants.PlayerState.DOUBLE_JUMP if _used_double_jump else Constants.PlayerState.JUMP
		else:
			new_state = Constants.PlayerState.SLOW_FALL if (can_slow_fall and Input.is_action_pressed("jump")) else Constants.PlayerState.FALL
	else:
		new_state = Constants.PlayerState.RUN if absf(input_dir) > 0.05 else Constants.PlayerState.IDLE
	_set_state(new_state)

func _set_state(new_state: int) -> void:
	if new_state == state:
		return
	state = new_state
	EventBus.player_state_changed.emit(state)
	_play_animation_for_state()

func _play_animation_for_state() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim := {
		Constants.PlayerState.IDLE: "idle",
		Constants.PlayerState.RUN: "run",
		Constants.PlayerState.JUMP: "jump",
		Constants.PlayerState.DOUBLE_JUMP: "double_jump",
		Constants.PlayerState.FALL: "fall",
		Constants.PlayerState.FLY: "fly",
		Constants.PlayerState.HOVER: "hover",
		Constants.PlayerState.DASH: "dash",
		Constants.PlayerState.SLOW_FALL: "slow_fall",
		Constants.PlayerState.HURT: "hurt",
		Constants.PlayerState.DEAD: "hurt",
		Constants.PlayerState.CELEBRATE: "celebrate",
	}.get(state, "idle")
	if sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
