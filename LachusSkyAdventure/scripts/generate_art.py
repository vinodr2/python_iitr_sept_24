#!/usr/bin/env python3
"""Original procedural sprite generator for Lachu's Sky Adventure.

Produces cute, colorful, ENTIRELY ORIGINAL vector sprites (SVG) for the player,
all 12 enemies, all 8 bosses, collectibles, power-ups and projectiles. Art is
generated from a compact spec table so it is reproducible, consistent, and
free of any copyrighted source material.

Godot imports SVG as Texture2D; the entity scripts load these at runtime and
build single-frame SpriteFrames (see src/core/SpriteUtil.gd). Swap in
hand-drawn multi-frame animation later without touching code.

Run:  python3 scripts/generate_art.py
"""

import os

BASE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sprites")


def svg(w, h, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
            f'viewBox="0 0 {w} {h}">\n{body}\n</svg>\n')


def eyes(cx, cy, r=6, sp=14, angry=False, pupil="#222"):
    out = []
    for sx in (-1, 1):
        ex = cx + sx * sp
        out.append(f'<circle cx="{ex}" cy="{cy}" r="{r}" fill="#fff"/>')
        out.append(f'<circle cx="{ex}" cy="{cy+2}" r="{r*0.55:.1f}" fill="{pupil}"/>')
        if angry:
            dx = sx * 6
            out.append(f'<path d="M{ex-8+ (0 if sx<0 else 4)} {cy-8} l12 4" '
                       f'stroke="#222" stroke-width="3" stroke-linecap="round"/>')
    return "".join(out)


def blob(color, belly, w=64, h=64, angry=False, feet=True, eye_y=None):
    """A rounded creature body used as a base for many enemies."""
    cx, cy = w / 2, h / 2 + 4
    eye_y = eye_y if eye_y is not None else cy - 6
    parts = [f'<ellipse cx="{cx}" cy="{cy}" rx="{w*0.36:.1f}" ry="{h*0.34:.1f}" fill="{color}"/>']
    parts.append(f'<ellipse cx="{cx}" cy="{cy+6}" rx="{w*0.22:.1f}" ry="{h*0.18:.1f}" fill="{belly}"/>')
    if feet:
        parts.append(f'<ellipse cx="{cx-12}" cy="{cy+h*0.30:.1f}" rx="7" ry="5" fill="{color}"/>')
        parts.append(f'<ellipse cx="{cx+12}" cy="{cy+h*0.30:.1f}" rx="7" ry="5" fill="{color}"/>')
    parts.append(eyes(cx, eye_y, angry=angry))
    return "".join(parts)


def wings(color="#ffffff"):
    cx = 32
    return (f'<path d="M{cx-14} 30 q-22 -14 -26 6 q16 -4 26 6 z" fill="{color}" opacity="0.95"/>'
            f'<path d="M{cx+14} 30 q22 -14 26 6 q-16 -4 -26 6 z" fill="{color}" opacity="0.95"/>')


# --- Player: Lachu the orange cat -------------------------------------------
def lachu():
    b = []
    b.append(wings("#eaf6ff"))
    b.append('<ellipse cx="32" cy="40" rx="16" ry="15" fill="#f6952e"/>')      # body
    b.append('<ellipse cx="32" cy="44" rx="9" ry="8" fill="#ffe0b8"/>')        # belly
    b.append('<circle cx="32" cy="24" r="15" fill="#f6952e"/>')                # head
    b.append('<path d="M20 14 l-4 -12 l12 7 z" fill="#f6952e"/>')              # ear L
    b.append('<path d="M44 14 l4 -12 l-12 7 z" fill="#f6952e"/>')              # ear R
    b.append('<path d="M21 13 l-2 -6 l7 4 z" fill="#ffcf9e"/>')
    b.append('<path d="M43 13 l2 -6 l-7 4 z" fill="#ffcf9e"/>')
    b.append(eyes(32, 24, r=5, sp=9))
    b.append('<path d="M32 30 l-3 3 l6 0 z" fill="#ff8fa3"/>')                 # nose
    b.append('<g stroke="#fff" stroke-width="2" stroke-linecap="round">'
             '<line x1="18" y1="27" x2="6" y2="25"/><line x1="18" y1="30" x2="6" y2="32"/>'
             '<line x1="46" y1="27" x2="58" y2="25"/><line x1="46" y1="30" x2="58" y2="32"/></g>')
    return svg(64, 64, "".join(b))


