extends RefCounted
class_name SpriteUtil
## Helpers for wiring the generated SVG art into entities at runtime.
##
## The art (scripts/generate_art.py) is single-image per entity, so we build a
## SpriteFrames where every gameplay animation shows that image. This keeps the
## game visually complete with original art today, and lets real multi-frame
## animations drop in later by replacing the SpriteFrames — no code changes.

## Loads a texture if it exists (imported), else null. Safe to call for missing
## placeholder art.
static func load_tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null

## Builds a SpriteFrames assigning `tex` to each animation name in `anims`.
static func frames_from_texture(tex: Texture2D, anims: PackedStringArray, fps := 8.0) -> SpriteFrames:
	var sf := SpriteFrames.new()
	for a in anims:
		if not sf.has_animation(a):
			sf.add_animation(a)
		sf.set_animation_speed(a, fps)
		sf.set_animation_loop(a, true)
		sf.add_frame(a, tex)
	return sf

## Convenience: if `art_path` exists, assign built frames to `sprite` and play
## `first`. Returns true if art was applied.
static func apply_art(sprite: AnimatedSprite2D, art_path: String, anims: PackedStringArray, first := "idle") -> bool:
	var tex := load_tex(art_path)
	if tex == null or sprite == null:
		return false
	sprite.sprite_frames = frames_from_texture(tex, anims)
	sprite.modulate = Color.WHITE
	if sprite.sprite_frames.has_animation(first):
		sprite.play(first)
	return true
