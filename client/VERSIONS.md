# Client addon version pins

Third-party Godot plugins live under `addons/`. Every plugin must be pinned here with version, source URL, license, and checksum before it ships in a build. Review maintainer, release activity, and open security issues first (`docs/BUILD_GUIDE.md` R-tools).

| Addon | Version | Source | License | Checksum (sha256) | Notes |
|---|---|---|---|---|---|
| *(none yet)* | — | — | — | — | Phase 2 scaffold; pins land with first addon PR |

Planned (not vendored yet):

| Addon | Planned pin | Purpose |
|---|---|---|
| Terrain3D | 1.x for Godot **4.8** | World map / outpost backdrop only |
| EffekseerForGodot4 | latest compatible with 4.8 | VFX |
| nakama-godot | 3.x (verify 4.8) | Session / RPC / socket client |
| StoreKit 2 / Play Billing / Play Games | Godot Foundation | Mobile IAP + auth |