# --- Enemy specs: (color, belly, angry, feature) ----------------------------
ENEMY_SPECS = {
    "crow":          ("#3a3f52", "#2a2e3d", True,  "wing_dark"),
    "robotic_owl":   ("#8a8f9c", "#c9ced8", True,  "bolt"),
    "ghost_bat":     ("#6d5b8a", "#d9cfeb", True,  "wing_bat"),
    "spider":        ("#4b3b2f", "#2e241d", True,  "legs"),
    "crab":          ("#e0653f", "#ffcaa8", False, "claws"),
    "slime":         ("#57c56a", "#bff2c6", False, "drip"),
    "fire_spirit":   ("#ff7a2e", "#ffd38a", True,  "flame"),
    "ice_monster":   ("#5fbde0", "#d3f1ff", True,  "spike_ice"),
    "stone_golem":   ("#7c7266", "#a89c8c", False, "spike_rock"),
    "mechanical_bee":("#f2c53d", "#3a3a3a", True,  "wing_clear"),
    "plant_monster": ("#4e9a3e", "#a7e08a", True,  "leaf"),
    "shadow_wolf":   ("#3b3550", "#100e18", True,  "ears_sharp"),
}


def feature(kind, color):
    if kind == "wing_dark":   return wings("#5a6178")
    if kind == "wing_bat":    return '<path d="M18 30 q-14 -6 -16 8 q8 -2 16 2 z M46 30 q14 -6 16 8 q-8 -2 -16 2 z" fill="#5a4b76"/>'
    if kind == "wing_clear":  return wings("#eef6ff")
    if kind == "bolt":        return '<path d="M32 6 l-5 10 l4 0 l-3 8 l10 -12 l-4 0 l4 -6 z" fill="#fff3a0"/>'
    if kind == "legs":        return ('<g stroke="#2e241d" stroke-width="3" stroke-linecap="round">'
                                      '<line x1="20" y1="44" x2="8" y2="52"/><line x1="20" y1="48" x2="10" y2="58"/>'
                                      '<line x1="44" y1="44" x2="56" y2="52"/><line x1="44" y1="48" x2="54" y2="58"/></g>')
    if kind == "claws":       return ('<path d="M16 40 q-10 -2 -12 -10 q6 2 8 6 z" fill="#e0653f"/>'
                                      '<path d="M48 40 q10 -2 12 -10 q-6 2 -8 6 z" fill="#e0653f"/>')
    if kind == "drip":        return '<path d="M24 52 q2 8 4 0 z M40 52 q2 8 4 0 z" fill="#57c56a"/>'
    if kind == "flame":       return '<path d="M32 4 q8 8 2 16 q6 -2 4 -10 q4 6 -2 14 l-8 0 q-6 -12 2 -20 z" fill="#ffd36a"/>'
    if kind == "spike_ice":   return ('<g fill="#d3f1ff">'
                                      '<path d="M22 14 l4 -12 l4 12 z"/><path d="M34 14 l4 -14 l4 14 z"/></g>')
    if kind == "spike_rock":  return ('<g fill="#9a8f7f">'
                                      '<path d="M20 18 l4 -10 l4 10 z"/><path d="M34 16 l5 -12 l5 12 z"/></g>')
    if kind == "leaf":        return '<path d="M32 6 q10 4 6 16 q-10 -2 -6 -16 z" fill="#7ac35a"/>'
    if kind == "ears_sharp":  return '<path d="M18 12 l-3 -12 l10 8 z M46 12 l3 -12 l-10 8 z" fill="#3b3550"/>'
    return ""


def enemy(spec):
    color, belly, angry, feat = spec
    body = feature(feat, color) + blob(color, belly, angry=angry)
    return svg(64, 64, body)


