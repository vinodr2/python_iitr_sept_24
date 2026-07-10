#!/usr/bin/env bash
# Build a signed Release APK for Lachu's Sky Adventure.
#
# Prerequisites (see docs/BUILD.md for full setup):
#   * Godot 4.3 headless binary on PATH as `godot`
#   * Android export templates installed for this Godot version
#   * Android SDK + JDK 17, and ANDROID_HOME set
#   * A release keystore; supply credentials via environment variables below.
#
# Usage:
#   export LACHU_KEYSTORE=/abs/path/release.keystore
#   export LACHU_KEYSTORE_USER=lachu
#   export LACHU_KEYSTORE_PASS=********       # keystore + key password
#   ./scripts/build_apk.sh
#
# Secrets are read from the environment ONLY — never hard-coded (SECURITY.md).
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="$PROJECT_DIR/build"
PRESET="Android"
APK="$OUT_DIR/lachus-sky-adventure.apk"

mkdir -p "$OUT_DIR"

: "${LACHU_KEYSTORE:?Set LACHU_KEYSTORE to your release keystore path}"
: "${LACHU_KEYSTORE_USER:?Set LACHU_KEYSTORE_USER}"
: "${LACHU_KEYSTORE_PASS:?Set LACHU_KEYSTORE_PASS}"

echo ">> Building release APK -> $APK"
godot --headless --path "$PROJECT_DIR" \
  --export-release "$PRESET" "$APK" \
  --android-keystore-release "$LACHU_KEYSTORE" \
  --android-keystore-release-user "$LACHU_KEYSTORE_USER" \
  --android-keystore-release-password "$LACHU_KEYSTORE_PASS" \
  2>&1 | tee "$OUT_DIR/build_apk.log"

echo ">> Done. Artifact: $APK"
