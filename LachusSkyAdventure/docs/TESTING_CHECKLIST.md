# Testing Checklist & QA Plan

Coverage combines **automated unit tests** (fast, deterministic) with a
**manual QA checklist** (feel, performance, device matrix).

## Automated tests (GUT)

Located in `tests/`. They use the [GUT](https://github.com/bitwes/Gut)
framework. Install GUT into `addons/gut/` (Asset Library or git), then run:

```bash
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

| Suite | What it verifies |
|-------|------------------|
| `test_constants.gd` | World mapping, boss cadence, XP curve monotonicity |
| `test_save_manager.gd` | Save/load roundtrip, **tamper rejection**, missing slot |
| `test_level_loader.gd` | All 100 levels load with required keys; boss decls; fallback |
| `test_progression.gd` | Coins add/spend, XP level-up, level unlock, star best-keeping |
| `test_player.gd` | Hearts/energy init, damage, shield absorb, heal cap, invincibility |

`scripts/validate_project.py` additionally validates all JSON data and
cross-references (runs in CI without Godot).

## Manual QA checklist

### Movement & controls
- [ ] Left/right feels responsive; no input lag on touch or keyboard.
- [ ] Jump, double-jump, variable jump height all work.
- [ ] Coyote time: jump succeeds just after leaving a ledge.
- [ ] Jump buffer: pressing jump just before landing still jumps.
- [ ] Dash triggers, has i-frames, respects cooldown and energy cost.
- [ ] Slow-fall (hold jump at apex) reduces fall speed.

### Flight & energy
- [ ] Holding Fly lifts; up climbs, down dives, neutral hovers.
- [ ] Energy drains while flying and on dash; regenerates when grounded.
- [ ] Flight stops when energy hits zero; `energy_empty` cue fires.

### Combat & shooting
- [ ] Each shot type (normal/triple/ice/fire/lightning/rainbow/charged/homing)
      spawns correctly; homing tracks; charged/rainbow pierce.
- [ ] Enemies react to elements: ice slows, fire burns, lightning chains,
      weaknesses crit, resistances reduce damage.
- [ ] Contact damage applies; i-frames prevent double-hits.

### Enemies & bosses
- [ ] All 12 enemy behaviors move/attack as intended.
- [ ] Boss health bar shows; phases switch at HP thresholds; screen shake +
      roar on phase change; goal opens after defeat.

### Collectibles & power-ups
- [ ] Coins/stars/diamonds/etc. increment counters and save.
- [ ] Magnet attracts pickups; shield absorbs one hit; speed boots speed up;
      mini/giant scale; invincibility ignores damage; timers expire cleanly.

### Save system
- [ ] Autosave persists progress; manual save works from pause.
- [ ] Progress survives app background/kill (Android).
- [ ] Editing a save file externally is rejected on load (anti-cheat).

### UI / flow
- [ ] Boot → menu → level select → level → victory/game-over loop works.
- [ ] Level select shows locks + earned stars accurately.
- [ ] Settings changes apply live and persist.
- [ ] Shop purchases spend coins and unlock; daily bonus grants once/day.

### Accessibility
- [ ] Colorblind modes, large text, subtitles, reduced motion, screen-shake
      toggle, left/right-handed touch layout all take effect.

### Performance & memory
- [ ] Holds ~60 FPS on a 2 GB / mid-range Snapdragon device (enable FPS
      counter in Settings).
- [ ] No stutter on first projectile/effect (pools pre-warmed).
- [ ] Play 10+ minutes, several levels: no steady memory growth (check Android
      Studio Profiler / `adb shell dumpsys meminfo`).
- [ ] Level load time is short; no long hitches on scene change.

### Build
- [ ] Debug APK installs and runs on device.
- [ ] Signed release APK/AAB builds via the scripts and installs.
- [ ] App icon and name display correctly on the launcher.

## Regression policy
Add a unit test for every gameplay-logic bug fixed. Keep `validate_project.py`
green — it is the cheapest guard against broken content.
