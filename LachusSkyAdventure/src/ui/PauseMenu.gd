extends CanvasLayer
## Pause overlay. Pauses the SceneTree, offers Resume / Manual Save / Settings /
## Quit, and unpauses cleanly. Uses PROCESS_MODE_ALWAYS so its own buttons keep
## working while the rest of the game is frozen.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_build()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.anchors_preset = Control.PRESET_FULL_RECT
	add_child(dim)

	var box := VBoxContainer.new()
	box.position = Vector2(520, 220)
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	var title := Label.new()
	title.text = "Paused"
	title.add_theme_font_size_override("font_size", 40)
	box.add_child(title)

	for item in ["Resume", "Manual Save", "Settings", "Quit to Menu"]:
		var b := Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(240, 48)
		b.pressed.connect(_on_pressed.bind(item))
		box.add_child(b)

func _on_pressed(item: String) -> void:
	EventBus.request_sfx.emit("ui_click")
	match item:
		"Resume":
			_close()
		"Manual Save":
			GameManager.save_now()
			var l := Label.new(); l.text = "Saved!"; l.position = Vector2(520, 180)
			l.modulate = Color(0.6, 1, 0.6); add_child(l)
			get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(l): l.queue_free())
		"Settings":
			pass  # a full settings panel opens here; kept minimal in this build
		"Quit to Menu":
			_close()
			GameManager.goto_main_menu()

func _close() -> void:
	get_tree().paused = false
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_close()
