# Security

Security posture for *Lachu's Sky Adventure*. This is a single-player,
kid-friendly game, so the threat model centers on **local save integrity and
anti-cheat**, plus preparing for Play-store-grade protections.

## Threat model

| Asset | Threat | Mitigation |
|-------|--------|------------|
| Save files | Editing coins/level/unlocks with a hex/JSON editor | AES encryption + HMAC integrity tag; save rejected if altered |
| Save files | Copying a save between devices/installs | Encryption key derived from a per-install id → non-portable |
| APK | Repackaging / tampering | v2/v3 APK signing; Play Integrity API (roadmap) |
| Logic | Memory editors / speed hacks | Server-authoritative checks are out of scope for offline play; obfuscation + integrity raise the bar |
| Secrets | Leaked signing keys / tokens | No secrets in source; keystore + passwords from env only |

## What is implemented

- **Encrypted saves** — `FileAccess.open_encrypted_with_pass` (AES). Files are
  unreadable and un-hand-editable at rest.
- **Integrity verification** — each payload carries an HMAC-style SHA-256 tag
  over its canonical JSON, keyed by a device-derived secret. On load, the tag
  is recomputed; a mismatch rejects the save (`test_save_manager.gd` covers
  this). This defeats casual "edit the JSON" cheating.
- **Per-install keying** — the encryption pass mixes a static salt with
  `OS.get_unique_id()`, so a save cannot simply be moved onto another device.
- **Schema migration** — older saves are forward-migrated, not blindly trusted.
- **No hard-coded secrets** — signing credentials are read from environment
  variables at build time (`scripts/build_apk.sh`). `.gitignore` blocks
  `*.keystore`, `*.jks`, and credential files.
- **Autosave on background/quit** — reduces loss and reduces the window for
  external file swaps mid-session.

## Important caveat (honest disclosure)

The obfuscation key in `SaveManager` is **derived at runtime and is not a real
cryptographic secret** — a determined attacker with the binary can reconstruct
it. That is acceptable for an offline single-player game: the goal is to stop
*casual* cheating, not nation-state attackers. **Do not** reuse this pattern to
protect real secrets (server tokens, IAP receipts). Those must be validated
server-side.

## Android hardening roadmap

1. **Play Integrity API** — verify app/device integrity server-side before
   honoring cloud saves or leaderboards. The save payload is already a plain
   Dictionary ready to send for attestation.
2. **Code shrinking/obfuscation** — enable R8/ProGuard on the Gradle template
   for release builds; `script_export_mode=2` (compiled bytecode) is set in
   `export_presets.cfg` so GDScript ships compiled, not as source.
3. **Root/emulator detection** — best-effort signal (never a hard block, to
   avoid false positives) before enabling competitive features.
4. **Cloud save reconciliation** — treat the server copy as authoritative for
   any online feature; local saves remain the offline source of truth.
5. **Certificate pinning** — when networking is added for leaderboards/IAP.

## Reporting

Found an issue? Please open a private security advisory rather than a public
issue, and do not include exploit details in public channels.
