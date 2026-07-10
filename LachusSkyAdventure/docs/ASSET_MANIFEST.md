# Asset Manifest

Every visual asset the game needs, its current state, and where finished art
should be dropped in. **All current art is placeholder and clearly identified**
(magenta `PlaceholderTexture2D` boxes, or the original vector `icon.svg`). No
copyrighted assets are used anywhere.

Legend: ✅ original art provided · 🟡 placeholder (replace) · ⬜ to be created

## Branding
| Asset | Path | State |
|-------|------|-------|
| App icon (orange cat + wings) | `assets/sprites/icon.svg` | ✅ original SVG |
| Boot splash | reuses `icon.svg` | ✅ |

## Character — Lachu (sprite sheet / SpriteFrames)
Replace the placeholder `SpriteFrames` in `scenes/player/Player.tscn`. Required
animations (names are already wired in `Player.gd`):

| Animation | Suggested frames | Notes |
|-----------|------------------|-------|
| idle | 4–6 | gentle breathing/tail flick |
| run | 8 | |
| jump / double_jump | 2–3 each | double_jump adds a wing flourish |
| fall / slow_fall | 2 each | slow_fall = wings spread |
| fly / hover | 6 / 4 | wing flap loops |
| dash | 3 | motion-streak |
| hurt | 2 | |
| celebrate | 6 | level-clear pose |
| (extra) sleep, dance, pet_cat, slide, wall_jump | — | listed in design; add as SpriteFrames when authored |

Target: 48×56 px art, PNG with premultiplied alpha, packed into a texture atlas.

## Enemies (12) — `scenes/enemies/Enemy.tscn`
One SpriteFrames per enemy id (see `data/enemies.json`): `crow`, `robotic_owl`,
`ghost_bat`, `spider`, `crab`, `slime`, `fire_spirit`, `ice_monster`,
`stone_golem`, `mechanical_bee`, `plant_monster`, `shadow_wolf`.
Animations used by `Enemy.gd`: `idle`, `run`, `fly`, `jump`, `die`. 🟡

## Bosses (8 unique) — `scenes/bosses/Boss.tscn`
`crow_king`, `ice_dragon`, `mechanical_owl`, `forest_guardian`, `shadow_wizard`,
`sky_kraken`, `crystal_titan`, `dark_emperor_raven` (final). Each ~120–200 px,
`idle` + optional `attack`/`hurt`. 🟡

## Collectibles (9) — `scenes/collectibles/Collectible.tscn`
coin, star, diamond, magic_fish, golden_yarn, ancient_scroll, hidden_key,
treasure_chest, pet. 🟡

## Power-ups (11) — `scenes/powerups/Powerup.tscn`
wing_upgrade, shield, health_heart, extra_life, speed_boots, magnet,
coin_multiplier, invincibility, mini_lachu, giant_lachu, rocket_wings. 🟡

## Projectiles
Player energy ball (tinted per shot type at runtime) and enemy shot. 🟡

## Environments / tilesets (15 worlds)
Green Meadows, Whispering Forest, River & Waterfalls, Snowfields, Ice Caves,
Golden Desert, Ancient Temple, Volcano, Sky Islands, Cloud Kingdom, Haunted
Castle, Mechanical Factory, Dark Realm, Crystal Expanse, Final Sky Palace.
Currently rendered as colored primitives from level data (`Level.gd`). To add
real tiles, author a `TileSet` per world and extend `Level._build_platform`. ⬜

## Story / comic panels
`data/story.json` references optional panel images (`intro`, `world_clear`,
`finale`). Provide 800×460 illustrations and set the `image` paths. 🟡

## FX
Particle bursts are procedural (`EffectsLayer.gd`). Optional: add textured
particle sprites (feathers, sparkles, splashes) and reference them there. ⬜

---
**Import settings recommendation:** use the *mobile* VRAM compression
(ETC2/ASTC — already enabled in `project.godot`), keep atlases ≤ 2048², and
prefer nearest-neighbor filtering for a crisp cartoon look.
