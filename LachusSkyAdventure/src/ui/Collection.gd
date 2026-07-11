extends Control
## Collection screen: shows rare collectibles gathered (pets, scrolls, magic
## fish, golden yarn) and which shot types / skins are unlocked. Reads straight
## from the active save so it always reflects real progress.

func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.18, 0.16, 0.28)
	bg.anchors_preset = Control.PRESET_FULL_RECT; add_child(bg)
	var back := Button.new(); back.text = "< Back"; back.position = Vector2(20, 16)
	back.pressed.connect(GameManager.goto_main_menu); add_child(back)

	var save := GameManager.current_save
	var col: Dictionary = save.get("collection", {})
	var unlocks: Dictionary = save.get("unlocks", {})

	var v := VBoxContainer.new(); v.position = Vector2(60, 80)
	v.add_theme_constant_override("separation", 10); add_child(v)

	_head(v, "Collection")
	_line(v, "🐾 Pets rescued: %d" % col.get("pets", []).size())
	_line(v, "📜 Ancient scrolls: %d" % col.get("scrolls", []).size())
	_line(v, "🐟 Magic fish: %d" % int(col.get("magic_fish", 0)))
	_line(v, "🧶 Golden yarn: %d" % int(col.get("golden_yarn", 0)))
	_line(v, "⭐ Total stars: %d / %d" % [ProgressManager.total_stars(), Constants.TOTAL_LEVELS * 3])

	_head(v, "Weapons unlocked")
	_line(v, ", ".join(PackedStringArray(unlocks.get("shots", ["NORMAL"]))))
	_head(v, "Skins unlocked")
	_line(v, ", ".join(PackedStringArray(unlocks.get("skins", ["classic"]))))

func _head(p: Node, t: String) -> void:
	var l := Label.new(); l.text = t
	l.add_theme_font_size_override("font_size", 28); p.add_child(l)

func _line(p: Node, t: String) -> void:
	var l := Label.new(); l.text = t
	l.add_theme_font_size_override("font_size", 20); p.add_child(l)
