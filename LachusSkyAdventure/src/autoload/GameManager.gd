extends Node
## Top-level game state machine and orchestrator.
##
## Responsibilities:
##   * Holds the currently-loaded save payload (`current_save`) and the active
##     slot, and provides auto-save with debounced dirty-flag writes.
##   * Drives high-level flow: which screen/scene is active, launching a level,
##     handling level completion / game-over.
##   * Exposes a single source of truth other systems read from.
##
## It deliberately owns *state*, not gameplay logic — levels, the player and
## enemies live in their own scenes and communicate via the EventBus.

const SCENE_BOOT := "res://scenes/ui/Boot.tscn"
const SCENE_MAIN_MENU := "res://scenes/ui/MainMenu.tscn"
const SCENE_LEVEL_SELECT := "res://scenes/ui/LevelSelect.tscn"
const SCENE_GAMEPLAY := "res://scenes/levels/Level.tscn"
const SCENE_VICTORY := "res://scenes/ui/Victory.tscn"
const SCENE_GAME_OVER := "res://scenes/ui/GameOver.tscn"

const AUTOSAVE_INTERVAL := 20.0     ## seconds between debounced autosaves

var current_save: Dictionary = {}
var current_slot: int = 0
var current_level: int = 1
var _dirty := false
var _autosave_accum := 0.0
var _current_screen: int = Constants.GameScreen.BOOT

# Story routing (change_scene can't pass args, so the target chapter/next scene
# are staged here and read by StoryScene on load).
var pending_story_chapter := "intro"
var pending_story_next := SCENE_MAIN_MENU

func _ready() -> void:
	# A default (unsaved) payload so systems referencing current_save before a
	# slot is chosen never hit a null. Overwritten by start_new_game/continue.
	current_save = SaveManager.new_game_data()
	set_process(true)

func _process(delta: float) -> void:
	if not _dirty:
		return
	_autosave_accum += delta
	if _autosave_accum >= AUTOSAVE_INTERVAL:
		save_now()

# ---------------------------------------------------------------------------
#  Save lifecycle
# ---------------------------------------------------------------------------

func start_new_game(slot: int) -> void:
	current_slot = slot
	current_save = SaveManager.new_game_data()
	current_level = 1
	save_now()

func continue_game(slot: int) -> bool:
	var data := SaveManager.load_game(slot)
	if data.is_empty():
		return false
	current_slot = slot
	current_save = data
	current_level = int(data.get("progress", {}).get("highest_level", 1))
	return true

## Marks state changed so the next autosave tick persists it.
func mark_dirty() -> void:
	_dirty = true

## Immediate, explicit save (also used for "Manual Save" in the pause menu).
func save_now() -> void:
	SaveManager.save_game(current_slot, current_save)
	current_save["settings_mirror"] = _snapshot_settings()
	_dirty = false
	_autosave_accum = 0.0

func _notification(what: int) -> void:
	# Persist on app pause / quit so nothing is lost when Android backgrounds us.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _dirty:
			save_now()

# ---------------------------------------------------------------------------
#  Screen / scene flow
# ---------------------------------------------------------------------------

func change_screen(screen: int, scene_path: String) -> void:
	_current_screen = screen
	EventBus.screen_changed.emit(screen)
	get_tree().change_scene_to_file(scene_path)

func goto_main_menu() -> void:
	change_screen(Constants.GameScreen.MAIN_MENU, SCENE_MAIN_MENU)
	EventBus.request_music.emit("menu")

func goto_level_select() -> void:
	change_screen(Constants.GameScreen.LEVEL_SELECT, SCENE_LEVEL_SELECT)

## Plays a comic-style story chapter, then routes to `next_path`.
func play_story(chapter: String, next_path: String) -> void:
	pending_story_chapter = chapter
	pending_story_next = next_path
	change_screen(Constants.GameScreen.STORY, "res://scenes/ui/Story.tscn")

## Launches gameplay for a 1-based level number.
func start_level(level_number: int) -> void:
	current_level = clampi(level_number, 1, Constants.TOTAL_LEVELS)
	change_screen(Constants.GameScreen.GAMEPLAY, SCENE_GAMEPLAY)
	EventBus.level_started.emit(current_level)
	var world: Dictionary = Constants.world_for_level(current_level)
	EventBus.request_music.emit("boss" if Constants.is_boss_level(current_level) else world["music"])

## Called by the Level scene when the player reaches the goal.
func complete_level(stars: int, time_seconds: float) -> void:
	ProgressManager.record_level_result(current_level, stars, time_seconds)
	EventBus.level_completed.emit(current_level, { "stars": stars, "time": time_seconds })
	save_now()
	if current_level >= Constants.TOTAL_LEVELS:
		change_screen(Constants.GameScreen.VICTORY, SCENE_VICTORY)
		EventBus.request_music.emit("victory")
	else:
		change_screen(Constants.GameScreen.VICTORY, SCENE_VICTORY)

func fail_level() -> void:
	EventBus.level_failed.emit(current_level)
	var lives: int = int(current_save.get("profile", {}).get("lives", 3)) - 1
	current_save["profile"]["lives"] = lives
	mark_dirty()
	if lives <= 0:
		current_save["profile"]["lives"] = 3
		save_now()
		change_screen(Constants.GameScreen.GAME_OVER, SCENE_GAME_OVER)
		EventBus.request_music.emit("game_over")
	else:
		start_level(current_level)   # retry with one fewer life

func advance_to_next_level() -> void:
	if current_level < Constants.TOTAL_LEVELS:
		start_level(current_level + 1)
	else:
		goto_main_menu()

func _snapshot_settings() -> Dictionary:
	return {
		"music_volume": SettingsManager.get_value("music_volume"),
		"sfx_volume": SettingsManager.get_value("sfx_volume"),
		"language": SettingsManager.get_value("language"),
	}
