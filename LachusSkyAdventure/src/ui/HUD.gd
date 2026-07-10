extends CanvasLayer
## In-game heads-up display: hearts, energy bar, coin counter, current shot,
## boss health bar, and an optional FPS counter. Purely a *listener* — it reads
## the EventBus and never reaches into gameplay nodes, so it stays decoupled.

var _hearts_label: Label
var _energy_bar: ProgressBar
var _coin_label: Label
var _shot_label: Label
var _boss_bar: ProgressBar
var _boss_label: Label
var _fps_label: Label

func _ready() -> void:
	_build()
	EventBus.player_hearts_changed.connect(_on_hearts)
	EventBus.player_energy_changed.connect(_on_energy)
	EventBus.coins_changed.connect(_on_coins)
	EventBus.shot_type_changed.connect(_on_shot)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_health_changed.connect(_on_boss_health)
	EventBus.boss_defeated.connect(_on_boss_defeated_hud)
	_on_coins(GameManager.current_save.get("economy", {}).get("coins", 0))

func _process(_delta: float) -> void:
	if _fps_label:
		_fps_label.visible = SettingsManager.get_value("show_fps")
		if _fps_label.visible:
			_fps_label.text = "FPS %d" % Engine.get_frames_per_second()

func _build() -> void:
	_hearts_label = _mk_label(Vector2(20, 16), 28)
	_coin_label = _mk_label(Vector2(20, 54), 24)
	_shot_label = _mk_label(Vector2(20, 88), 20)

	_energy_bar = ProgressBar.new()
	_energy_bar.position = Vector2(20, 120)
	_energy_bar.custom_minimum_size = Vector2(220, 18)
	_energy_bar.max_value = Constants.ENERGY_MAX
	_energy_bar.value = Constants.ENERGY_MAX
	_energy_bar.show_percentage = false
	add_child(_energy_bar)

	_boss_label = _mk_label(Vector2(400, 16), 22); _boss_label.visible = false
	_boss_bar = ProgressBar.new()
	_boss_bar.position = Vector2(400, 46)
	_boss_bar.custom_minimum_size = Vector2(480, 22)
	_boss_bar.show_percentage = false
	_boss_bar.visible = false
	add_child(_boss_bar)

	_fps_label = _mk_label(Vector2(1160, 16), 18)
	_fps_label.visible = false

	# Pause button (top-right).
	var pause_btn := Button.new()
	pause_btn.text = "II"
	pause_btn.position = Vector2(1210, 16)
	pause_btn.custom_minimum_size = Vector2(52, 52)
	pause_btn.pressed.connect(_toggle_pause)
	add_child(pause_btn)

func _mk_label(pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	add_child(l)
	return l

func _on_hearts(cur: int, maximum: int) -> void:
	_hearts_label.text = "%s%s" % ["♥".repeat(cur), "♡".repeat(maxi(0, maximum - cur))]

func _on_energy(cur: float, _max: float) -> void:
	_energy_bar.value = cur
	_energy_bar.modulate = Color(1, 0.6, 0.2) if cur < 20 else Color(0.4, 0.9, 1.0)

func _on_coins(total: int) -> void:
	_coin_label.text = "Coins: %d" % total

func _on_shot(shot: int) -> void:
	_shot_label.text = "Shot: %s" % Constants.shot_name(shot)

func _on_boss_spawned(boss_name: String, max_health: int) -> void:
	_boss_label.text = boss_name
	_boss_label.visible = true
	_boss_bar.max_value = max_health
	_boss_bar.value = max_health
	_boss_bar.visible = true

func _on_boss_health(cur: int, _max: int) -> void:
	_boss_bar.value = cur

func _on_boss_defeated_hud(_boss_name: String) -> void:
	_boss_bar.visible = false
	_boss_label.visible = false

func _toggle_pause() -> void:
	var existing := get_tree().current_scene.get_node_or_null("PauseMenu")
	if existing:
		return
	var pm := load("res://scenes/ui/PauseMenu.tscn")
	if pm:
		var node := pm.instantiate()
		node.name = "PauseMenu"
		get_tree().current_scene.add_child(node)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
