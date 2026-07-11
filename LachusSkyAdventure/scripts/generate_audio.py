#!/usr/bin/env python3
"""Original procedural audio generator for Lachu's Sky Adventure.

Synthesizes ORIGINAL sound effects and short looping music beds using only the
Python standard library (no external audio, no copyrighted samples). Output is
16-bit mono WAV:
  * SFX  -> assets/audio/sfx/<name>.wav   (tiny one-shots)
  * Music-> assets/audio/music/<name>.wav (short chiptune loops; AudioManager
            enables seamless looping at runtime)

Run:  python3 scripts/generate_audio.py

These are deliberately simple "programmer audio" — pleasant and functional so
the game ships with sound. Replace with composed tracks later (SOUND_MANIFEST).
"""

import math
import os
import struct
import wave

SR = 22050
SFX_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio", "sfx")
MUSIC_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio", "music")


# --- low-level synthesis ----------------------------------------------------
def _osc(freq, t, shape):
    ph = (t * freq) % 1.0
    if shape == "sine":
        return math.sin(2 * math.pi * ph)
    if shape == "square":
        return 1.0 if ph < 0.5 else -1.0
    if shape == "tri":
        return 4 * abs(ph - 0.5) - 1.0
    if shape == "saw":
        return 2 * ph - 1.0
    return 0.0


def tone(freq, dur, shape="square", vol=0.5, attack=0.005, decay=0.03):
    n = int(dur * SR)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        env = 1.0
        if t < attack:
            env = t / attack
        rel = dur - t
        if rel < decay:
            env = min(env, rel / decay)
        out[i] = _osc(freq, t, shape) * vol * env
    return out


def noise(dur, vol=0.5, decay=0.06):
    import random
    rng = random.Random(1234)
    n = int(dur * SR)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        env = max(0.0, 1.0 - t / dur)
        env *= env
        out[i] = (rng.uniform(-1, 1)) * vol * env
    return out


def sweep(f0, f1, dur, shape="square", vol=0.5):
    n = int(dur * SR)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = f0 + (f1 - f0) * (t / dur)
        phase += f / SR
        ph = phase % 1.0
        env = min(1.0, (dur - t) / 0.03) if (dur - t) < 0.03 else 1.0
        val = (1.0 if ph < 0.5 else -1.0) if shape == "square" else math.sin(2 * math.pi * ph)
        out[i] = val * vol * env
    return out


def mix(*tracks):
    n = max((len(t) for t in tracks), default=0)
    out = [0.0] * n
    for t in tracks:
        for i, s in enumerate(t):
            out[i] += s
    return out


def seq(segments):
    """Concatenate a list of sample-lists."""
    out = []
    for s in segments:
        out.extend(s)
    return out


def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0) or 1.0
    norm = 0.9 / peak if peak > 0.9 else 1.0
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        for s in samples:
            v = int(max(-1.0, min(1.0, s * norm)) * 32767)
            frames += struct.pack("<h", v)
        w.writeframes(bytes(frames))


# --- musical helpers --------------------------------------------------------
A4 = 440.0
def note(semis_from_a4, dur, shape="square", vol=0.4):
    return tone(A4 * (2 ** (semis_from_a4 / 12.0)), dur, shape, vol)

# scale degrees (semitone offsets) for a bright major-ish feel
MAJOR = [0, 2, 4, 7, 9]           # pentatonic major, always pleasant
MINOR = [0, 3, 5, 7, 10]          # pentatonic minor, spookier


def music_loop(root, scale, tempo=120, bars=2, shape="square", seed=0, bass=True):
    import random
    rng = random.Random(seed)
    beat = 60.0 / tempo
    steps = bars * 8                 # eighth notes
    mel = []
    for i in range(steps):
        deg = scale[rng.randrange(len(scale))] + 12 * rng.choice([0, 0, 1])
        mel.append(note(root + deg, beat / 2, shape, 0.32))
    melody = seq(mel)
    if bass:
        bass_line = []
        for i in range(bars * 4):
            deg = scale[0] + rng.choice([0, 0, 7, -5])
            bass_line.append(note(root + deg - 12, beat, "tri", 0.35))
        return mix(melody, seq(bass_line))
    return melody


