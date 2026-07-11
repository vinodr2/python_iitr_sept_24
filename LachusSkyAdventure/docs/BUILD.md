# Build & Release Guide

How to run, test, and produce a signed Android APK / AAB for *Lachu's Sky
Adventure*.

## Prerequisites

| Tool | Version | Notes |
|------|---------|-------|
| Godot Engine | **4.3** (standard build) | Not the .NET/C# build |
| Android export templates | matching 4.3 | Editor → *Manage Export Templates* |
| JDK | 17 | Required by the Android Gradle build |
| Android SDK | platform 34, build-tools 34 | Set `ANDROID_HOME` |
| Python | 3.10+ | For level generation / validation |

In Godot: **Editor → Editor Settings → Export → Android** — set the Android
SDK path and enable the **Gradle build** template
(*Project → Install Android Build Template*).

## Running locally

Open `project.godot` in Godot and press **F5**, or headless:
```bash
godot --path . 
```

## Generate & validate content and assets

```bash
python3 scripts/generate_levels.py     # (re)create the 100 level files
python3 scripts/generate_art.py        # (re)create the 44 original sprite SVGs
python3 scripts/generate_audio.py      # (re)create 23 SFX + 19 music loops
python3 scripts/validate_project.py    # verify all JSON + cross-references
```
The generated art/audio are committed, so a fresh clone already has them; rerun
the scripts only if you change the generators.

## Create a release keystore (one time)

```bash
keytool -genkey -v -keystore release.keystore \
  -alias lachu -keyalg RSA -keysize 2048 -validity 10000
```
Store this file **outside** the repo. It is git-ignored for safety. **Never**
commit keystores or passwords (see `docs/SECURITY.md`).

## Build a signed APK

```bash
export LACHU_KEYSTORE=/abs/path/release.keystore
export LACHU_KEYSTORE_USER=lachu
export LACHU_KEYSTORE_PASS=********
./scripts/build_apk.sh
# -> build/lachus-sky-adventure.apk
```

## Build a signed AAB (for Google Play)

```bash
./scripts/build_aab.sh
# -> build/lachus-sky-adventure.aab  (upload in the Play Console)
```

## Install / test on a device

```bash
adb install -r build/lachus-sky-adventure.apk
```

## Continuous Integration

`.github/workflows/build.yml` validates data, imports the project, and runs the
GUT test suite on every push/PR. **GitHub only runs workflows from the repo
root** — since this project lives in a subfolder, copy the workflow to
`<repo-root>/.github/workflows/` (or move the project to the root) to activate
it. All steps use `working-directory`, so they work from either location.

## Troubleshooting

- **"export templates not found"** — install them for exactly 4.3 in the editor.
- **Gradle/JDK errors** — confirm JDK 17 and `ANDROID_HOME`; re-install the
  Android build template.
- **No sound** — confirm the WAVs exist (`assets/audio/`); rerun
  `scripts/generate_audio.py` if missing. See `docs/SOUND_MANIFEST.md`.
- **Sprites look flat/simple** — expected: art is single-frame generated SVG.
  Replace with multi-frame `SpriteFrames` per `docs/ASSET_MANIFEST.md`.
