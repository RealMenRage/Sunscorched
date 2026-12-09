# Client addon version pins

Third-party Godot plugins live under `addons/`. Every plugin must be pinned here with version, source URL, license, and checksum **before** it is vendored or ships in a build. Do not commit large binaries (or any addon tree) without a sha256 row below. Review maintainer, release activity, and open security issues first (`docs/BUILD_GUIDE.md` R-tools).

| Addon | Version | Source | License | Checksum (sha256) | Notes |
|---|---|---|---|---|---|
| *(none vendored)* | — | — | — | — | Phase 2: HTTP REST stub in `core/net/nakama_client.gd` talks to local Nakama without the addon |

## nakama-godot pin plan (Godot 4.6 → 4.8)

Target client: Godot **4.8** (engine pin today remains `4.6.stable` in `.godot-version` until a separate bump PR). nakama-godot **3.x** is the Godot 4 line (`master`; Godot 3 lives on `godot-3`).

| Field | Planned pin |
|---|---|
| Addon | `com.heroiclabs.nakama` from [heroiclabs/nakama-godot](https://github.com/heroiclabs/nakama-godot) |
| Version | **v3.4.0** (latest 3.x release as of 2026-12-09) |
| Asset | `https://github.com/heroiclabs/nakama-godot/releases/download/v3.4.0/nakama-3.4.0.zip` |
| License | Apache-2.0 |
| sha256 | `540c7ff3556ef114188b93750626fe93cd5e5d151c5850061eb7a163ba7c6f3e` |
| Size | ~88 KiB (GDScript-only zip; no native `.so` / `.dll` in the release asset) |
| Godot | Declared `4.0+`. Compatible path for **4.8** (verify editor import on 4.8-rc/stable before vendoring). Server: Nakama **3.42.x** (local compose). |
| Install | Extract into `client/` so files land at `addons/com.heroiclabs.nakama/`. Autoload `Nakama.gd` only after the pin PR. Point `NakamaClient.transport = "addon"`. |
| Do not vendor yet | Keep `addons/` empty of nakama until a PR copies the zip contents **and** leaves this checksum row intact. Re-hash if the upstream asset changes. |

Until the addon is vendored, `NakamaClient` uses `transport = "http_rest"`: device authenticate + `/v2/rpc/{id}?unwrap=true` against `backend/docker-compose.yml` (`127.0.0.1:7350`, server key `defaultkey`).

## Other planned pins (not vendored)

| Addon | Planned pin | Purpose |
|---|---|---|
| Terrain3D | 1.x for Godot 4.6/4.8 | World map / outpost backdrop only |
| EffekseerForGodot4 | latest compatible with engine pin | VFX |
| StoreKit 2 / Play Billing / Play Games | Godot Foundation | Mobile IAP + auth |
