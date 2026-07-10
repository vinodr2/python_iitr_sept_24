#!/usr/bin/env python3
"""Deterministic level generator for Lachu's Sky Adventure.

Produces data/levels/level_001.json .. level_100.json.

Design intent
-------------
Levels are *authored by rules*, not hand-placed pixel by pixel: each world has
a curated palette of enemies, hazard density and mechanic emphasis, and a
seeded RNG (seed = level number) lays out platforms/enemies/collectibles so the
result is reproducible and diff-friendly. Difficulty rises smoothly across the
100 levels, every 10th level is a boss arena, and each level hides a secret
collectible to reward exploration.

Run:  python3 scripts/generate_levels.py
The Godot game reads the emitted JSON at runtime via src/levels/LevelLoader.gd.
"""

import json
import os
import random

LEVELS_PER_WORLD = 10
TOTAL_LEVELS = 100
GROUND_Y = 560
GROUND_H = 160
VIEW_H = 720

# Enemy palette per world index (ids match data/enemies.json).
WORLD_ENEMIES = [
    ["crow", "slime", "spider"],                 # 0 Green Meadows
    ["spider", "plant_monster", "slime"],        # 1 Whispering Forest
    ["crab", "crow", "ghost_bat"],               # 2 River & Waterfalls
    ["ice_monster", "crow", "slime"],            # 3 Snowfields
    ["ice_monster", "ghost_bat", "crab"],        # 4 Ice Caves
    ["crab", "spider", "mechanical_bee"],        # 5 Golden Desert
    ["stone_golem", "ghost_bat", "spider"],      # 6 Ancient Temple
    ["fire_spirit", "slime", "stone_golem"],     # 7 Volcano
    ["crow", "mechanical_bee", "robotic_owl"],   # 8 Sky Islands
    ["robotic_owl", "mechanical_bee", "ghost_bat"],  # 9 Cloud Kingdom
    ["ghost_bat", "shadow_wolf", "plant_monster"],   # 10 Haunted Castle
    ["robotic_owl", "mechanical_bee", "stone_golem"],# 11 Mechanical Factory
    ["shadow_wolf", "ghost_bat", "fire_spirit"],     # 12 Dark Realm
    ["stone_golem", "ice_monster", "robotic_owl"],   # 13 Crystal Expanse
    ["shadow_wolf", "robotic_owl", "fire_spirit"],   # 14 Final Sky Palace
]

# Boss per boss-level (levels 10,20,...,100).
BOSS_BY_LEVEL = {
    10: "crow_king", 20: "ice_dragon", 30: "mechanical_owl",
    40: "forest_guardian", 50: "shadow_wizard", 60: "sky_kraken",
    70: "crystal_titan", 80: "crow_king", 90: "shadow_wizard",
    100: "dark_emperor_raven",
}

RARE_COLLECTIBLES = ["DIAMOND", "STAR", "MAGIC_FISH", "GOLDEN_YARN", "ANCIENT_SCROLL", "PET"]
POWERUPS = ["SHIELD", "SPEED_BOOTS", "MAGNET", "COIN_MULTIPLIER", "HEALTH_HEART",
            "INVINCIBILITY", "WING_UPGRADE", "ROCKET_WINGS"]


def world_of(level: int) -> int:
    return (level - 1) // LEVELS_PER_WORLD


def difficulty(level: int) -> float:
    """0.0 at level 1 -> 1.0 at level 100."""
    return (level - 1) / (TOTAL_LEVELS - 1)


def make_boss_level(level: int, rng: random.Random) -> dict:
    width = 1800
    return {
        "number": level,
        "world": world_of(level),
        "name": f"Boss {level // LEVELS_PER_WORLD}: {BOSS_BY_LEVEL[level]}",
        "width": width,
        "height": VIEW_H,
        "player_spawn": [140, GROUND_Y - 60],
        "goal": [width - 120, GROUND_Y - 60],
        "boss": BOSS_BY_LEVEL[level],
        "platforms": [
            [0, GROUND_Y, width, GROUND_H],
            [width * 0.30, GROUND_Y - 200, 180, 28],
            [width * 0.58, GROUND_Y - 260, 180, 28],
        ],
        "hazards": [],
        "enemies": [],
        "collectibles": [
            {"type": "DIAMOND", "x": int(width * 0.58 + 90), "y": GROUND_Y - 300},
        ],
        "powerups": [
            {"type": "SHIELD", "x": 260, "y": GROUND_Y - 60, "duration": 12},
            {"type": "HEALTH_HEART", "x": int(width * 0.30 + 90), "y": GROUND_Y - 240},
        ],
        "secrets": [],
        "par_time": 120,
    }


