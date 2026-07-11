extends Control
## Comic-style story cutscene player. Steps through a list of panels (image +
## caption) defined in data/story.json, keyed by "chapter". Panels fade in one
## at a time and advance on tap. Respects the "subtitles" and "reduced_motion"
## accessibility settings.
##
## Set `chapter` before changing to this scene, then it routes to `next_scene`.

var chapter := "intro"
var next_scene := "res://scenes/ui/MainMenu.tscn"

var _panels: Array = []
var _index := 0
var _image: TextureRect
var _caption: Label

func _ready() -> void:
	# Chapter/target are staged on GameManager (change_scene can't pass args).
	chapter = GameManager.pending_story_chapter
	next_scene = GameManager.pending_story_next
	var bg := ColorRect.new(); bg.color = Color(0.05, 0.06, 0.1)
	bg.anchors_preset = Control.PRESET_FULL_RECT; add_child(bg)

	_image = TextureRect.new()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.position = Vector2(240, 60); _image.custom_minimum_size = Vector2(800, 460)
	_image.size = Vector2(800, 460)
	add_child(_image)

	_caption = Label.new()
	_caption.position = Vector2(160, 560); _caption.custom_minimum_size = Vector2(960, 120)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 24)
	add_child(_caption)

	var skip := Button.new(); skip.text = "Skip >>"; skip.position = Vector2(1160, 16)
	skip.pressed.connect(_finish); add_child(skip)

	_panels = _load_chapter(chapter)
	_show_panel()

func _load_chapter(id: String) -> Array:
	var path := "res://data/story.json"
	if not FileAccess.file_exists(path):
		return [{ "caption": "Lachu's adventure begins...", "image": "" }]
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed.get(id, [])
	return []

func _show_panel() -> void:
	if _index >= _panels.size():
		_finish(); return
	var panel: Dictionary = _panels[_index]
	_caption.text = String(panel.get("caption", "")) if SettingsManager.get_value("subtitles") else ""
	var img_path := String(panel.get("image", ""))
	_image.texture = load(img_path) if img_path != "" and ResourceLoader.exists(img_path) else null
	if not SettingsManager.get_value("reduced_motion"):
		_caption.modulate.a = 0.0
		create_tween().tween_property(_caption, "modulate:a", 1.0, 0.5)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_advance()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") or event.is_action_pressed("shoot"):
		_advance()

func _advance() -> void:
	_index += 1
	_show_panel()

func _finish() -> void:
	get_tree().change_scene_to_file(next_scene)
