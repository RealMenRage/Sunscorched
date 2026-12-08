# Sunscorch Discord, as code (design)

`server.json` is the desired state (Phase 1 design). In Phase 2 we port `apply.py` from the Gamehost repo's `community/discord/` (standard-library Python, Discord REST v10, dry run by default, never deletes, idempotent) and apply it with a bot token from the password vault. Structure and permissions: `docs/gdd/07-liveops-community-compliance.md`.

Runtime pieces (Phase 2b, backend): the Sunscorch bot creates `State NNN` roles and `#state-nnn-chat` channels from `state_template` when a State opens, handles `/link`, and posts weekly gift codes via webhook.
