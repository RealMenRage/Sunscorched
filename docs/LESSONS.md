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
| `rpc_bootstrap_guest` stub returns `{session{token,refresh_token,expires_at,refresh_expires_at},account_id,public_uid,needs_link,stub}`; tokens are `stub-access:` / `stub-refresh:` prefixes only — not Nakama JWTs. Live device auth remains `/v2/account/authenticate/device`. | Unit tests + auth.md shape | 2026-12-10 |

## Client

| Finding | Verified by | Date |
|---|---|---|
| nakama-godot **v3.4.0** zip sha256 `540c7ff3556ef114188b93750626fe93cd5e5d151c5850061eb7a163ba7c6f3e` (~88 KiB, GDScript-only, no native libs). Pin plan in `client/VERSIONS.md`; do not vendor without that row. | Downloaded release asset 2026-12-09 | 2026-12-09 |
| Nakama 3.42 device-auth JSON returns `token` + `refresh_token` (no top-level `user_id`); read `uid` from the JWT payload. | curl + Godot smoke vs local compose | 2026-12-09 |
| Godot 4.6 makes Jolt the default 3D physics for new projects. | Godot 4.6 release notes | 2026-12-08 |
| Terrain3D mobile support is experimental; Compatibility renderer can't render its albedo (texture arrays). Use PNG/TGA + ETC2/ASTC import. | Terrain3D docs (mobile_web) | 2026-12-08 |
| EffekseerForGodot4 lists Android and iOS as supported; Godot 4.0 is not supported. | Effekseer Godot docs | 2026-12-08 |
| Godot Foundation now maintains Play Billing, Play Games Services and StoreKit 2 plugins. | Godot mobile update, Apr 2026 | 2026-12-08 |
| Serena's GDScript support uses Godot's built-in language server: the editor must be open on `client/`. | Serena docs | 2026-12-08 |
| Native `Trail3D` is Godot **4.8+**. Never type `Trail3D` in GDScript or put `type="Trail3D"` in `.tscn` while CI/editor pin is 4.6 — use `ClassDB.class_exists` / `ClassDB.instantiate` and GPUParticles fallbacks. | Godot 4.8 docs + 4.6 headless parse | 2026-12-09 |

## Website and tools

| Finding | Verified by | Date |
|---|---|---|
| The Gamehost "Cobble" site is **not React**: static HTML from Python `build.py`, GSAP + ScrollTrigger + three.js, Cloudflare Pages + Functions, CSP `'self'` only. | Read `gamehost-platform/website` | 2026-12-08 |
| Workers AI free tier: 10,000 neurons/day; then $0.011 / 1,000 neurons on Workers Paid. | Cloudflare pricing docs | 2026-12-08 |
| Claude Team plan includes no M365/Azure/AWS licenses or credits; M365 is a connector only. | Anthropic Team plan page | 2026-12-08 |
