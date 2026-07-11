# Lachu's Sky Adventure 🐱🪽

A family-friendly 2D side-scrolling platform adventure for Android, built with
**Godot 4**. Play as **Lachu**, an adorable orange cat who discovers ancient
magical wings and sets out across **100 levels** to recover the stolen Sky
Crystals, rescue animals, defeat bosses, and save the floating kingdom of Sky
Valley.

> **Original work.** All code, art, audio and design in this repository are
> original. No copyrighted assets are used. Art and audio are **generated
> procedurally** (`scripts/generate_art.py`, `scripts/generate_audio.py`) —
> original cartoon SVG sprites and chiptune-style sound — so the game looks and
> sounds complete today, and finished hand-crafted assets can drop in without
> code changes (see the manifests in [`docs/`](docs/)).

---

## Status at a glance

| Area | State |
|------|-------|
| Core engine, singletons, save system | ✅ Implemented |
| Player kit (run, jump, double-jump, fly, hover, dash, slow-fall, shoot) | ✅ Implemented |
| 12 enemy types (data-driven) + multi-phase bosses | ✅ Implemented |
| 7 upgradeable shot types, 11 power-ups, 9 collectible types | ✅ Implemented |
| 100 levels across 15 world themes (data-driven, boss every 10th) | ✅ Generated |
| UI: menu, level select, HUD, pause, shop, achievements, settings, story | ✅ Implemented |
| Encrypted, integrity-checked, cloud-ready saves | ✅ Implemented |
| Object pooling, mobile renderer, 60 FPS targeting | ✅ Implemented |
| Android APK/AAB export config + build scripts + CI | ✅ Implemented |
| Automated tests (save, progression, levels, player, constants) | ✅ Implemented |
| Original art — 44 cartoon SVG sprites (player/enemies/bosses/items) | ✅ Generated (`scripts/generate_art.py`) |
| Original audio — 23 SFX + 19 music loops | ✅ Generated (`scripts/generate_audio.py`) |
| Hand-drawn multi-frame animations / composed soundtrack | 🎨 Future polish (single-frame art + chiptune today) |

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for the full design and
[`docs/TESTING_CHECKLIST.md`](docs/TESTING_CHECKLIST.md) for QA coverage.

---

## Quick start

### Play in the editor
1. Install **[Godot 4.3](https://godotengine.org/download)** (standard, not .NET).
2. Open Godot → **Import** → select `LachusSkyAdventure/project.godot`.
3. Press **▶ (F5)**. The game boots to the main menu → **Play**.

Keyboard controls (desktop): `A/D` or `←/→` move · `Space` jump (tap twice for
double-jump; hold at apex to slow-fall) · `Shift` fly · `J` shoot · `K` dash ·
`Esc` pause. On Android, on-screen touch buttons appear automatically.

### Build a signed Android APK / AAB
See [`docs/BUILD.md`](docs/BUILD.md). In short:
```bash
export LACHU_KEYSTORE=/path/to/release.keystore
export LACHU_KEYSTORE_USER=lachu
export LACHU_KEYSTORE_PASS=********
./scripts/build_apk.sh   # or ./scripts/build_aab.sh for a Play Store bundle
```

### Regenerate content & assets
```bash
python3 scripts/generate_levels.py      # writes data/levels/level_001..100.json
python3 scripts/generate_art.py         # writes 44 original sprite SVGs
python3 scripts/generate_audio.py       # writes 23 SFX + 19 music loops (WAV)
python3 scripts/validate_project.py     # sanity-checks all data
```

---

## Project layout

```
LachusSkyAdventure/
├── project.godot          Engine config: autoloads, input map, mobile renderer
├── export_presets.cfg     Android APK + AAB export presets
├── src/                   All GDScript, grouped by responsibility
│   ├── core/              Constants + EventBus (global signal hub)
│   ├── autoload/          Singletons: Game/Save/Settings/Audio/Progress/Pool
│   ├── player/            Player controller (movement, flight, shooting)
│   ├── enemies/           Data-driven Enemy + EnemyDB + enemy projectile
│   ├── bosses/            Multi-phase Boss base
│   ├── projectiles/       Pooled player projectile (all shot types)
│   ├── collectibles/      Collectible pickups
│   ├── powerups/          Power-up pickups + timed effects component
│   ├── levels/            LevelLoader + runtime Level builder
│   ├── ui/                Menus, HUD, touch controls, settings, shop…
│   ├── effects/           Camera shake + particle layer
│   └── story/             Comic-style cutscene player
├── scenes/                Godot scenes (.tscn) wiring scripts to nodes
├── data/                  JSON: levels/, enemies, bosses, achievements, story
├── assets/                Art/audio (placeholders) + icon
├── scripts/               Build + level-generation + validation tooling
├── tests/                 Automated tests (GUT)
├── docs/                  Architecture, build, security, manifests, QA
└── .github/workflows/     CI (validate → import → test)
```

---

## Design highlights

- **Event-driven, decoupled architecture.** Systems talk through a single
  `EventBus` of past-tense signals; the HUD, audio, achievements and save
  layers never reach into gameplay nodes. See `src/core/EventBus.gd`.
- **Data-driven content.** Enemies, bosses, achievements, story and all 100
  levels are JSON. One well-tested code path renders every enemy and level.
- **Performance first.** Object pooling for projectiles/effects, the Godot
  *mobile* renderer, CPU particles, and pixel-snapped 2D for steady 60 FPS on
  2 GB / mid-range Snapdragon devices.
- **Secure saves.** AES-encrypted, HMAC integrity-checked, per-install keyed,
  and forward-migratable — with a clear path to Play Integrity + cloud sync.
- **Accessibility built in.** Colorblind modes, large text, subtitles, reduced
  motion, screen-shake toggle, and remappable right/left-handed touch layouts.
- **Kid-safe monetization scaffolding.** Optional rewarded-ad and IAP hooks
  are stubbed — **no gambling, no loot boxes**.

---

## License

Code and original assets are released under the **MIT License** — see
[`LICENSE`](LICENSE). You are free to build on Lachu's adventure.

## Credits

Design, code and original placeholder art/audio direction: *Lachu's Sky
Adventure* team. Built with the [Godot Engine](https://godotengine.org).
