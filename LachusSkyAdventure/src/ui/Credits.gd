extends Control
## Credits screen. Scrolls a list of contributors/tools and returns to the menu.
## All content original; engine credit given to Godot.

const LINES := [
	"LACHU'S SKY ADVENTURE",
	"",
	"A family-friendly platform adventure",
	"",
	"— Design & Programming —",
	"Lachu's Sky Adventure Team",
	"",
	"— Original Art —",
	"Procedural vector art (scripts/generate_art.py)",
	"",
	"— Original Music & SFX —",
	"Procedural synthesis (scripts/generate_audio.py)",
	"",
	"— Built With —",
	"Godot Engine (godotengine.org)",
	"",
	"— Story —",
	"Help Lachu recover the Sky Crystals",
	"and restore the floating kingdom!",
	"",
	"Thank you for playing! 🐱🪽",
]

func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.08, 0.1, 0.16)
	bg.anchors_preset = Control.PRESET_FULL_RECT; add_child(bg)
	var back := Button.new(); back.text = "< Back"; back.position = Vector2(20, 16)
	back.pressed.connect(GameManager.goto_main_menu); add_child(back)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.position = Vector2(440, 720)
	v.custom_minimum_size = Vector2(400, 0)
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	for line in LINES:
		var l := Label.new(); l.text = line
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 28 if line == LINES[0] else 20)
		v.add_child(l)
	# Gentle auto-scroll upward.
	var tw := create_tween()
	tw.tween_property(v, "position:y", -float(LINES.size()) * 32.0, 16.0)