def make_normal_level(level: int, rng: random.Random) -> dict:
    d = difficulty(level)
    w_idx = world_of(level)
    width = int(2400 + d * 2000)  # 2400 -> ~4400
    enemies_pool = WORLD_ENEMIES[w_idx % len(WORLD_ENEMIES)]

    platforms = [[0, GROUND_Y, width, GROUND_H]]  # continuous ground
    hazards = []
    enemies = []
    collectibles = []
    powerups = []
    secrets = []

    # Floating platforms across the level; count scales up with difficulty.
    n_plat = int(4 + d * 10)
    x = 400
    step = (width - 700) / max(1, n_plat)
    for i in range(n_plat):
        px = int(x + rng.uniform(-40, 40))
        py = int(GROUND_Y - rng.choice([120, 190, 260, 330]))
        pw = int(rng.choice([140, 180, 220]))
        platforms.append([px, py, pw, 26])
        # Coins arc over each platform.
        for c in range(3):
            collectibles.append({"type": "COIN",
                                  "x": px + 30 + c * 40,
                                  "y": py - 50})
        # Enemies: more, tougher choices deeper in the game.
        if rng.random() < 0.4 + d * 0.4:
            enemies.append({"id": rng.choice(enemies_pool),
                            "x": px + pw // 2, "y": py - 30})
        # Occasional powerup.
        if rng.random() < 0.10 + d * 0.08:
            powerups.append({"type": rng.choice(POWERUPS),
                             "x": px + pw // 2, "y": py - 40,
                             "duration": rng.choice([6, 8, 10])})
        # Hazard pit beneath the gap (later worlds only).
        if w_idx >= 2 and rng.random() < 0.15 + d * 0.35:
            hazards.append([int(px - step // 2), GROUND_Y - 20,
                            int(step * 0.5), 20])
        x += step

    # Ground-level patrol enemies.
    for _ in range(int(2 + d * 6)):
        ex = rng.randint(500, width - 400)
        enemies.append({"id": rng.choice(enemies_pool), "x": ex, "y": GROUND_Y - 40})

    # A rare collectible reward mid-level.
    collectibles.append({"type": rng.choice(RARE_COLLECTIBLES),
                         "x": int(width * 0.5), "y": GROUND_Y - 380, "value": 1})

    # Hidden secret: a high collectible marked for the "secret room" feel.
    secret_x = rng.randint(600, width - 600)
    secrets.append({"type": "TREASURE_CHEST", "x": secret_x, "y": 80, "hint": "look up high"})
    collectibles.append({"type": "GOLDEN_YARN", "x": secret_x, "y": 90, "value": 1})

    par = int(width / 45 + 15)  # rough traversal time budget

    return {
        "number": level,
        "world": w_idx,
        "name": f"Level {level}",
        "width": width,
        "height": VIEW_H,
        "player_spawn": [120, GROUND_Y - 60],
        "goal": [width - 120, GROUND_Y - 60],
        "platforms": platforms,
        "hazards": hazards,
        "enemies": enemies,
        "collectibles": collectibles,
        "powerups": powerups,
        "secrets": secrets,
        "par_time": par,
    }


def main() -> None:
    here = os.path.dirname(os.path.abspath(__file__))
    out_dir = os.path.join(here, "..", "data", "levels")
    os.makedirs(out_dir, exist_ok=True)

    for level in range(1, TOTAL_LEVELS + 1):
        rng = random.Random(level * 7919)  # deterministic per level
        if level % LEVELS_PER_WORLD == 0:
            data = make_boss_level(level, rng)
        else:
            data = make_normal_level(level, rng)
        path = os.path.join(out_dir, f"level_{level:03d}.json")
        with open(path, "w") as f:
            json.dump(data, f, indent=None, separators=(",", ":"))
    print(f"Generated {TOTAL_LEVELS} levels in {os.path.normpath(out_dir)}")


if __name__ == "__main__":
    main()
