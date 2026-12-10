# Asset credits

List every third-party mesh, texture, audio clip, and font used under `client/assets/` (and feature-local asset folders). Prefer CC0 / MIT / Apache 2.0. No secrets. No banned IP terms (`scripts/banned_terms.txt`).

| Asset path | Source | License | Author | Notes |
|---|---|---|---|---|
| `sfx/muzzle_silent.tres` | Generated in-repo (silent PCM) | CC0 (studio) | Sunscorch | Placeholder; replace with CC0 muzzle |
| `sfx/ui_click_silent.tres` | Generated in-repo (silent PCM) | CC0 (studio) | Sunscorch | Placeholder; replace with CC0 UI click |

When adding an asset: fill a row, keep original license text if required, and run `python3 scripts/check_banned_terms.py`.

## Placeholders (Phase 2)

| Asset | Source | License |
|---|---|---|
| `textures/sand_albedo.png` | Procedural stub generated in-repo | CC0 (studio) |
| `sfx/muzzle_silent.tres` | Silent `AudioStreamWAV` (~0.1 s @ 22.05 kHz) | CC0 (studio) |
| `sfx/ui_click_silent.tres` | Silent `AudioStreamWAV` (~0.1 s @ 22.05 kHz) | CC0 (studio) |
| SFX / VO (real clips) | Pending CC0 / ElevenLabs (BUILD_GUIDE) | — |
