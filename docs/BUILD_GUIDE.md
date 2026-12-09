# Build Guide: Tools, Connections, Accounts, Downloads and Reviews

Everything we need to build and run Sunscorch, how each piece gets built, and who sets it up. Checked December 2026. Tick items in `STATUS.md`, not here.

Legend: **[N]** Nimish does it (needs a human: payment, legal identity, 2FA). **[E]** the other engineer. **[C]** Claude does it once access exists.

## 1. How the work gets built

| Area | How it is built | Main tools |
|---|---|---|
| Design docs, plans | Claude (Opus) writes `docs/plans/<feature>.md` before code for critical systems; humans review in PRs | Claude Code, GitHub |
| Infrastructure | Terraform/OpenTofu in `infra/terraform`, applied by GitHub Actions with OIDC; humans approve `apply` | OpenTofu, GitHub Actions, AWS, Cloudflare |
| Backend | Go Nakama runtime modules + Go frontier services, Docker images to ECR, deployed to ECS by Actions | Go 1.23+, Nakama 3.42+, Docker, golang-migrate |
| Client | Godot 4.8-rc3 project in `client/`. Claude writes `.gd`/`.tscn`/`.tres` text files directly; a human or Remote Control session runs the editor for visual checks | Godot 4.8-rc3, Godot MCP (optional), Xcode, Android Studio |
| 3D art | Blender modeling/LOD/`.glb` export, CC0 kits as a base | Blender 4.x/5.x, Blender MCP (optional) |
| Audio | ElevenLabs VO, CC0/CC-BY SFX, Sonniss | ElevenLabs, Audacity/Reaper |
| Website | Static site generator (Python `build.py`) + GSAP + three.js, Cloudflare Pages + Functions, same pattern as Gamehost's Cobble site | Python 3, Node 22 (tests), Wrangler/`cf` CLI |
| Discord | `community/discord/server.json` desired state + idempotent `apply.py` (Gamehost pattern) | Discord bot token, Python 3 |
| CI | GitHub Actions: lint, tests, banned-terms check, IaC scans, image builds, Godot headless export | GitHub Actions |

### Why most "MCP pipeline" steps run through git and CI instead of live MCP calls

The brief asked Claude to provision and operate everything live through MCP servers. We keep MCPs for **reading, inspecting and one-off ops**, but every lasting change goes through a reviewed PR and CI:

