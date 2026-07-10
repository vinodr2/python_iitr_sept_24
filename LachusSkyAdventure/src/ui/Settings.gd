extends Control
## Settings screen. Builds controls for every SettingsManager key and writes
## changes back live. Grouped into Audio / Graphics / Accessibility / Controls.
## Demonstrates that the settings system is fully wired end-to-end.

func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.14, 0.2, 0.3)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)

	var back := Button.new(); back.text = "< Back"; back.position = Vector2(20, 16)
	back.pressed.connect(GameManager.goto_main_menu)
	add_child(back)

	var v := VBoxContainer.new()
	v.position = Vector2(60, 80)
	v.add_theme_constant_override("separation", 10)
	add_child(v)

	_slider(v, "Music Volume", "music_volume")
	_slider(v, "Effects Volume", "sfx_volume")
	_slider(v, "Master Volume", "master_volume")
	_toggle(v, "Show FPS Counter", "show_fps")
	_toggle(v, "Bloom", "bloom")
	_toggle(v, "Screen Shake", "screen_shake")
	_toggle(v, "Vibration", "vibration")
	_toggle(v, "Large Text", "large_text")
	_toggle(v, "Subtitles", "subtitles")
	_toggle(v, "Reduced Motion", "reduced_motion")
	_options(v, "Graphics Quality", "graphics_quality", ["Low", "Medium", "High"])
	_options(v, "Colorblind Mode", "colorblind_mode", ["None", "Protanopia", "Deuteranopia", "Tritanopia"])
	_options(v, "Control Layout", "control_layout", ["right_handed", "left_handed", "float"])

func _row(parent: Node, label: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var l := Label.new(); l.text = label; l.custom_minimum_size = Vector2(260, 0)
	h.add_child(l)
	parent.add_child(h)
	return h

func _slider(parent: Node, label: String, key: String) -> void:
	var h := _row(parent, label)
	var s := HSlider.new()
	s.min_value = 0.0; s.max_value = 1.0; s.step = 0.05
	s.custom_minimum_size = Vector2(280, 0)
	s.value = SettingsManager.get_value(key)
	s.value_changed.connect(func(v): SettingsManager.set_value(key, v))
	h.add_child(s)

func _toggle(parent: Node, label: String, key: String) -> void:
	var h := _row(parent, label)
	var c := CheckButton.new()
	c.button_pressed = bool(SettingsManager.get_value(key))
	c.toggled.connect(func(v): SettingsManager.set_value(key, v))
	h.add_child(c)

func _options(parent: Node, label: String, key: String, items: Array) -> void:
	var h := _row(parent, label)
	var o := OptionButton.new()
	for i in items.size():
		o.add_item(str(items[i]), i)
	var cur := SettingsManager.get_value(key)
	o.selected = int(cur) if cur is int or (cur is float) else items.find(cur)
	o.item_selected.connect(func(idx):
		SettingsManager.set_value(key, idx if not (SettingsManager.get_value(key) is String) else items[idx]))
	h.add_child(o)