# --- Bosses: bigger blobs with crowns/horns ---------------------------------
BOSS_SPECS = {
    "crow_king":          ("#2f3346", "#1f2230", "crown"),
    "ice_dragon":         ("#4aa9d6", "#cfeeff", "horns"),
    "mechanical_owl":     ("#7d8493", "#c9ced8", "antenna"),
    "forest_guardian":    ("#3f8a34", "#a7e08a", "leaf_crown"),
    "shadow_wizard":      ("#40365c", "#0f0d18", "hat"),
    "sky_kraken":         ("#5566c4", "#b9c4ff", "tentacles"),
    "crystal_titan":      ("#9b7fd4", "#e6dbff", "shards"),
    "dark_emperor_raven": ("#1a1a24", "#3a1030", "crown_dark"),
}


def boss_feature(kind):
    if kind == "crown":      return '<path d="M40 26 l6 -14 l6 10 l6 -12 l6 14 z" fill="#ffcf3f"/>'
    if kind == "crown_dark": return '<path d="M36 22 l7 -16 l7 12 l7 -14 l7 16 z" fill="#c0392b"/><circle cx="57" cy="6" r="3" fill="#ffdd55"/>'
    if kind == "horns":      return '<path d="M40 24 l-8 -18 l4 18 z M84 24 l8 -18 l-4 18 z" fill="#eaf7ff"/>'
    if kind == "antenna":    return '<line x1="62" y1="18" x2="62" y2="2" stroke="#c9ced8" stroke-width="4"/><circle cx="62" cy="2" r="5" fill="#ff5a5a"/>'
    if kind == "leaf_crown": return '<g fill="#7ac35a"><path d="M44 22 q8 -14 16 -4 z"/><path d="M80 22 q-8 -14 -16 -4 z"/></g>'
    if kind == "hat":        return '<path d="M40 22 l22 -20 l22 20 z" fill="#2a2340"/><circle cx="62" cy="4" r="4" fill="#ffd23f"/>'
    if kind == "tentacles":  return ('<g stroke="#5566c4" stroke-width="6" stroke-linecap="round" fill="none">'
                                     '<path d="M46 92 q-6 12 -14 14"/><path d="M62 96 q0 12 0 16"/><path d="M78 92 q6 12 14 14"/></g>')
    if kind == "shards":     return '<g fill="#e6dbff"><path d="M44 20 l4 -16 l4 16 z"/><path d="M62 16 l5 -14 l5 14 z"/><path d="M80 20 l4 -16 l4 16 z"/></g>'
    return ""


def boss(spec):
    color, belly, feat = spec
    w = h = 128
    cx, cy = w / 2, h / 2 + 8
    parts = [boss_feature(feat)]
    parts.append(f'<ellipse cx="{cx}" cy="{cy}" rx="46" ry="42" fill="{color}"/>')
    parts.append(f'<ellipse cx="{cx}" cy="{cy+10}" rx="28" ry="24" fill="{belly}"/>')
    parts.append(eyes(cx, cy - 8, r=9, sp=20, angry=True))
    parts.append(f'<path d="M{cx-14} {cy+18} q14 12 28 0" stroke="#111" stroke-width="3" fill="none"/>')
    return svg(w, h, "".join(parts))


# --- Collectibles -----------------------------------------------------------
def star_pts(cx, cy, r, ir):
    import math
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else ir
        pts.append(f"{cx+rr*math.cos(ang):.1f},{cy+rr*math.sin(ang):.1f}")
    return " ".join(pts)


