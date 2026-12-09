#!/usr/bin/env python3
"""Validate community/discord/server.json shape (no network, no Discord token).

Run from this directory or repo root:

  python3 -m unittest community.discord.test_server_json
  python3 community/discord/test_server_json.py
"""
from __future__ import annotations

import json
import unittest
from pathlib import Path

import apply as discord_apply

HERE = Path(__file__).resolve().parent
SERVER_JSON = HERE / "server.json"

REQUIRED_TOP_KEYS = ("guild", "roles", "categories", "channels", "state_template", "automod")
GUILD_REQUIRED = (
    "name",
    "description",
    "verification_level",
    "explicit_content_filter",
    "default_message_notifications",
    "rules_channel",
    "public_updates_channel",
)
CHANNEL_TYPES = frozenset(discord_apply.CH_TYPES)
ROLE_REQUIRED_NAMES = {
    "Staff",
    "Moderator",
    "Sunscorch Bot",
    "Clan Leader",
    "Linked Rigrunner",
    "Ping: Patch Notes",
    "Ping: Events",
    "Ping: Gift Codes",
}
CATEGORY_REQUIRED_NAMES = {
    "WELCOME & INFO",
    "REWARDS & COMMUNITY",
    "STATES & DIPLOMACY",
    "SUPPORT & BUG TRIAGE",
    "STAFF",
}


def load_spec():
    return json.loads(SERVER_JSON.read_text(encoding="utf-8"))


class TestServerJson(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.spec = load_spec()

    def test_required_top_level_keys(self):
        missing = [k for k in REQUIRED_TOP_KEYS if k not in self.spec]
        self.assertEqual(missing, [], f"server.json missing keys: {missing}")

    def test_guild_keys(self):
        guild = self.spec["guild"]
        missing = [k for k in GUILD_REQUIRED if k not in guild]
        self.assertEqual(missing, [], f"guild missing keys: {missing}")
        self.assertEqual(guild["name"], "Sunscorch")

    def test_roles_shape_and_names(self):
        roles = self.spec["roles"]
        self.assertIsInstance(roles, list)
        self.assertTrue(roles)
        names = {r["name"] for r in roles}
        self.assertTrue(ROLE_REQUIRED_NAMES.issubset(names), names)
        for role in roles:
            self.assertIn("name", role)
            self.assertIn("permissions", role)
            self.assertIsInstance(role["permissions"], list)
            for perm in role["permissions"]:
                self.assertIn(perm, discord_apply.PERM_BITS)

    def test_categories_and_channels(self):
        cats = {c["name"] for c in self.spec["categories"]}
        self.assertTrue(CATEGORY_REQUIRED_NAMES.issubset(cats), cats)
        for ch in self.spec["channels"]:
            self.assertIn(ch["type"], CHANNEL_TYPES)
            self.assertIn(ch["category"], cats)
            self.assertIn("name", ch)

    def test_bug_reports_forum_tags(self):
        bug = next(c for c in self.spec["channels"] if c["name"] == "bug-reports")
        self.assertEqual(bug["type"], "forum")
        tags = bug.get("forum_tags") or []
        for needed in ("crash", "gameplay", "purchase", "account", "visual", "performance"):
            self.assertIn(needed, tags)

    def test_state_template_shape(self):
        st = self.spec["state_template"]
        self.assertIn("role", st)
        self.assertIn("channel", st)
        self.assertIn("{nnn}", st["role"])
        self.assertIn("{nnn}", st["channel"]["name"])
        self.assertEqual(st["channel"]["category"], "STATES & DIPLOMACY")

    def test_automod_is_design_notes(self):
        automod = self.spec["automod"]
        self.assertIsInstance(automod, list)
        self.assertTrue(automod)
        self.assertTrue(all(isinstance(x, str) for x in automod))

    def test_no_secret_looking_values(self):
        raw = SERVER_JSON.read_text(encoding="utf-8")
        lowered = raw.lower()
        for needle in ("bot token", "discord_bot_token", "sk_live_", "Bearer "):
            self.assertNotIn(needle, lowered)
        # Snowflake-looking secrets should not be embedded as tokens.
        self.assertNotRegex(raw, r"(?i)token[\"']?\s*[:=]\s*[\"'][A-Za-z0-9._-]{20,}")

    def test_apply_validate_accepts_current_spec(self):
        discord_apply.validate(self.spec)

    def test_validate_only_cli(self):
        rc = discord_apply.main(["--validate-only", "--config", str(SERVER_JSON)])
        self.assertEqual(rc, 0)


if __name__ == "__main__":
    unittest.main()
