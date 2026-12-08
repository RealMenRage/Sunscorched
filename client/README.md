# Client (Godot 4.6)

Phase 3. Nothing here yet. Plan: `docs/blueprint/MASTER_BLUEPRINT.md` §3, gameplay in `docs/gdd/02-core-loops.md`, budgets in `docs/plans/perf-budgets.md` (to be written).

Planned layout:

```
client/
  project.godot           # Mobile renderer, Jolt, portrait
  .godot-version          # exact engine version pin
  addons/                 # Terrain3D, Effekseer, nakama-godot, store/auth plugins (pinned, see VERSIONS.md)
  core/                   # pool_manager.gd, net/, telemetry/, config/
  modes/expedition/       # player_rig_controller.gd, wave_spawner.gd, boost_gate.gd, boss/
  modes/minigames/        # convoy_defense/, laser_drilling/, glider_run/
  outpost/  worldmap/  ui/
  assets/                 # .glb, textures (ASTC/ETC2), audio; CREDITS.md
```