# --- SFX bank ---------------------------------------------------------------
def build_sfx():
    return {
        "jump":         sweep(320, 720, 0.16, vol=0.5),
        "dash":         sweep(600, 200, 0.14, "square", 0.45),
        "shoot":        sweep(880, 500, 0.10, "square", 0.4),
        "coin":         seq([note(12, 0.06, "square", 0.5), note(19, 0.09, "square", 0.5)]),
        "gem":          seq([note(16, 0.06), note(23, 0.06), note(28, 0.12)]),
        "pickup":       seq([note(7, 0.05), note(14, 0.08)]),
        "pet":          seq([note(9, 0.08, "sine", 0.5), note(4, 0.12, "sine", 0.5)]),
        "treasure":     seq([note(0, 0.08), note(4, 0.08), note(7, 0.08), note(12, 0.16)]),
        "powerup":      seq([note(0, 0.06), note(7, 0.06), note(12, 0.06), note(16, 0.14)]),
        "purchase":     seq([note(7, 0.07), note(14, 0.12)]),
        "enemy_hit":    noise(0.10, 0.5),
        "enemy_defeat": mix(sweep(400, 120, 0.22, "square", 0.4), noise(0.22, 0.3)),
        "player_hit":   mix(sweep(300, 90, 0.20, "saw", 0.5), noise(0.12, 0.3)),
        "player_die":   sweep(400, 60, 0.6, "tri", 0.5),
        "shield_break": mix(noise(0.18, 0.4), sweep(700, 300, 0.18, "square", 0.3)),
        "energy_empty": sweep(240, 120, 0.18, "sine", 0.4),
        "boss_roar":    mix(sweep(140, 60, 0.7, "saw", 0.5), noise(0.7, 0.25)),
        "level_clear":  seq([note(0, 0.1), note(4, 0.1), note(7, 0.1), note(12, 0.25)]),
        "victory":      seq([note(0, 0.12), note(7, 0.12), note(12, 0.12), note(16, 0.12), note(19, 0.3)]),
        "level_up":     seq([note(7, 0.08), note(12, 0.08), note(19, 0.18)]),
        "achievement":  seq([note(12, 0.08), note(16, 0.08), note(19, 0.2)]),
        "ui_click":     note(24, 0.04, "square", 0.35),
        "error":        seq([note(-2, 0.09, "saw", 0.4), note(-5, 0.14, "saw", 0.4)]),
    }


# --- Music bank: one short loop per world + states --------------------------
def build_music():
    # (root offset from A4, scale, tempo, seed)
    worlds = {
        "menu":          (-5, MAJOR, 96,  1),
        "world_meadows": (0,  MAJOR, 120, 2),
        "world_forest":  (-2, MAJOR, 112, 3),
        "world_river":   (2,  MAJOR, 124, 4),
        "world_snow":    (5,  MAJOR, 104, 5),
        "world_ice":     (3,  MINOR, 108, 6),
        "world_desert":  (-4, MAJOR, 128, 7),
        "world_temple":  (-7, MINOR, 100, 8),
        "world_volcano": (-9, MINOR, 132, 9),
        "world_sky":     (7,  MAJOR, 118, 10),
        "world_cloud":   (9,  MAJOR, 110, 11),
        "world_haunted": (-8, MINOR, 92,  12),
        "world_factory": (-3, MINOR, 136, 13),
        "world_dark":    (-10, MINOR, 96, 14),
        "world_crystal": (4,  MAJOR, 114, 15),
        "world_palace":  (0,  MAJOR, 100, 16),
        "boss":          (-9, MINOR, 140, 17),
        "victory":       (0,  MAJOR, 120, 18),
        "game_over":     (-7, MINOR, 76,  19),
    }
    out = {}
    for name, (root, scale, tempo, seed) in worlds.items():
        shape = "tri" if scale is MINOR else "square"
        out[name] = music_loop(root, scale, tempo, bars=2, shape=shape, seed=seed)
    return out


def main():
    sfx = build_sfx()
    for name, samples in sfx.items():
        write_wav(os.path.join(SFX_DIR, f"{name}.wav"), samples)
    music = build_music()
    for name, samples in music.items():
        write_wav(os.path.join(MUSIC_DIR, f"{name}.wav"), samples)
    print(f"Generated {len(sfx)} SFX and {len(music)} music loops.")


if __name__ == "__main__":
    main()
