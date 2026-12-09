# Lessons and Verified Findings

Facts someone already checked, so no session has to investigate them again. Read the section for your area before investigating. Add a row when you verify something non-obvious (a gotcha, a tool limit, a root cause). Keep each row to one line, and say how it was verified and when.

Format: `finding | how verified | date | area`

## Repo and CI

| Finding | Verified by | Date |
|---|---|---|
| This repo uses Git **SHA-256** object format. `actions/checkout@v4` fails with "couldn't find remote ref"; use the manual checkout step in `.github/workflows/ci.yml` for every new workflow. | CI run on PR #1 failed, then passed with the fix | 2026-12-08 |
| `aquasecurity/trivy-action@0.28.0` tag does not resolve; CI runs Trivy and gitleaks from pinned Docker images instead. | CI logs, PR #1 | 2026-12-08 |
| Claude cloud containers can't reach `registry.opentofu.org`. AWS/random providers can be fetched from `releases.hashicorp.com` into a filesystem mirror; Cloudflare provider can't, so Cloudflare modules are validated in CI only. | Local tofu init attempts | 2026-12-08 |
| GitHub API: a PR author can't be requested as reviewer (HTTP 422); assign instead. | API response | 2026-12-08 |

## Backend

| Finding | Verified by | Date |
|---|---|---|
| Open-source Nakama does not cluster; multi-node is Enterprise / Heroic Cloud. Scale OSS vertically or shard (realm cells). | Heroic Labs forum + docs | 2026-12-08 |
| Nakama 3.42.0 (Nov 2026) adds Go-runtime IAP/subscription validation with refund hooks; 3.40 improved Apple JWS validation. | Nakama release notes | 2026-12-08 |
| ElastiCache Valkey is 20% cheaper (nodes) / 33% cheaper (serverless) than Redis OSS. | AWS Database Blog | 2026-12-08 |
| Some Docker bridges resolve Compose DNS but drop inter-container TCP (Nakama migrate hangs on `postgres:5432`). Workaround: publish Postgres/Valkey host ports + `extra_hosts: host.docker.internal:host-gateway`. | Reproduced on Cloud Agent; host-gateway `psql` OK, bridge TCP timed out | 2026-12-09 |
| Nakama 3.42.0 Go plugins need Go 1.27.3 + `nakama-common` v1.49.0. Prefer `heroiclabs/nakama-pluginbuilder:3.42.0` (`scripts/backend/build_nakama_plugin.sh`). Host `GOTOOLCHAIN=auto -buildmode=plugin` can fail with `internal/goarch` mismatch even when `go version` matches. | Heroic Labs docs; Cloud Agent load failure then pluginbuilder success | 2026-12-09 |
| Nakama HTTP RPC: `?unwrap=true` wants a raw JSON body; without unwrap (or with `http_key`) the body is a JSON-encoded string. | Smoke curl matrix 2026-12-09 | 2026-12-09 |

## Client

| Finding | Verified by | Date |
|---|---|---|
| Godot 4.6 makes Jolt the default 3D physics for new projects. | Godot 4.6 release notes | 2026-12-08 |
| Godot **4.8-rc3** linux.x86_64 SHA-256 is `4282972a954e6e7f332247455d9c1a6e12a1f319ad73a4e908969e5173876f0a`; `Trail3D` exposes `emitting`, `lifetime`, `max_length`, `width`, `color`. | Download archive + ClassDB probe 2026-12-09 | 2026-12-09 |
| Terrain3D mobile support is experimental; Compatibility renderer can't render its albedo (texture arrays). Use PNG/TGA + ETC2/ASTC import. | Terrain3D docs (mobile_web) | 2026-12-08 |
| EffekseerForGodot4 lists Android and iOS as supported; Godot 4.0 is not supported. | Effekseer Godot docs | 2026-12-08 |
| Godot Foundation now maintains Play Billing, Play Games Services and StoreKit 2 plugins. | Godot mobile update, Apr 2026 | 2026-12-08 |
| Serena's GDScript support uses Godot's built-in language server: the editor must be open on `client/`. | Serena docs | 2026-12-08 |
| Headless `--script` smoke should `PackedScene.instantiate()` under the SceneTree root and await `run_started`, not `change_scene_to_file` + fixed sleep — avoids main_scene races and slow deferred boot. | `./client/tools/run_smoke_expedition.sh` on Godot 4.6.stable | 2026-12-09 |
| `ExpeditionBalanceLoader.get_stage(balance, stage_id)` with a non-empty id must not fall back to `stages[0]` or typos pass smoke. | Hardened loader + smoke asserts | 2026-12-09 |

## Website and tools

| Finding | Verified by | Date |
|---|---|---|
| The Gamehost "Cobble" site is **not React**: static HTML from Python `build.py`, GSAP + ScrollTrigger + three.js, Cloudflare Pages + Functions, CSP `'self'` only. | Read `gamehost-platform/website` | 2026-12-08 |
| Workers AI free tier: 10,000 neurons/day; then $0.011 / 1,000 neurons on Workers Paid. | Cloudflare pricing docs | 2026-12-08 |
| Claude Team plan includes no M365/Azure/AWS licenses or credits; M365 is a connector only. | Anthropic Team plan page | 2026-12-08 |
