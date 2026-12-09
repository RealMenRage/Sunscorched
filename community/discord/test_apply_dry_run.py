#!/usr/bin/env python3
"""Smoke tests for apply.py safety defaults (no Discord token, no live API).

Covers: dry-run never mutates, DELETE refused, --apply gates, offline validate,
and a mocked dry-run of run_all that only issues GET.

  python3 -m unittest community.discord.test_apply_dry_run
  python3 community/discord/test_apply_dry_run.py
"""
from __future__ import annotations

import io
import json
import os
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

import apply as discord_apply

HERE = Path(__file__).resolve().parent
SERVER_JSON = HERE / "server.json"
GID = "111111111111111111"


def _empty_guild_fixture(spec):
    """Minimal live guild: @everyone only, no channels — dry run plans creates."""
    guild = {
        "id": GID,
        "name": "Other",
        "description": None,
        "verification_level": 0,
        "explicit_content_filter": 0,
        "default_message_notifications": 0,
        "features": [],
        "system_channel_id": None,
        "rules_channel_id": None,
        "public_updates_channel_id": None,
        "safety_alerts_channel_id": None,
    }
    roles = [
        {
            "id": GID,
            "name": "@everyone",
            "permissions": "0",
            "position": 0,
            "managed": False,
            "color": 0,
            "hoist": False,
            "mentionable": False,
        }
    ]
    return guild, roles, []


class FakeHttp:
    """Records HTTP calls; serves GET fixtures; fails if a mutating method slips through."""

    def __init__(self, guild, roles, channels):
        self.guild, self.roles, self.channels = guild, roles, channels
        self.calls = []

    def __call__(self, method, url, headers, body):
        path = url.replace(discord_apply.API, "")
        self.calls.append((method.upper(), path, body))
        m = method.upper()
        if m in discord_apply.MUTATING:
            raise AssertionError(f"mutating HTTP in dry-run test: {m} {path}")
        if m != "GET":
            raise AssertionError(f"unexpected method {m} {path}")
        payload = self._get(path)
        return 200, {"content-type": "application/json"}, json.dumps(payload).encode()

    def _get(self, path):
        if path == f"/guilds/{GID}":
            return self.guild
        if path == f"/guilds/{GID}/roles":
            return self.roles
        if path == f"/guilds/{GID}/channels":
            return self.channels
        if path == "/users/@me":
            return {"id": "222222222222222222"}
        if path.startswith(f"/guilds/{GID}/members/"):
            return {"roles": []}
        raise AssertionError(f"unexpected GET {path}")


class TestApplySafetyHelpers(unittest.TestCase):
    def test_apply_allowed_dry_run(self):
        self.assertIsNone(discord_apply.apply_allowed(False))

    def test_apply_refused_without_confirm(self):
        with mock.patch.dict(os.environ, {}, clear=True):
            msg = discord_apply.apply_allowed(True)
        self.assertIsNotNone(msg)
        self.assertIn("DISCORD_APPLY_CONFIRM", msg)

    def test_apply_refused_in_ci_even_with_confirm(self):
        env = {"CI": "true", "DISCORD_APPLY_CONFIRM": "1"}
        with mock.patch.dict(os.environ, env, clear=True):
            msg = discord_apply.apply_allowed(True)
        self.assertIsNotNone(msg)
        self.assertIn("CI", msg)

    def test_apply_ok_with_confirm_outside_ci(self):
        env = {"DISCORD_APPLY_CONFIRM": "1"}
        with mock.patch.dict(os.environ, env, clear=True):
            self.assertIsNone(discord_apply.apply_allowed(True))

    def test_env_truthy(self):
        with mock.patch.dict(os.environ, {"DISCORD_APPLY_CONFIRM": "yes"}, clear=True):
            self.assertTrue(discord_apply.env_truthy("DISCORD_APPLY_CONFIRM"))
        with mock.patch.dict(os.environ, {"DISCORD_APPLY_CONFIRM": "no"}, clear=True):
            self.assertFalse(discord_apply.env_truthy("DISCORD_APPLY_CONFIRM"))


