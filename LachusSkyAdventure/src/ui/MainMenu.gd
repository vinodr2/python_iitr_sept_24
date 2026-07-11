extends Control
## Main menu. Builds an animated button column programmatically so it needs no
## authored layout, and grants the daily bonus on entry. Buttons route through
## GameManager, keeping navigation centralized.

const ITEMS := [
	"Play", "Continue", "Shop", "Collection", "Character",
	"Achievements", "Settings", "Credits",
]

func _ready() -> void:
	_build_ui()
	var reward := ProgressManager.claim_daily_if_available()
	if not reward.is_empty():
		_toast("Daily bonus! +%d coins (streak %d)" % [reward["coins"], reward["streak"]])

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.18, 0.42, 0.62)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)

	var title := Label.new()
	title.text = Constants.GAME_TITLE
	title.add_theme_font_size_override("font_size", 48)
	title.position = Vector2(80, 60)
	add_child(title)

	var box := VBoxContainer.new()
	box.position = Vector2(80, 180)
	box.add_theme_constant_override("separation", 12)
	add_child(box)

	for item in ITEMS:
		var b := Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(280, 52)
		b.pressed.connect(_on_pressed.bind(item))
		if item == "Continue" and not _has_any_save():
			b.disabled = true
		box.add_child(b)
		# Simple entrance animation.
		b.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.05 * box.get_child_count())
		tw.tween_property(b, "modulate:a", 1.0, 0.25)

func _has_any_save() -> bool:
	for slot in SaveManager.SLOT_COUNT:
		if SaveManager.has_save(slot):
			return true
	return false

func _on_pressed(item: String) -> void:
	EventBus.request_sfx.emit("ui_click")
	match item:
		"Play":
			if GameManager.continue_game(0):
				# Existing save — straight to level select.
				GameManager.goto_level_select()
			else:
				# Brand-new game — play the intro comic, then level select.
				GameManager.start_new_game(0)
				GameManager.play_story("intro", GameManager.SCENE_LEVEL_SELECT)
		"Continue":
			if GameManager.continue_game(0):
				GameManager.start_level(GameManager.current_level)
		"Settings":
			GameManager.change_screen(Constants.GameScreen.MAIN_MENU, "res://scenes/ui/Settings.tscn")
		"Shop":
			GameManager.change_screen(Constants.GameScreen.SHOP, "res://scenes/ui/Shop.tscn")
		"Achievements":
			GameManager.change_screen(Constants.GameScreen.ACHIEVEMENTS, "res://scenes/ui/Achievements.tscn")
		"Collection":
			GameManager.change_screen(Constants.GameScreen.COLLECTION, "res://scenes/ui/Collection.tscn")
		"Character":
			GameManager.change_screen(Constants.GameScreen.CHARACTER, "res://scenes/ui/Character.tscn")
		"Credits":
			GameManager.change_screen(Constants.GameScreen.CREDITS, "res://scenes/ui/Credits.tscn")

func _toast(msg: String) -> void:
	var l := Label.new()
	l.text = msg
	l.position = Vector2(80, 620)
	l.modulate = Color(1, 1, 0.6)
	add_child(l)
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
