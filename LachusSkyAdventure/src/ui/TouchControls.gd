extends CanvasLayer
## On-screen touch controls for Android. Builds a left movement pad and right
## action buttons (Jump, Fly, Shoot, Dash) that drive the same InputMap actions
## as the keyboard, so gameplay code is input-source agnostic.
##
## Honours the "control_layout" accessibility setting (right/left-handed) and
## only shows on touch devices (or always, in the editor, for testing).

var _buttons: Array[Dictionary] = []   ## { node, action }

func _ready() -> void:
	if not _is_touch() and not OS.is_debug_build():
		return
	_build()

func _is_touch() -> bool:
	return OS.get_name() in ["Android", "iOS"] or DisplayServer.is_touchscreen_available()

func _build() -> void:
	var left_handed := SettingsManager.get_value("control_layout") == "left_handed"
	var move_x := 40 if not left_handed else 900
	var act_x := 980 if not left_handed else 40

	# Movement buttons.
	_add_button("◀", "move_left", Vector2(move_x, 560))
	_add_button("▶", "move_right", Vector2(move_x + 110, 560))
	# Action buttons.
	_add_button("Jump", "jump", Vector2(act_x + 160, 560))
	_add_button("Fly", "fly", Vector2(act_x + 40, 500))
	_add_button("Shoot", "shoot", Vector2(act_x + 160, 480))
	_add_button("Dash", "dash", Vector2(act_x + 40, 600))

func _add_button(text: String, action: String, pos: Vector2) -> void:
	var b := TouchScreenButton.new() if false else Button.new()
	b.text = text
	b.position = pos
	b.custom_minimum_size = Vector2(96, 96)
	b.focus_mode = Control.FOCUS_NONE
	b.modulate.a = 0.75
	# Press/release map directly to input actions for a 1:1 feel.
	b.button_down.connect(func(): Input.action_press(action))
	b.button_up.connect(func(): Input.action_release(action))
	add_child(b)
	_buttons.append({ "node": b, "action": action })

func _notification(what: int) -> void:
	# Safety: release all held actions if the app loses focus mid-press.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		for b in _buttons:
			Input.action_release(b["action"])
