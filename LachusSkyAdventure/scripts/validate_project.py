#!/usr/bin/env python3
"""Static validation for Lachu's Sky Adventure data & assets.

Runs in CI (and locally) with no Godot dependency. It checks that:
  * every data/*.json file is valid JSON,
  * all 100 level files exist and carry the required keys,
  * enemy ids referenced by levels exist in enemies.json,
  * boss ids referenced by levels exist in bosses.json.

Exit code is non-zero on any failure so CI fails loudly on bad data.
"""

import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
LEVELS = os.path.join(DATA, "levels")
REQUIRED_LEVEL_KEYS = {"number", "world", "width", "height",
                       "player_spawn", "goal", "platforms"}
TOTAL_LEVELS = 100

errors: list[str] = []


def load_json(path: str):
    try:
        with open(path) as f:
            return json.load(f)
    except Exception as exc:  # noqa: BLE001
        errors.append(f"{os.path.relpath(path, ROOT)}: invalid JSON ({exc})")
        return None


def main() -> int:
    enemies = load_json(os.path.join(DATA, "enemies.json")) or {}
    bosses = load_json(os.path.join(DATA, "bosses.json")) or {}
    load_json(os.path.join(DATA, "achievements.json"))
    load_json(os.path.join(DATA, "story.json"))

    enemy_ids = {k for k in enemies if not k.startswith("_")}
    boss_ids = {k for k in bosses if not k.startswith("_")}

    for n in range(1, TOTAL_LEVELS + 1):
        path = os.path.join(LEVELS, f"level_{n:03d}.json")
        if not os.path.exists(path):
            errors.append(f"missing level file: level_{n:03d}.json")
            continue
        lvl = load_json(path)
        if lvl is None:
            continue
        missing = REQUIRED_LEVEL_KEYS - set(lvl)
        if missing:
            errors.append(f"level {n}: missing keys {sorted(missing)}")
        for e in lvl.get("enemies", []):
            if e.get("id") not in enemy_ids:
                errors.append(f"level {n}: unknown enemy id '{e.get('id')}'")
        if "boss" in lvl and lvl["boss"] not in boss_ids:
            errors.append(f"level {n}: unknown boss id '{lvl['boss']}'")

    if errors:
        print("VALIDATION FAILED:")
        for e in errors[:50]:
            print("  -", e)
        print(f"...{len(errors)} error(s) total" if len(errors) > 50 else "")
        return 1
    print(f"OK: {TOTAL_LEVELS} levels, {len(enemy_ids)} enemies, "
          f"{len(boss_ids)} bosses validated.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