- Infra changes via Terraform PRs (the brief's own rule: no untracked resources).
- Discord via the desired-state JSON (same reason).
- Godot scenes and scripts are text; Claude edits them in git and CI exports builds headless.

That makes work reproducible, reviewable by the second engineer, and independent of any one chat session.

## 2. MCP connections and Claude tools

| Connection | Needed for | Status now | Action |
|---|---|---|---|
| GitHub (repo access) | Everything | **Connected** (Sunscorched + gamehost-platform read) | none |
| Cloudflare MCP | Inspect zones, R2, Pages, WAF; debug | **Connected** in this project | Confirm it points at the right Cloudflare account [N] |
| Figma | UI mockups, store screenshots, website design | **Available** | Use in Phase 3 for UI kit [C] |
| AWS MCP (official, remote) | Read-only inspection, docs, cost checks, debugging | Not connected | Connect in Phase 2 with a **read-only** role [N] |
| Discord | Server setup | No official connector | Not needed: `apply.py` + bot token as a GitHub secret. Optional: Claude's Discord channel plugin for chatting with Claude from Discord |
| Godot MCP | Run editor, screenshots, scene inspection | Not connected; local-only tools (e.g. `Coding-Solo/godot-mcp`, `hi-godot/godot-ai`) | Optional. Needs Godot on Nimish's computer + a Remote Control session. Third-party code: security-review before install (R-tools below) |
| Blender MCP | Asset generation | Not connected; local-only (`ahujasid/blender-mcp`) | Optional, same as Godot MCP. Note: it can execute arbitrary Python in Blender; only enable while in use |
| Serena (code index MCP) | Symbol search, references, symbolic edits; saves tokens | **On**: `.mcp.json` in repo; each engineer installs Serena once | `docs/TOKEN_EFFICIENCY.md` setup [N][E] |
| Slack | Team chat | Not needed (see §6) | none |
| Claude Code GitHub Action | AI bug triage PRs, PR review | Not installed | Install Claude GitHub App + Action in Phase 2b [N] |

## 3. Accounts and sign-ups

| # | Service | Cost | Who | Notes |
|---|---|---|---|---|
| 1 | Apple Developer Program | $99/yr | [N] | **Individual** enrollment is fine to start (no company needed; the seller name shown is your legal name). Move to **Organization** (needs a legal entity + free D-U-N-S number, 1-2 weeks) before the public paid launch. Apple supports converting an individual account to an organization. |
| 2 | Google Play Console | $25 once | [N] | Personal accounts (created after Nov 2023) must run a closed test with **at least 12 testers for 14 days** before production access; plan alpha testers for that. Organization accounts (D-U-N-S) skip this. |
| 3 | AWS (Organizations: management, staging, prod) | usage | [N] | Enable IAM Identity Center; hardware MFA on root. |
| 4 | Cloudflare | Free → Pro $25/mo at soft launch; Workers Paid $5/mo | [N] | Already have an account (Cobble). Separate account or at least separate zone for Sunscorch. |
| 5 | Domain `sunscorch.com` (+ `.gg` optional) | ~$10-40/yr | [N] | Check availability; register at Cloudflare Registrar. |
| 6 | GitHub organization | Free / Team $4/user | [N] | Move repo into an org for CODEOWNERS, required reviews, environments. |
| 7 | Discord server + Developer app (bot) | Free | [N] | Bot token into GitHub/Secrets Manager, never chat. |
| 8 | Firebase project (FCM only) | Free | [N] | For Android push; APNs key from Apple account. |
| 9 | Google Cloud project | Free | [N] | Play Developer API service account, Play Integrity, RTDN Pub/Sub. |
| 10 | ElevenLabs | Starter/Creator plan for commercial rights | [N] | Use library or designed voices only. |
| 11 | Adobe account (Mixamo) | Free | [E] | Do not redistribute raw files. |
| 12 | Sonniss GDC bundle | Free | [E] | Keep license PDF. |
| 13 | Freesound.org | Free | [E] | CC0 / CC-BY only. |
| 14 | Password manager (Bitwarden Teams / 1Password) | ~$4-8/user/mo | [N] | All shared credentials. |
| 15 | Resend (website email, already used by Cobble) | Free tier | [N] | Optional: waitlist and account-deletion confirmations. |
| 16 | Trademark search / filing for "Sunscorch" | $250-350/class USPTO | [N] | Search USPTO/EUIPO before store listing; class 9 + 41. |
| 17 | Pen-test vendor | $4-10k | [N] | Before soft launch. |
| 18 | Heroic Labs (optional) | Paid | later | Only if we move to Heroic Cloud / Enterprise. |

## 3a. Whose accounts? (ownership model)

Short answer: **personal identities, company-owned services.** Each person logs in as themselves; the services the game depends on belong to the company, not to one person's private email.

| What | Owned by | How |
|---|---|---|
| GitHub | Each person's **personal** GitHub account, as members of a **GitHub organization** that owns the repos | Create org (e.g. `sunscorch-studio`), transfer `Sunscorched` into it, require 2FA |
| Company email | Role addresses on the game domain: `admin@`, `billing@`, `dev@`, `support@`, `security@` | **Cloudflare Email Routing** (free, forwards to your inboxes) to start; Google Workspace (~$7/user/mo) if you need real mailboxes/shared calendars |
| AWS | Root on `admin@` (hardware MFA, locked away). Daily work via **IAM Identity Center** users, one per person. **No shared IAM users, no access keys** | AWS Organizations: management + staging + prod accounts |
| Cloudflare | Account on `admin@`; each person invited as a **member** with their own login | Roles: both Admin now, narrow later |
| Apple Developer | Individual now (Nimish), then Organization under the company; add the engineer as Admin/Developer in App Store Connect | `billing@` for the Apple account email once org |
| Google Play Console | Developer account on `admin@`; each person invited as a user | |
| Discord | Server owned by Nimish's account (Discord requires a person); bot application owned by a **Developer Team** both of you are in | Developer Portal → Teams |
| ElevenLabs, Firebase/GCP, Resend, domain registrar | `admin@` / `billing@` with invites for each person where supported | |
| Claude | Team plan org; each person their own seat | `docs/claude-team-migration.md` |
| Passwords and recovery codes | **Shared password manager org** (Bitwarden Teams or 1Password Teams), vault "Sunscorch" | Every shared login, recovery code, and root MFA backup lives here |

Rules:

- **2FA everywhere, passkeys or hardware keys preferred.** Recovery codes in the vault, never in email or chat.
- No shared logins for daily work. Shared accounts (root, registrar, Apple) are break-glass only.
- Paid subscriptions on a company card once the company exists.
- **Form an LLC (or local equivalent) before store enrollment as an organization and before taking real money.** It gives liability protection, a D-U-N-S number, company-owned store accounts, and clean IP ownership. Also sign a simple IP assignment / contributor agreement between both engineers and the company. A lawyer or a formation service can handle both; this is not legal advice.
- **Offboarding checklist** (anyone leaving): remove from GitHub org, AWS Identity Center, Cloudflare, App Store Connect, Play Console, Discord staff role and Developer Team, password manager; rotate every secret they could read (`docs/HANDOFF.md` §7).

## 4. Downloads and dependencies

| Item | Version (pin) | Source | License |
|---|---|---|---|
| Godot Engine + export templates | **4.8-rc3** (pin SHA in CI) | godotengine.org / godot-builds | MIT |
| Terrain3D | latest 1.x for Godot 4.6 | github.com/TokisanGames/Terrain3D | MIT |
| EffekseerForGodot4 + Effekseer editor | latest | github.com/effekseer/EffekseerForGodot4 | MIT |
| Nakama Godot client | latest 3.x | github.com/heroiclabs/nakama-godot | Apache 2.0 |
| Godot StoreKit 2 / Google Play Billing / Play Games Services plugins | Godot Foundation maintained | github.com/godotengine (plugin repos) | MIT |
| Sign in with Apple plugin | vetted community plugin | Godot Asset Library | check |
| Nakama server | 3.42.x | heroiclabs/nakama Docker image | Apache 2.0 |
| nakama-common (Go runtime) | match server | github.com/heroiclabs/nakama-common | Apache 2.0 |
| PostgreSQL | 16 (local Docker; RDS in cloud) | | PostgreSQL |
| Valkey | 8.x (local Docker) | valkey.io | BSD |
| golang-migrate | latest | github.com/golang-migrate/migrate | MIT |
| OpenTofu | ≥ 1.10 | opentofu.org | MPL 2.0 |
| tflint, checkov or trivy, gitleaks | latest | GitHub | Apache/MIT |
| Blender | 4.x LTS / 5.x | blender.org | GPL (output assets are ours) |
| Xcode (Mac required for iOS export) | latest | Apple | |
| Android Studio + SDK/NDK, JDK 17 | per Godot 4.6 docs | Google | |
| Asset kits | Kenney, Quaternius, Poly Haven | their sites | CC0 |
| Serena | 2.1.0 | `uv tool install -p 3.13 serena-agent==2.1.0` | GPL-3.0 (dev tool only) |
| uv | latest | docs.astral.sh/uv | MIT/Apache |

Rule: every third-party plugin gets a pinned version, a checksum in `client/addons/VERSIONS.md`, and a quick review (who maintains it, last release, open security issues).

## 5. Hardware

- A Mac (Apple Silicon) is **required** for iOS builds/signing (or a macOS CI runner, GitHub `macos-14`, billed per minute).
- Reference test devices: 1 low-end Android (≈ Snapdragon 6-series, 4 GB), 1 mid Android, iPhone 11 or SE 3, 1 current iPhone. Firebase Test Lab for wider coverage.

## 6. Do we need Slack?

**No, not now.** Discord already hosts the community; a private STAFF category (`#staff-chat`, `#ops-alerts`, `#ai-triage-logs`) covers a 2-person team, and alarms already route there. GitHub issues/PRs + `STATUS.md` cover task tracking. Revisit Slack only if you hire, need Slack Connect with partners, or want to search work chat from Claude (Claude Team includes a Slack connector).

## 7. Claude Team premium seats: what you get, and what you don't

Checked on Anthropic's Team plan page (Dec 2026):

- Team needs **at least 2 members**. Standard seat $25/mo ($20 annual), **Premium seat $125/mo ($100 annual)**; premium gives ~6.25x Pro usage per session (standard 1.25x). Seats can be mixed.
- Included: Claude Code, Projects, connectors (Google Drive/Gmail/Calendar, GitHub, **Microsoft 365**, Slack), enterprise search, SSO/domain capture, admin roles, spend caps, monthly API credits.
- **Not included:** Microsoft 365 licenses, Azure credits, or AWS credits. The M365 connector only lets Claude read/search your M365 data if you already pay for M365.
- So: Team does not replace AWS. Moving to Azure would not save money via Claude. Stay on AWS + Cloudflare as planned.
- Worth it if both of you use Claude Code daily on this repo (premium for the heavy user, standard for the other). Startup cloud credits are a separate route: AWS Activate (up to $100k for eligible startups via partners), Cloudflare for Startups, Google for Startups. Worth applying once the company exists.

## 8. Security reviews

The full list (R1-R10) is in `docs/security.md` §10. Extra review for tools:

- **R-tools:** before installing any local MCP server or Godot/Blender plugin, check maintainer, stars/activity, open issues, what it can execute, and pin a version. Godot MCP and Blender MCP both execute code on the host; enable only during a session.
