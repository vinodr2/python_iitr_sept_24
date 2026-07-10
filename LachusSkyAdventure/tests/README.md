# Tests

Automated tests for *Lachu's Sky Adventure*, written for the
[GUT](https://github.com/bitwes/Gut) (Godot Unit Test) framework.

## Setup
Install GUT into `addons/gut/` via the Godot Asset Library, or:
```bash
git clone https://github.com/bitwes/Gut addons/gut
```
Enable the plugin in *Project → Project Settings → Plugins* (optional for CLI).

## Run
```bash
# From the project root:
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

## Suites
| File | Focus |
|------|-------|
| `test_constants.gd` | Tuning maths: worlds, boss cadence, XP curve |
| `test_save_manager.gd` | Encrypted save roundtrip + tamper rejection |
| `test_level_loader.gd` | All 100 levels valid; graceful fallback |
| `test_progression.gd` | Economy, XP/level-up, unlocks |
| `test_player.gd` | Damage, shield, heal, invincibility invariants |

For content-only checks that don't need Godot, run
`python3 scripts/validate_project.py` (also part of CI).