COLLECTIBLES = {
    "coin":          '<circle cx="16" cy="16" r="13" fill="#ffcf3f" stroke="#e0a71e" stroke-width="2"/><circle cx="16" cy="16" r="7" fill="#ffe28a"/>',
    "star":          f'<polygon points="{star_pts(16,16,13,6)}" fill="#ffe14d" stroke="#e0b81e" stroke-width="1.5"/>',
    "diamond":       '<polygon points="16,2 29,13 16,30 3,13" fill="#5fe0ff" stroke="#2ea9cf" stroke-width="1.5"/><polygon points="16,2 29,13 16,13" fill="#a8f0ff"/>',
    "magic_fish":    '<ellipse cx="14" cy="16" rx="11" ry="7" fill="#6ac6ff"/><polygon points="24,16 31,10 31,22" fill="#3aa0e0"/><circle cx="9" cy="14" r="2" fill="#123"/>',
    "golden_yarn":   '<circle cx="16" cy="16" r="12" fill="#f4c542"/><path d="M6 16 q10 -8 20 0 M6 16 q10 8 20 0 M16 4 q-8 12 0 24" stroke="#c99a1e" stroke-width="1.5" fill="none"/>',
    "ancient_scroll":'<rect x="6" y="7" width="20" height="18" rx="2" fill="#e8d9a8"/><line x1="10" y1="12" x2="22" y2="12" stroke="#a58b4f" stroke-width="1.5"/><line x1="10" y1="16" x2="22" y2="16" stroke="#a58b4f" stroke-width="1.5"/><line x1="10" y1="20" x2="18" y2="20" stroke="#a58b4f" stroke-width="1.5"/>',
    "hidden_key":    '<circle cx="11" cy="12" r="7" fill="none" stroke="#ffd23f" stroke-width="3"/><rect x="14" y="16" width="3" height="12" fill="#ffd23f"/><rect x="17" y="22" width="5" height="3" fill="#ffd23f"/>',
    "treasure_chest":'<rect x="4" y="12" width="24" height="14" rx="2" fill="#8a5a2b"/><path d="M4 12 q12 -8 24 0" fill="#a56b33"/><rect x="14" y="15" width="4" height="6" fill="#ffd23f"/>',
    "pet":           '<circle cx="16" cy="18" r="10" fill="#ff9ec4"/><circle cx="11" cy="10" r="4" fill="#ff9ec4"/><circle cx="21" cy="10" r="4" fill="#ff9ec4"/>' + eyes(16, 17, r=3, sp=6),
}


# --- Power-ups: colored glowing badges with a symbol ------------------------
POWERUPS = {
    "wing_upgrade":   ("#8ad0ff", "W"), "shield": ("#4fc3f7", "S"),
    "health_heart":   ("#ff6b81", "♥"), "extra_life": ("#ff9ec4", "+1"),
    "speed_boots":    ("#7ed957", ">>"), "magnet": ("#e0554f", "U"),
    "coin_multiplier":("#ffcf3f", "x2"), "invincibility": ("#ffd23f", "*"),
    "mini_lachu":     ("#f6952e", "sm"), "giant_lachu": ("#f6952e", "BIG"),
    "rocket_wings":   ("#b48cff", "^"),
}


def powerup(color, symbol):
    body = (f'<circle cx="16" cy="16" r="14" fill="{color}" opacity="0.35"/>'
            f'<circle cx="16" cy="16" r="10" fill="{color}"/>'
            f'<text x="16" y="20" font-family="sans-serif" font-size="9" font-weight="bold" '
            f'fill="#fff" text-anchor="middle">{symbol}</text>')
    return svg(32, 32, body)


def projectile(color):
    return svg(24, 24, f'<circle cx="12" cy="12" r="9" fill="{color}"/><circle cx="12" cy="12" r="4" fill="#fff" opacity="0.8"/>')


def write(path, content):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(content)


def main():
    write(os.path.join(BASE, "characters", "lachu.svg"), lachu())
    for name, spec in ENEMY_SPECS.items():
        write(os.path.join(BASE, "enemies", f"{name}.svg"), enemy(spec))
    for name, spec in BOSS_SPECS.items():
        write(os.path.join(BASE, "bosses", f"{name}.svg"), boss(spec))
    for name, body in COLLECTIBLES.items():
        write(os.path.join(BASE, "collectibles", f"{name}.svg"), svg(32, 32, body))
    for name, (color, sym) in POWERUPS.items():
        write(os.path.join(BASE, "powerups", f"{name}.svg"), powerup(color, sym))
    write(os.path.join(BASE, "projectiles", "energy_ball.svg"), projectile("#eaf6ff"))
    write(os.path.join(BASE, "projectiles", "enemy_shot.svg"), projectile("#ff6b6b"))
    total = 1 + len(ENEMY_SPECS) + len(BOSS_SPECS) + len(COLLECTIBLES) + len(POWERUPS) + 2
    print(f"Generated {total} original sprite SVGs under {os.path.relpath(BASE)}")


if __name__ == "__main__":
    main()
