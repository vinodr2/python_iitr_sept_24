extends Control
## Achievements screen. Lists every achievement from data/achievements.json,
## showing locked/unlocked state from the save. Data-driven so designers can add
## achievements without code changes.

func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.16, 0.24, 0.2)
	bg.anchors_preset = Control.PRESET_FULL_RECT; add_child(bg)
	var back := Button.new(); back.text = "< Back"; back.position = Vector2(20, 16)
	back.pressed.connect(GameManager.goto_main_menu); add_child(back)

	var defs := _load_defs()
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(40, 70); scroll.custom_minimum_size = Vector2(1200, 620)
	add_child(scroll)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8)
	scroll.add_child(v)

	for def in defs:
		var unlocked := ProgressManager.is_achievement_unlocked(def.get("id", ""))
		var row := Label.new()
		var mark := "✅" if unlocked else "🔒"
		row.text = "%s  %s — %s" % [mark, def.get("name", "?"), def.get("desc", "")]
		row.modulate = Color(1, 1, 1) if unlocked else Color(0.6, 0.6, 0.6)
		v.add_child(row)

func _load_defs() -> Array:
	var path := "res://data/achievements.json"
	if not FileAccess.file_exists(path):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Array else []
