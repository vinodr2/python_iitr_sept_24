# Level Manifest

*Lachu's Sky Adventure* ships **100 levels** as data
(`data/levels/level_001.json` … `level_100.json`), generated deterministically
by `scripts/generate_levels.py` and built at runtime by `src/levels/Level.gd`.

## World structure

10 levels per world, **boss on every 10th level**. Difficulty (enemy count,
hazard density, level length) scales smoothly from level 1 → 100.

| Levels | World | Theme | New mechanic emphasis | Boss (level) |
|--------|-------|-------|-----------------------|--------------|
| 1–10 | 1 | Green Meadows | Basics: run, jump, coins | Giant Crow King (10) |
| 11–20 | 2 | Whispering Forest | Double jump, ranged plant foes | Ice Dragon (20) |
| 21–30 | 3 | River & Waterfalls | Flight & hover over water | Mechanical Owl (30) |
| 31–40 | 4 | Snowfields | Slippery pacing, ice foes | Forest Guardian (40) |
| 41–50 | 5 | Ice Caves | Tight caves, dive | Shadow Wizard (50) |
| 51–60 | 6 | Golden Desert | Long gaps, dash | Sky Kraken (60) |
| 61–70 | 7 | Ancient Temple | Golems, secrets, keys | Crystal Titan (70) |
| 71–80 | 8 | Volcano | Fire hazards, ice shot value | Giant Crow King+ (80) |
| 81–90 | 9 | Sky Islands / Cloud | Vertical flight climbs | Shadow Wizard+ (90) |
| 91–100 | 10 | Dark Realm → Final Sky Palace | Everything combined | **Dark Emperor Raven (100)** |

> Worlds 11–15 in `Constants.WORLDS` (Haunted Castle, Mechanical Factory, Dark
> Realm, Crystal Expanse, Final Sky Palace) provide additional themes/enemy
> palettes that the later level bands cycle through, and are ready for a future
> 100+ level expansion.

## Level JSON schema

```jsonc
{
  "number": 1,                 // 1-based level id
  "world": 0,                  // 0-based world index
  "name": "Level 1",
  "width": 2400, "height": 720,// world bounds (px)
  "player_spawn": [120, 500],
  "goal": [2280, 500],         // reach to complete (boss levels require the
                               //   boss defeated first)
  "boss": "crow_king",         // (boss levels only) id in data/bosses.json
  "platforms": [[x, y, w, h]], // solid ground/floating platforms
  "hazards":   [[x, y, w, h]], // damage-on-contact spikes/pits
  "enemies":   [{"id": "crow", "x": 500, "y": 520}],
  "collectibles":[{"type": "COIN", "x": 441, "y": 320, "value": 1}],
  "powerups":  [{"type": "SHIELD", "x": 260, "y": 500, "duration": 12}],
  "secrets":   [{"type": "TREASURE_CHEST", "x": 900, "y": 80, "hint": "..."}],
  "par_time":  60              // seconds; beating it earns a star
}
```

Valid `enemies[].id` values are the keys of `data/enemies.json`; `boss` values
are keys of `data/bosses.json`; `collectibles[].type` and `powerups[].type`
match `Constants.CollectibleType` / `Constants.PowerupType`.

## Star rating

Each level awards up to **3 stars**: 1 for finishing, +1 for beating `par_time`,
+1 for taking no damage (`Level._compute_stars`).

## Hidden content

Every generated level places a **secret high collectible** (Golden Yarn +
treasure-chest marker) to reward exploration/flight, in the spirit of secret
rooms and speedrun shortcuts. Hand-authored secret rooms, puzzle doors and
bonus stages can be added by editing individual level JSON files — the loader
and builder already support all listed fields.

## Editing / regenerating

- **Tweak one level**: edit its JSON directly; changes are picked up on next
  play. Run `python3 scripts/validate_project.py` after.
- **Rebalance globally**: edit the rules in `scripts/generate_levels.py` and
  regenerate all 100 (`python3 scripts/generate_levels.py`). Generation is
  seeded per level, so results are reproducible and diffs stay small.
