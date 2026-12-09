# Sunscorch Discord, as code

`server.json` is the desired state. `apply.py` applies it to a live Discord server (Python 3, standard library only, Discord REST API v10).

**Safe defaults (read this first):**

| Mode | Flag / env | Network | Mutates server? |
|---|---|---|---|
| Validate | `--validate-only` | none | no |
| Dry run (default) | none / `--dry-run` | GET only (needs token) | **no** |
| Export | `--export` | GET only | **no** |
| Apply | `--apply` **and** `DISCORD_APPLY_CONFIRM=1` | GET + writes | yes (human, non-CI) |

- Default is dry run. Bare `python3 apply.py` never creates, updates, or deletes.
- `--apply` alone is not enough: set `DISCORD_APPLY_CONFIRM=1` in the same shell.
- `--apply` is refused when CI env vars are set (`CI`, `GITHUB_ACTIONS`, …). No live Discord apply from CI.
- Never deletes roles, channels, overwrites, or tags; extras report as `unmanaged`.
- Token only from `DISCORD_BOT_TOKEN` (never a CLI flag, file in git, or chat).

Structure and permissions: `docs/gdd/07-liveops-community-compliance.md`.

Applied today: guild settings, roles, categories, channels, permission overwrites, forum tags. Not applied by this script: `state_template` (runtime bot creates `State NNN` / `#state-nnn-chat` when a State opens) and string `automod` notes (design until structured rules land). Phase 2b bot also handles `/link` and weekly gift-code webhooks.

## Owner steps (once)

1. Create the Discord server (or use an empty one). Turn on 2FA for your account.
2. Developer Portal → New Application → Bot. Copy the **bot token** into the password vault only. Never paste it in chat, a file, or git.
3. Invite the bot with Administrator for setup (replace `APP_ID`):
   `https://discord.com/oauth2/authorize?client_id=APP_ID&scope=bot&permissions=8`
4. Enable Developer Mode, right-click the server → Copy Server ID.

## Run

```bash
cd community/discord

# Offline (no token, no network) — CI-safe
python3 apply.py --validate-only
python3 -m unittest test_server_json test_apply_dry_run

# Live dry run (reads guild; mutates nothing)
export DISCORD_BOT_TOKEN=...                 # from vault / Developer Portal; never commit
export DISCORD_GUILD_ID='<guild-snowflake>'   # or pass --guild <id>
python3 apply.py                             # default = dry run
python3 apply.py --dry-run                   # explicit alias
python3 apply.py --export > /tmp/live.json   # live guild in server.json shape

# Mutate (human only; never from CI)
DISCORD_APPLY_CONFIRM=1 python3 apply.py --apply
```

Re-running apply is safe: a second confirmed `--apply` should report no creates/updates for managed objects. Order: roles → categories → bootstrap text channels Community needs → guild settings (enables Community) → remaining channels → overwrites → forum tags.

## Notes

- After setup, drop Administrator from the bot role if you want least privilege; re-invite with Admin for later applies, or keep the permissions the dry run reports as missing.
- Agents and CI must use `--validate-only` / unit tests only. Do not set `DISCORD_APPLY_CONFIRM` in automation.
