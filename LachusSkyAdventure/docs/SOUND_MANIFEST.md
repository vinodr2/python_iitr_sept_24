# Sound Manifest

All audio is **placeholder / not-yet-authored**. `AudioManager` loads streams
lazily and **no-ops silently** when a file is missing, so the game runs
correctly without audio. Drop original or royalty-free files at the paths below
to bring the soundscape to life — **no copyrighted audio may be used**.

## Where files go
- Music: `assets/audio/music/<name>.ogg` (looping OGG Vorbis)
- SFX: `assets/audio/sfx/<name>.wav` (short WAV)

Names below are exactly what the code requests via
`EventBus.request_music` / `request_sfx`.

## Music (one theme per world + states)
| Track name | Used for |
|-----------|----------|
| `menu` | Main menu |
| `world_meadows` | Green Meadows (levels 1–10) |
| `world_forest` | Whispering Forest |
| `world_river` | River & Waterfalls |
| `world_snow` | Snowfields |
| `world_ice` | Ice Caves |
| `world_desert` | Golden Desert |
| `world_temple` | Ancient Temple |
| `world_volcano` | Volcano |
| `world_sky` | Sky Islands |
| `world_cloud` | Cloud Kingdom |
| `world_haunted` | Haunted Castle |
| `world_factory` | Mechanical Factory |
| `world_dark` | Dark Realm |
| `world_crystal` | Crystal Expanse |
| `world_palace` | Final Sky Palace |
| `boss` | Any boss level |
| `victory` | Level clear / boss defeat |
| `game_over` | Out of lives |

## Sound effects
| SFX name | Trigger |
|----------|---------|
| `jump` | Jump / double-jump |
| `dash` | Air dash |
| `shoot` | Firing an energy ball |
| `coin`, `gem`, `pickup`, `pet`, `treasure` | Collectibles |
| `powerup`, `purchase` | Power-up pickup / shop buy |
| `enemy_hit`, `enemy_defeat` | Damaging / defeating an enemy |
| `player_hit`, `player_die` | Taking damage / dying |
| `shield_break` | Shield absorbs a hit |
| `energy_empty` | Flight energy depleted |
| `boss_roar` | Boss phase change |
| `level_clear`, `victory` | Completing a level |
| `level_up`, `achievement` | Progression events |
| `ui_click`, `error` | UI feedback |

## Production notes
- Loudness: normalize music to ~ -16 LUFS, SFX to ~ -12 LUFS; keep headroom.
- Keep SFX short (< 1s) — they play through 12 pooled voices.
- Provide a per-world musical motif for cohesion; boss tracks should share a
  recognizable "danger" motif. Victory/menu should be warm and cat-cozy.
- Suggested sources for royalty-free audio: create originals, or use CC0
  libraries — always verify the license permits commercial redistribution.