class TestDiscordWriteGuards(unittest.TestCase):
    def test_write_dry_run_never_calls_http(self):
        calls = []

        def boom(method, url, headers, body):
            calls.append(method)
            raise AssertionError("http_request must not run in dry-run write")

        api = discord_apply.Discord("fake-token", apply=False)
        with mock.patch.object(discord_apply, "http_request", boom):
            out = api.write("POST", f"/guilds/{GID}/roles", {"name": "Staff"}, {"name": "Staff"})
        self.assertEqual(out["id"], "dry-1")
        self.assertEqual(api.dry_n, 1)
        self.assertEqual(calls, [])

    def test_call_refuses_mutate_when_dry(self):
        api = discord_apply.Discord("fake-token", apply=False)
        with self.assertRaises(discord_apply.ApiError) as ctx:
            api.call("POST", f"/guilds/{GID}/roles", {"name": "x"})
        self.assertIn("dry-run", str(ctx.exception))

    def test_write_never_deletes(self):
        api = discord_apply.Discord("fake-token", apply=True)
        with self.assertRaises(discord_apply.ApiError) as ctx:
            api.write("DELETE", f"/channels/{GID}")
        self.assertIn("never deletes", str(ctx.exception))


class TestMainCliGates(unittest.TestCase):
    def test_validate_only_no_token(self):
        env = {k: v for k, v in os.environ.items() if k not in ("DISCORD_BOT_TOKEN", "DISCORD_GUILD_ID")}
        with mock.patch.dict(os.environ, env, clear=True):
            buf = io.StringIO()
            with redirect_stdout(buf):
                rc = discord_apply.main(["--validate-only", "--config", str(SERVER_JSON)])
        self.assertEqual(rc, 0)
        self.assertIn("validates", buf.getvalue())

    def test_apply_without_confirm_exits(self):
        env = {
            "DISCORD_BOT_TOKEN": "not-a-real-token",
            "DISCORD_GUILD_ID": GID,
            "PATH": os.environ.get("PATH", ""),
            "HOME": os.environ.get("HOME", ""),
        }
        with mock.patch.dict(os.environ, env, clear=True):
            with self.assertRaises(SystemExit) as ctx:
                discord_apply.main(["--apply", "--config", str(SERVER_JSON), "--guild", GID])
        self.assertIn("DISCORD_APPLY_CONFIRM", str(ctx.exception))

    def test_apply_in_ci_exits(self):
        env = {
            "DISCORD_BOT_TOKEN": "not-a-real-token",
            "DISCORD_GUILD_ID": GID,
            "DISCORD_APPLY_CONFIRM": "1",
            "GITHUB_ACTIONS": "true",
            "PATH": os.environ.get("PATH", ""),
            "HOME": os.environ.get("HOME", ""),
        }
        with mock.patch.dict(os.environ, env, clear=True):
            with self.assertRaises(SystemExit) as ctx:
                discord_apply.main(["--apply", "--config", str(SERVER_JSON), "--guild", GID])
        self.assertIn("CI", str(ctx.exception))

    def test_default_args_are_dry_run(self):
        args = discord_apply.parse_args([])
        self.assertFalse(args.apply)
        self.assertFalse(args.dry_run)  # default mode; flag optional


class TestMockedDryRunRunAll(unittest.TestCase):
    def test_run_all_dry_run_get_only(self):
        spec = discord_apply.load_spec(SERVER_JSON)
        discord_apply.validate(spec)
        guild, roles, channels = _empty_guild_fixture(spec)
        fake = FakeHttp(guild, roles, channels)
        api = discord_apply.Discord("fake-token", apply=False)
        buf = io.StringIO()
        with mock.patch.object(discord_apply, "http_request", fake):
            with redirect_stdout(buf):
                run = discord_apply.run_all(api, spec, GID)
        methods = {m for m, _, _ in fake.calls}
        self.assertEqual(methods, {"GET"})
        self.assertTrue(api.dry_n > 0)
        actions = {a for a, _, _ in run.log}
        self.assertIn("create", actions)
        out = buf.getvalue()
        self.assertIn("Roles", out)
        self.assertNotIn("APPLYING", out)


if __name__ == "__main__":
    unittest.main()
