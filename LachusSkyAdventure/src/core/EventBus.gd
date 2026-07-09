extends Node
## Global signal hub (the "event bus" pattern).
##
## Decouples systems: emitters and listeners never need direct references to
## each other, they just talk through `EventBus`. This keeps the HUD, audio,
## achievements and save systems independent of gameplay code — a core part
## of the clean, modular architecture.
##
## Convention: past-tense signal names describe things that *happened*.

# --- Player / combat ---------------------------------------------------------
signal player_spawned(player: Node)
signal player_hearts_changed(current: int, maximum: int)
signal player_energy_changed(current: float, maximum: float)
signal player_damaged(amount: int, source: Node)
signal player_died
signal player_state_changed(new_state: int)
signal shot_fired(shot_type: int)
signal shot_type_changed(shot_type: int)

# --- Enemies / bosses --------------------------------------------------------
signal enemy_defeated(enemy_type: int, position: Vector2)
signal boss_spawned(boss_name: String, max_health: int)
signal boss_health_changed(current: int, maximum: int)
signal boss_phase_changed(phase: int)
signal boss_defeated(boss_name: String)

# --- Collectibles / economy --------------------------------------------------
signal coins_changed(total: int)
signal collectible_gathered(type: int, amount: int, position: Vector2)
signal powerup_activated(type: int, duration: float)
signal powerup_expired(type: int)

# --- Progression -------------------------------------------------------------
signal xp_gained(amount: int)
signal player_level_up(new_level: int)
signal achievement_unlocked(id: String)
signal level_started(level_number: int)
signal level_completed(level_number: int, stats: Dictionary)
signal level_failed(level_number: int)

# --- Meta / flow -------------------------------------------------------------
signal screen_changed(screen: int)
signal request_scene_change(scene_path: String)
signal game_saved(slot: int)
signal game_loaded(slot: int)
signal settings_changed(key: String, value: Variant)

# --- Feedback (FX / audio hooks) --------------------------------------------
signal request_screen_shake(strength: float, duration: float)
signal request_sfx(sfx_name: String)
signal request_music(track_name: String)
signal request_particles(effect_name: String, position: Vector2)
