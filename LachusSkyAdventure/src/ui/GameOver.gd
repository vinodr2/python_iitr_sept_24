extends Control
## Game-over screen (out of lives). Offers Retry (from the current level) or a
## return to the main menu. Rewarded-ad "continue" hooks are stubbed for the
## future monetization layer (see docs/ARCHITECTURE.md).

func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.3, 0.12, 0.16)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)

	var v := VBoxContainer.new()
	v.position = Vector2(500, 220)
	v.add_theme_constant_override("separation", 16)
	add_child(v)

	var title := Label.new()
	title.text = "Game Over"
	title.add_theme_font_size_override("font_size", 48)
	v.add_child(title)

	_btn(v, "Retry", func(): GameManager.start_level(GameManager.current_level))
	_btn(v, "Watch Ad for Extra Life", _on_rewarded_ad)   # stub
	_btn(v, "Main Menu", GameManager.goto_main_menu)

func _on_rewarded_ad() -> void:
	# Future: show a rewarded ad, then grant a life on completion. For now the
	# reward is granted directly so the flow is testable without an ad SDK.
	GameManager.current_save["profile"]["lives"] = 1
	GameManager.mark_dirty()
	GameManager.start_level(GameManager.current_level)

func _btn(parent: Node, text: String, cb: Callable) -> void:
	var b := Button.new(); b.text = text; b.custom_minimum_size = Vector2(300, 48)
	b.pressed.connect(cb)
	parent.add_child(b)
