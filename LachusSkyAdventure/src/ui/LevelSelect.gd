extends Control
## Level select: a scrollable grid of 100 levels grouped by world, showing lock
## state and earned stars. Only unlocked levels are playable. Built entirely
## from ProgressManager data so it always reflects the current save.

func _ready() -> void:
	_build()

func _build() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.12, 0.3, 0.45)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)

	var back := Button.new(); back.text = "< Menu"; back.position = Vector2(20, 16)
	back.pressed.connect(GameManager.goto_main_menu)
	add_child(back)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(20, 70)
	scroll.custom_minimum_size = Vector2(1240, 630)
	scroll.size = Vector2(1240, 630)
	add_child(scroll)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)

	for world_idx in Constants.WORLDS.size():
		var first := world_idx * Constants.LEVELS_PER_WORLD + 1
		if first > Constants.TOTAL_LEVELS:
			break
		var header := Label.new()
		header.text = "World %d — %s" % [world_idx + 1, Constants.WORLDS[world_idx]["name"]]
		header.add_theme_font_size_override("font_size", 26)
		col.add_child(header)

		var grid := GridContainer.new()
		grid.columns = 10
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		col.add_child(grid)

		for i in Constants.LEVELS_PER_WORLD:
			var n := first + i
			if n > Constants.TOTAL_LEVELS:
				break
			grid.add_child(_level_button(n))

func _level_button(n: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(108, 72)
	var unlocked := ProgressManager.is_level_unlocked(n)
	var stars := ProgressManager.level_stars(n)
	var boss := " (Boss)" if Constants.is_boss_level(n) else ""
	if unlocked:
		b.text = "%d%s\n%s" % [n, boss, "★".repeat(stars) + "☆".repeat(3 - stars)]
		b.pressed.connect(_play_level.bind(n))
	else:
		b.text = "🔒\n%d" % n
		b.disabled = true
	return b

func _play_level(n: int) -> void:
	EventBus.request_sfx.emit("ui_click")
	GameManager.start_level(n)
