#!/usr/bin/env bash
# Build a signed Release Android App Bundle (.aab) for Play Store upload.
# See build_apk.sh for prerequisites; this uses the "Android AAB" preset.
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="$PROJECT_DIR/build"
PRESET="Android AAB"
AAB="$OUT_DIR/lachus-sky-adventure.aab"

mkdir -p "$OUT_DIR"

: "${LACHU_KEYSTORE:?Set LACHU_KEYSTORE to your release keystore path}"
: "${LACHU_KEYSTORE_USER:?Set LACHU_KEYSTORE_USER}"
: "${LACHU_KEYSTORE_PASS:?Set LACHU_KEYSTORE_PASS}"

echo ">> Building release AAB -> $AAB"
godot --headless --path "$PROJECT_DIR" \
  --export-release "$PRESET" "$AAB" \
  --android-keystore-release "$LACHU_KEYSTORE" \
  --android-keystore-release-user "$LACHU_KEYSTORE_USER" \
  --android-keystore-release-password "$LACHU_KEYSTORE_PASS" \
  2>&1 | tee "$OUT_DIR/build_aab.log"

echo ">> Done. Artifact: $AAB (upload to Google Play Console)"
