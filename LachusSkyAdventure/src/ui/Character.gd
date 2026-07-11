extends Control
## Character / profile screen: shows player stats (level, XP, economy,
## achievements) and lets the player equip any unlocked skin. Demonstrates the
## progression + unlock systems end-to-end.

func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.16, 0.22, 0.28)
	bg.anchors_preset = Control.PRESET_FULL_RECT; add_child(bg)
	var back := Button.new(); back.text = "< Back"; back.position = Vector2(20, 16)
	back.pressed.connect(GameManager.goto_main_menu); add_child(back)

	var save := GameManager.current_save
	var profile: Dictionary = save.get("profile", {})
	var eco: Dictionary = save.get("economy", {})

	# Character portrait (the generated Lachu art).
	var portrait := TextureRect.new()
	portrait.texture = SpriteUtil.load_tex("res://assets/sprites/characters/lachu.svg")
	portrait.custom_minimum_size = Vector2(160, 160)
	portrait.position = Vector2(80, 90)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(portrait)

	var v := VBoxContainer.new(); v.position = Vector2(280, 90)
	v.add_theme_constant_override("separation", 8); add_child(v)
	_line(v, "Name: %s" % profile.get("name", "Lachu"), 30)
	_line(v, "Level %d   (XP %d)" % [int(profile.get("player_level", 1)), int(profile.get("xp", 0))])
	_line(v, "Lives: %d" % int(profile.get("lives", 3)))
	_line(v, "Coins: %d   Diamonds: %d   Stars: %d" % [int(eco.get("coins", 0)), int(eco.get("diamonds", 0)), int(eco.get("stars", 0))])
	_line(v, "Achievements: %d" % save.get("achievements", []).size())
	_line(v, "Wing tier: %d" % int(save.get("unlocks", {}).get("wing_tier", 1)))

	_line(v, "Equip skin:", 24)
	var skins: Array = save.get("unlocks", {}).get("skins", ["classic"])
	var h := HBoxContainer.new(); v.add_child(h)
	for skin in skins:
		var b := Button.new(); b.text = str(skin)
		b.pressed.connect(_equip.bind(str(skin)))
		h.add_child(b)

func _equip(skin: String) -> void:
	GameManager.current_save["profile"]["equipped_skin"] = skin
	GameManager.mark_dirty()
	EventBus.request_sfx.emit("ui_click")

func _line(p: Node, t: String, size := 20) -> void:
	var l := Label.new(); l.text = t
	l.add_theme_font_size_override("font_size", size); p.add_child(l)
