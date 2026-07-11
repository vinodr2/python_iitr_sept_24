extends Control
## Shown after clearing a level. Displays earned stars and offers Next / Retry /
## Level Select. On the final level it becomes the game's ending screen.

func _ready() -> void:
	var lvl := GameManager.current_level
	var stars := ProgressManager.level_stars(lvl)
	var final := lvl >= Constants.TOTAL_LEVELS

	var bg := ColorRect.new(); bg.color = Color(0.15, 0.45, 0.3)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)

	var v := VBoxContainer.new()
	v.position = Vector2(480, 200)
	v.add_theme_constant_override("separation", 16)
	add_child(v)

	var title := Label.new()
	title.text = "You saved Sky Valley!" if final else "Level %d Complete!" % lvl
	title.add_theme_font_size_override("font_size", 44)
	v.add_child(title)

	var star_lbl := Label.new()
	star_lbl.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	star_lbl.add_theme_font_size_override("font_size", 40)
	star_lbl.modulate = Color(1, 0.9, 0.3)
	v.add_child(star_lbl)

	if final:
		# Beat the game — play the finale comic, then roll credits.
		_btn(v, "See the Ending", func(): GameManager.play_story("finale", "res://scenes/ui/Credits.tscn"))
	else:
		_btn(v, "Next Level", GameManager.advance_to_next_level)
	_btn(v, "Retry", func(): GameManager.start_level(lvl))
	_btn(v, "Level Select", GameManager.goto_level_select)
	EventBus.request_sfx.emit("victory")

func _btn(parent: Node, text: String, cb: Callable) -> void:
	var b := Button.new(); b.text = text; b.custom_minimum_size = Vector2(240, 48)
	b.pressed.connect(cb)
	parent.add_child(b)
