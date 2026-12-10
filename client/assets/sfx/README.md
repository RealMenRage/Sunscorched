# SFX placeholders

Phase 2 scaffold uses **silent** `AudioStreamWAV` resources so the SfxPool can prewarm and fire one-shots without beeps or third-party clips.

| File | Id (SfxPool) | Bus | Notes |
|---|---|---|---|
| `muzzle_silent.tres` | `muzzle` | SFX | Replace with CC0 muzzle when art lands |
| `ui_click_silent.tres` | `ui_click` | UI | Replace with CC0 UI click when art lands |

If a `.tres` is missing at runtime, `SfxPool` falls back to a generated silent `AudioStreamWAV` (and documents `AudioStreamGenerator` as an alternate live-silence path). Credit replacements in `../CREDITS.md`. Keep beeps out of CI headless smokes.
