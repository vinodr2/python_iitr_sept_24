extends Node
## Central audio controller: music with cross-fade, pooled SFX playback, and
## bus-volume management driven by SettingsManager.
##
## Because assets in this repository are placeholders (see docs/SOUND_MANIFEST.md),
## the manager loads streams lazily and simply no-ops when a file is missing —
## so the game runs silently but correctly until real audio is dropped in.

const MUSIC_FADE := 0.8
const SFX_VOICES := 12          ## simultaneous one-shot SFX (object-pooled)
const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _current_track := ""
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _stream_cache: Dictionary = {}

func _ready() -> void:
	_ensure_buses()
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_active_music = _music_a
	for i in SFX_VOICES:
		_sfx_pool.append(_make_player("SFX"))
	apply_volumes()
	# React to gameplay through the event bus (decoupled from callers).
	EventBus.request_music.connect(play_music)
	# Wrap in a lambda so the signal's single argument maps cleanly onto
	# play_sfx's optional second parameter across Godot versions.
	EventBus.request_sfx.connect(func(n: String): play_sfx(n))

# ---------------------------------------------------------------------------
#  Music (double-buffered cross-fade)
# ---------------------------------------------------------------------------

func play_music(track_name: String) -> void:
	if track_name == _current_track:
		return
	_current_track = track_name
	var stream := _load_music(track_name)
	var incoming := _music_b if _active_music == _music_a else _music_a
	incoming.stream = stream
	if stream == null:
		return  # placeholder missing — silently skip
	incoming.volume_db = -40.0
	incoming.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(incoming, "volume_db", 0.0, MUSIC_FADE)
	tw.tween_property(_active_music, "volume_db", -40.0, MUSIC_FADE)
	tw.chain().tween_callback(_active_music.stop)
	_active_music = incoming

func stop_music() -> void:
	_current_track = ""
	_music_a.stop()
	_music_b.stop()

# ---------------------------------------------------------------------------
#  SFX (round-robin pooled voices — never allocates during gameplay)
# ---------------------------------------------------------------------------

func play_sfx(sfx_name: String, pitch_variation := 0.0) -> void:
	var stream := _load_stream(SFX_DIR + sfx_name + ".wav")
	if stream == null:
		return
	var voice := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	voice.stream = stream
	voice.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	voice.play()

# ---------------------------------------------------------------------------
#  Volumes
# ---------------------------------------------------------------------------

func apply_volumes() -> void:
	_set_bus_volume("Master", SettingsManager.get_value("master_volume"))
	_set_bus_volume("Music", SettingsManager.get_value("music_volume"))
	_set_bus_volume("SFX", SettingsManager.get_value("sfx_volume"))

func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.0001, 1.0)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)

# ---------------------------------------------------------------------------
#  Internals
# ---------------------------------------------------------------------------

func _ensure_buses() -> void:
	# Create Music/SFX buses at runtime if the project's default_bus_layout
	# does not define them, so the manager is self-sufficient.
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func _make_player(bus_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p

## Loads a music track, preferring a composed .ogg but falling back to the
## generated .wav loop. WAV loops are made seamless by enabling forward looping.
func _load_music(track_name: String) -> AudioStream:
	var stream := _load_stream(MUSIC_DIR + track_name + ".ogg")
	if stream == null:
		stream = _load_stream(MUSIC_DIR + track_name + ".wav")
	if stream is AudioStreamWav:
		var wav := stream as AudioStreamWav
		wav.loop_mode = AudioStreamWav.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = wav.data.size() / 2   # 16-bit mono: 2 bytes/frame
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	return stream

func _load_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path]
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path)
	_stream_cache[path] = stream   # cache misses too, to avoid repeat disk hits
	return stream
