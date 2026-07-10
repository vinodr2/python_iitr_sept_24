extends Control
## First scene (set as main_scene). Warms up singletons, shows a short splash,
## grants the daily login bonus, then routes to the main menu. Keeping boot
## logic in one place makes cold-start behaviour easy to reason about.

func _ready() -> void:
	# Lock a stable frame pacing target for 60 FPS gameplay.
	Engine.max_fps = Constants.TARGET_FPS
	var label := get_node_or_null("Title")
	if label == null:
		# Programmatic fallback so the scene works even without authored nodes.
		label = Label.new()
		label.text = Constants.GAME_TITLE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.anchors_preset = Control.PRESET_FULL_RECT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(label)
	await get_tree().create_timer(1.2).timeout
	GameManager.goto_main_menu()
