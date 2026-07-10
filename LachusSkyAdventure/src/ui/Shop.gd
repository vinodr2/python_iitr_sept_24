extends Control
## Shop: spend coins to unlock weapon shots and skins. Kid-friendly economy —
## coins are earned purely through play (no gambling, no loot boxes). A
## "Remove Ads" IAP button is present but stubbed for the future IAP layer.

const CATALOG := [
	{ "id": "TRIPLE",    "kind": "shot", "name": "Triple Shot",    "cost": 150 },
	{ "id": "ICE",       "kind": "shot", "name": "Ice Shot",       "cost": 200 },
	{ "id": "FIRE",      "kind": "shot", "name": "Fire Shot",      "cost": 200 },
	{ "id": "LIGHTNING", "kind": "shot", "name": "Lightning Shot", "cost": 300 },
	{ "id": "HOMING",    "kind": "shot", "name": "Homing Shot",    "cost": 350 },
	{ "id": "RAINBOW",   "kind": "shot", "name": "Rainbow Shot",   "cost": 500 },
	{ "id": "CHARGED",   "kind": "shot", "name": "Charged Blast",  "cost": 450 },
	{ "id": "midnight",  "kind": "skin", "name": "Midnight Skin",  "cost": 400 },
	{ "id": "golden",    "kind": "skin", "name": "Golden Skin",    "cost": 800 },
]

var _coin_label: Label

func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.2, 0.16, 0.3)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)
	var back := Button.new(); back.text = "< Back"; back.position = Vector2(20, 16)
	back.pressed.connect(GameManager.goto_main_menu); add_child(back)

	_coin_label = Label.new(); _coin_label.position = Vector2(1000, 20)
	_coin_label.add_theme_font_size_override("font_size", 26)
	add_child(_coin_label); _refresh_coins()

	var v := VBoxContainer.new(); v.position = Vector2(60, 80)
	v.add_theme_constant_override("separation", 10); add_child(v)
	for item in CATALOG:
		v.add_child(_shop_row(item))

	var iap := Button.new(); iap.text = "Remove Ads (IAP — coming soon)"
	iap.disabled = true; iap.position = Vector2(60, 640); add_child(iap)

func _shop_row(item: Dictionary) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20)
	var name_l := Label.new(); name_l.text = item["name"]; name_l.custom_minimum_size = Vector2(260, 0)
	h.add_child(name_l)
	var owned := (item["kind"] == "shot" and ProgressManager.has_shot(item["id"])) \
		or (item["kind"] == "skin" and item["id"] in GameManager.current_save.get("unlocks", {}).get("skins", []))
	var b := Button.new()
	b.text = "Owned" if owned else "Buy (%d)" % item["cost"]
	b.disabled = owned
	b.pressed.connect(_buy.bind(item, b))
	h.add_child(b)
	return h

func _buy(item: Dictionary, btn: Button) -> void:
	if ProgressManager.spend_coins(int(item["cost"])):
		if item["kind"] == "shot":
			ProgressManager.unlock_shot(item["id"])
		else:
			ProgressManager.unlock_skin(item["id"])
		btn.text = "Owned"; btn.disabled = true
		EventBus.request_sfx.emit("purchase")
	else:
		EventBus.request_sfx.emit("error")
	_refresh_coins()

func _refresh_coins() -> void:
	_coin_label.text = "Coins: %d" % GameManager.current_save.get("economy", {}).get("coins", 0)
