# Sunscorch Discord, as code

`server.json` is the desired state. `apply.py` applies it to a live Discord server (Python 3, standard library only, Discord REST API v10). Dry run by default, never deletes, idempotent (match by name; only drifted fields update; extras report as `unmanaged`). Structure and permissions: `docs/gdd/07-liveops-community-compliance.md`.

Applied today: guild settings, roles, categories, channels, permission overwrites, forum tags. Not applied by this script: `state_template` (runtime bot creates `State NNN` / `#state-nnn-chat` when a State opens) and string `automod` notes (design until structured rules land). Phase 2b bot also handles `/link` and weekly gift-code webhooks.

## Owner steps (once)

1. Create the Discord server (or use an empty one). Turn on 2FA for your account.
2. Developer Portal → New Application → Bot. Copy the **bot token** into the password vault only. Never paste it in chat, a file, or git.
3. Invite the bot with Administrator for setup (replace `APP_ID`):
   `https://discord.com/oauth2/authorize?client_id=APP_ID&scope=bot&permissions=8`
4. Enable Developer Mode, right-click the server → Copy Server ID.

## Run

```bash
export DISCORD_BOT_TOKEN=...          # from vault / Developer Portal; never commit
export DISCORD_GUILD_ID='<guild-snowflake>'  # or pass --guild <id>
cd community/discord
python3 apply.py                      # dry run: create / update / unchanged / unmanaged
python3 apply.py --apply              # mutate the live server
python3 apply.py --export > /tmp/live.json   # live guild in server.json shape
python3 apply.py --validate-only      # schema check only (no network)
python3 -m unittest test_server_json  # validates server.json keys; no network
```

Re-running is safe: a second `--apply` should report no creates/updates for managed objects. Order: roles → categories → bootstrap text channels Community needs → guild settings (enables Community) → remaining channels → overwrites → forum tags.

## Notes

- Token is read from `DISCORD_BOT_TOKEN` only (no CLI flag for the secret).
- `apply.py` never deletes roles, channels, overwrites, or tags.
- After setup, drop Administrator from the bot role if you want least privilege; re-invite with Admin for later applies, or keep the permissions the dry run reports as missing.
