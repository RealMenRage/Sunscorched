#!/usr/bin/env python3
"""Apply community/discord/server.json to a Discord server (REST API v10, stdlib only).

Safe by default:
  - Dry run unless --apply is passed (reads live guild; never mutates).
  - --apply also needs DISCORD_APPLY_CONFIRM=1 (belt-and-suspenders).
  - --apply is refused in CI (CI / GITHUB_ACTIONS).
  - Never deletes; extras report as "unmanaged".
  - Token only from DISCORD_BOT_TOKEN (never a file, flag, or git).

Idempotent: match by name; only drifted fields update.

  python3 apply.py --validate-only              # offline schema check (no token)
  export DISCORD_BOT_TOKEN=...
  export DISCORD_GUILD_ID=...
  python3 apply.py                              # dry run (default)
  python3 apply.py --dry-run                    # same as default
  DISCORD_APPLY_CONFIRM=1 python3 apply.py --apply   # mutate (human only)
  python3 apply.py --export                     # live guild as server.json shape
"""
from __future__ import annotations

import argparse
import http.client
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

API = "https://discord.com/api/v10"
HERE = Path(__file__).resolve().parent
MAX_WAIT = 60
MUTATING = frozenset({"POST", "PUT", "PATCH", "DELETE"})
APPLY_CONFIRM_VALUES = frozenset({"1", "true", "yes", "on"})

PERM_BITS = {n: i for i, n in enumerate(
    "CREATE_INSTANT_INVITE KICK_MEMBERS BAN_MEMBERS ADMINISTRATOR MANAGE_CHANNELS MANAGE_GUILD ADD_REACTIONS "
    "VIEW_AUDIT_LOG PRIORITY_SPEAKER STREAM VIEW_CHANNEL SEND_MESSAGES SEND_TTS_MESSAGES MANAGE_MESSAGES EMBED_LINKS "
    "ATTACH_FILES READ_MESSAGE_HISTORY MENTION_EVERYONE USE_EXTERNAL_EMOJIS VIEW_GUILD_INSIGHTS CONNECT SPEAK "
    "MUTE_MEMBERS DEAFEN_MEMBERS MOVE_MEMBERS USE_VAD CHANGE_NICKNAME MANAGE_NICKNAMES MANAGE_ROLES MANAGE_WEBHOOKS "
    "MANAGE_GUILD_EXPRESSIONS USE_APPLICATION_COMMANDS REQUEST_TO_SPEAK MANAGE_EVENTS MANAGE_THREADS "
    "CREATE_PUBLIC_THREADS CREATE_PRIVATE_THREADS USE_EXTERNAL_STICKERS SEND_MESSAGES_IN_THREADS "
    "USE_EMBEDDED_ACTIVITIES MODERATE_MEMBERS VIEW_CREATOR_MONETIZATION_ANALYTICS USE_SOUNDBOARD "
    "CREATE_GUILD_EXPRESSIONS CREATE_EVENTS USE_EXTERNAL_SOUNDS SEND_VOICE_MESSAGES".split())}
PERM_BITS.update({
    "SEND_POLLS": 49,
    "USE_EXTERNAL_APPS": 50,
    "PIN_MESSAGES": 51,
    "BYPASS_SLOWMODE": 52,
})

CH_TYPES = {"text": 0, "voice": 2, "category": 4, "announcement": 5, "forum": 15}
VERIFICATION = {"none": 0, "low": 1, "medium": 2, "high": 3, "very_high": 4}
FILTER = {"disabled": 0, "members_without_roles": 1, "all_members": 2}
NOTIFS = {"all_messages": 0, "only_mentions": 1}

# Top-level keys apply.py understands. Others in server.json are left alone (design / runtime).
APPLIED_KEYS = ("guild", "roles", "categories", "channels")
RUNTIME_KEYS = ("state_template",)
DESIGN_NOTE_KEYS = ("automod",)  # human-readable notes until structured rules land


class ApiError(Exception):
    def __init__(self, status, code, message, method, path):
        super().__init__(message)
        self.status, self.code, self.method, self.path = status, code, method, path


class ConfigError(Exception):
    pass


def perm_bits(names):
    try:
        return sum(1 << PERM_BITS[n] for n in names)
    except KeyError as e:
        raise ConfigError(f"unknown permission name {e}") from e


def perm_names(bits):
    return [n for n, i in PERM_BITS.items() if int(bits) >> i & 1]


def http_request(method, url, headers, body):
    """Low-level HTTP. Returns (status, headers, raw bytes). Tests may replace this."""
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, dict(r.headers), r.read()
    except urllib.error.HTTPError as e:
        return e.code, dict(e.headers), e.read()
    except (urllib.error.URLError, OSError, http.client.HTTPException) as e:
        path = url.replace(API, "")
        raise ApiError(
            0, None,
            f"Network error on {method} {path}: {getattr(e, 'reason', None) or e}. "
            "Nothing is lost: re-run apply.py (it is idempotent) to check and finish.",
            method, path,
        ) from e


PERM_HINTS = [
    ("/roles", "Manage Roles"),
    ("/auto-moderation", "Manage Server"),
    ("/permissions", "Manage Channels and Manage Roles"),
    ("/channels", "Manage Channels"),
]


def explain(status, method, path, detail):
    if status == 401:
        return (
            "Discord rejected the bot token (401). Check DISCORD_BOT_TOKEN "
            "(the Bot token, not the client secret)."
        )
    if status in (403, 404) and path.startswith("/guilds/") and path.count("/") == 2 and method == "GET":
        return (
            f"The bot cannot see this guild ({status}). Check the guild id "
            "and that the bot was invited to the server."
        )
    if status == 403:
        need = next((p for k, p in PERM_HINTS if k in path), "Administrator")
        if re.search(r"/roles/\d+$", path) and method == "PATCH":
            return (
                f"403 on {method} {path} ({detail}). Either the bot lacks Manage Roles, "
                "or that role is at or above the bot's highest role "
                "(move the bot's role above it in Server Settings > Roles)."
            )
        return f"Missing permission: the bot needs {need} for {method} {path} ({detail})."
    return f"Discord API error {status} on {method} {path}: {detail}"


IDEMPOTENT = ("GET", "PUT", "DELETE", "PATCH")


def env_truthy(name):
    return os.environ.get(name, "").strip().lower() in APPLY_CONFIRM_VALUES


def in_ci():
    """True when running under common CI indicators (never mutate from CI)."""
    for name in ("CI", "GITHUB_ACTIONS", "GITLAB_CI", "BUILDKITE", "CIRCLECI", "TF_BUILD"):
        val = os.environ.get(name, "").strip().lower()
        if val and val not in ("0", "false", "no", "off"):
            return True
    return False


def apply_allowed(want_apply):
    """Return None if apply is OK, else a human-readable refusal reason."""
    if not want_apply:
        return None
    if in_ci():
        return (
            "--apply is refused in CI. Discord mutations are human-only: run locally "
            "with DISCORD_APPLY_CONFIRM=1 after a dry run."
        )
    if not env_truthy("DISCORD_APPLY_CONFIRM"):
        return (
            "--apply requires DISCORD_APPLY_CONFIRM=1 (in addition to --apply). "
            "Default is dry run; nothing was changed."
        )
    return None


class Discord:
    def __init__(self, token, apply):
        self.apply = bool(apply)
        self.dry_n = 0
        self.headers = {
            "Authorization": "Bot " + token,
            "Content-Type": "application/json",
            "User-Agent": "DiscordBot (https://sunscorch.com, 1.0) apply.py",
        }

    def call(self, method, path, body=None):
        method = method.upper()
        if not self.apply and method in MUTATING:
            raise ApiError(
                0, None,
                f"Refusing mutating {method} {path} while dry-run (apply=False). "
                "This is a bug guard; nothing was sent.",
                method, path,
            )
        for attempt in range(6):
            try:
                status, hdrs, raw = http_request(method, API + path, self.headers, body)
            except ApiError as e:
                if e.status == 0 and method in IDEMPOTENT and attempt < 3:
                    time.sleep(1 + attempt)
                    continue
                raise
            hdrs = {k.lower(): v for k, v in hdrs.items()}
            try:
                data = json.loads(raw) if raw else None
            except ValueError:
                data = {"message": raw[:200].decode("utf-8", "replace")}
            if status == 429:
                wait = float((data or {}).get("retry_after") or hdrs.get("retry-after") or 1)
                if wait > MAX_WAIT:
                    raise ApiError(
                        429, None,
                        f"Discord asks to wait {wait:.0f}s before {method} {path} "
                        f"(more than {MAX_WAIT}s). Re-run apply.py later.",
                        method, path,
                    )
                print(f"  (rate limited, waiting {wait:.1f}s)")
                time.sleep(wait + 0.05)
                continue
            if status >= 500 and method in IDEMPOTENT and attempt < 3:
                time.sleep(1 + attempt)
                continue
            if status >= 500 and method == "POST":
                raise ApiError(
                    status, None,
                    f"Discord returned {status} for POST {path}. Not retried "
                    "(could create a duplicate). Re-run apply.py (idempotent).",
                    method, path,
                )
            if status >= 400:
                detail = (data or {}).get("message", "") if isinstance(data, dict) else ""
                if isinstance(data, dict) and data.get("errors"):
                    detail += " " + json.dumps(data["errors"])[:600]
                code = (data or {}).get("code") if isinstance(data, dict) else None
                raise ApiError(status, code, explain(status, method, path, f"{detail} code {code}"), method, path)
            if hdrs.get("x-ratelimit-remaining") == "0":
                time.sleep(float(hdrs.get("x-ratelimit-reset-after", 1)) + 0.05)
            return data
        raise ApiError(429, None, f"Still rate limited after retries: {method} {path}", method, path)

    def get(self, path):
        return self.call("GET", path)

    def write(self, method, path, body=None, dry=None):
        method = method.upper()
        if method == "DELETE":
            raise ApiError(
                0, None,
                f"apply.py never deletes ({method} {path}). Extras stay unmanaged.",
                method, path,
            )
        if not self.apply:
            self.dry_n += 1
            return dict(dry or {}, id=f"dry-{self.dry_n}")
        return self.call(method, path, body)


def is_dry(i):
    return str(i).startswith("dry-")


def same(w, h):
    if isinstance(w, bool):
        return bool(h) == w
    if isinstance(w, dict):
        return isinstance(h, dict) and all(same(v, h.get(k)) for k, v in w.items())
    if isinstance(w, list):
        if not isinstance(h, list) or len(w) != len(h):
            return False
        if all(not isinstance(x, (dict, list)) for x in w):
            return sorted(map(str, w)) == sorted(map(str, h))
        return all(same(a, b) for a, b in zip(w, h))
    if w in (None, ""):
        return h in (None, "")
    return str(w) == str(h)


def drift(want, have):
    return [k for k, v in want.items() if not same(v, have.get(k))]


def norm_name(n):
    return n.replace("\ufe0f", "").casefold()


def forum_tag_payload(tag):
    """Sunscorch server.json uses forum_tags as string names; Cobble uses objects."""
    if isinstance(tag, str):
        return {"name": tag, "moderated": False}
    return {
        "name": tag["name"],
        "moderated": tag.get("moderated", False),
        "emoji_name": tag.get("emoji"),
    }


def channel_slowmode(spec):
    if "slowmode_seconds" in spec:
        return int(spec.get("slowmode_seconds") or 0)
    return int(spec.get("slowmode") or 0)


def channel_forum_tags(spec):
    if "forum_tags" in spec:
        return list(spec.get("forum_tags") or [])
    return list(spec.get("tags") or [])


def validate(spec):
    """Catch config mistakes before touching Discord. No network."""
    if not isinstance(spec, dict):
        raise ConfigError("server.json must be an object")
    for key in APPLIED_KEYS:
        if key not in spec:
            raise ConfigError(f"server.json missing required key: {key}")

    roles = {r["name"] for r in spec["roles"]}
    roles.add("@everyone")
    cats = {c["name"] for c in spec["categories"]}
    chans = {c["name"] for c in spec["channels"]}

    for r in spec["roles"]:
        if not r.get("name"):
            raise ConfigError("role missing name")
        for p in r.get("permissions", []):
            if p not in PERM_BITS:
                raise ConfigError(f"role {r['name']}: unknown permission {p}")
        color = r.get("color")
        if color is not None and not re.fullmatch(r"#[0-9a-fA-F]{6}", color):
            raise ConfigError(f"role {r['name']}: color must be #rrggbb")

    for c in spec["categories"]:
        if not c.get("name"):
            raise ConfigError("category missing name")
        for role, ow in (c.get("overwrites") or {}).items():
            if role not in roles:
                raise ConfigError(f"category {c['name']}: unknown role {role}")
            for side in ("allow", "deny"):
                for p in ow.get(side, []):
                    if p not in PERM_BITS:
                        raise ConfigError(f"category {c['name']}: unknown permission {p}")

    for c in spec["channels"]:
        name = c.get("name")
        if not name:
            raise ConfigError("channel missing name")
        if c.get("type") not in CH_TYPES:
            raise ConfigError(f"channel {name}: unknown type {c.get('type')}")
        if c.get("category") not in cats:
            raise ConfigError(f"channel {name}: unknown category {c.get('category')}")
        if len(name) > 100:
            raise ConfigError(f"channel {name}: name longer than 100")
        topic = c.get("topic") or ""
        limit = 4096 if c["type"] == "forum" else 1024
        if len(topic) > limit:
            raise ConfigError(f"channel {name}: topic longer than {limit}")
        if channel_slowmode(c) > 21600:
            raise ConfigError(f"channel {name}: slowmode max is 21600 seconds")
        for role, ow in (c.get("overwrites") or {}).items():
            if role not in roles:
                raise ConfigError(f"channel {name}: unknown role {role}")
            for side in ("allow", "deny"):
                for p in ow.get(side, []):
                    if p not in PERM_BITS:
                        raise ConfigError(f"channel {name}: unknown permission {p}")
        tags = channel_forum_tags(c)
        if c["type"] != "forum" and tags:
            raise ConfigError(f"channel {name}: forum_tags only valid on forum channels")
        if len(tags) > 20:
            raise ConfigError(f"channel {name}: Discord allows at most 20 forum tags")

    g = spec["guild"]
    for key in ("verification_level", "explicit_content_filter", "default_message_notifications"):
        table = {
            "verification_level": VERIFICATION,
            "explicit_content_filter": FILTER,
            "default_message_notifications": NOTIFS,
        }[key]
        if g.get(key) not in table:
            raise ConfigError(f"guild.{key} must be one of {sorted(table)}")
    for key in ("rules_channel", "public_updates_channel", "system_channel", "safety_alerts_channel"):
        name = g.get(key)
        if not name:
            continue
        ch = next((c for c in spec["channels"] if c["name"] == name), None)
        if ch is None:
            raise ConfigError(f"guild.{key} references unknown channel {name}")
        if ch["type"] != "text":
            raise ConfigError(f"guild.{key} must be a text channel ({name})")

    if "state_template" in spec:
        st = spec["state_template"]
        if not isinstance(st, dict) or "role" not in st or "channel" not in st:
            raise ConfigError("state_template must have role and channel")
    if "automod" in spec and not isinstance(spec["automod"], list):
        raise ConfigError("automod must be a list")


class Run:
    def __init__(self, api, spec, gid):
        self.api, self.spec, self.gid = api, spec, gid
        self.roles, self.cats, self.chan, self.live = {"@everyone": gid}, {}, {}, {}
        self.log, self.done = [], set()

    def say(self, action, kind, name, detail=""):
        self.log.append((action, kind, name))
        print(f"  [{action:<9}] {kind:<11} {name}" + (f"  ({detail})" if detail else ""))

    def spec_cat(self, channel_spec):
        return next(c for c in self.spec["categories"] if c["name"] == channel_spec["category"])

    def chan_id(self, name, what):
        cid = self.chan.get(name)
        if cid is None:
            self.say("warning", "skipped", what, f"#{name} has no usable channel; skipped")
        return cid

    def head(self, title):
        print(f"\n== {title}")


def bot_top_position(run, roles):
    by_id = {r["id"]: r for r in roles}
    try:
        me = run.api.get("/users/@me")["id"]
        member_roles = (run.api.get(f"/guilds/{run.gid}/members/{me}") or {}).get("roles", [])
        return max((by_id[r]["position"] for r in member_roles if r in by_id), default=None)
    except ApiError as e:
        run.say(
            "warning", "role order", "bot roles",
            f"cannot read the bot's own roles ({e}); assuming it can move all of them",
        )
        return None


def hierarchy_hint(name):
    return (
        f"role '{name}' is at or above the bot's highest role: move the bot's role "
        "above it in Server Settings > Roles (Administrator does not bypass hierarchy)"
    )


def sync_roles(run):
    run.head("Roles")
    all_roles = run.api.get(f"/guilds/{run.gid}/roles")
    top = bot_top_position(run, all_roles)
    live = {r["name"]: r for r in all_roles if not r.get("managed")}
    for spec in run.spec["roles"]:
        name = spec["name"]
        want = {"permissions": str(perm_bits(spec.get("permissions", [])))}
        if name != "@everyone":
            want.update(
                color=int(spec["color"].lstrip("#"), 16) if spec.get("color") else 0,
                hoist=spec.get("hoist", False),
                mentionable=spec.get("mentionable", False),
            )
        have = live.get(name)
        if have is None:
            r = run.api.write("POST", f"/guilds/{run.gid}/roles", dict(want, name=name), {"name": name})
            run.roles[name] = r["id"]
            run.say("create", "role", name)
            continue
        run.roles[name] = have["id"]
        d = drift(want, have)
        if d and name != "@everyone" and top is not None and have["position"] >= top:
            run.say("warning", "role", name, "needs update (" + ", ".join(d) + f") but {hierarchy_hint(name)}; skipped")
        elif d:
            try:
                run.api.write("PATCH", f"/guilds/{run.gid}/roles/{have['id']}", want)
            except ApiError as e:
                if e.status != 403:
                    raise
                run.say(
                    "warning", "role", name,
                    f"403 on update ({', '.join(d)}): either the bot lacks Manage Roles or "
                    f"{hierarchy_hint(name)}; skipped",
                )
                continue
            run.say("update", "role", name, ", ".join(d))
        else:
            run.say("unchanged", "role", name)
    for n in live:
        if n not in run.roles:
            run.say("unmanaged", "role", n)
    sync_role_order(run)


def sync_role_order(run):
    roles = run.api.get(f"/guilds/{run.gid}/roles")
    by_id = {r["id"]: r for r in roles}
    top = bot_top_position(run, roles)
    order = []
    for spec in run.spec["roles"]:
        r = next(
            (x for x in roles if x["name"] == spec["name"] and not x.get("managed") and x["id"] != run.gid),
            None,
        )
        if r is not None and not is_dry(r["id"]):
            order.append(r)
    movable = []
    for r in order:
        if top is not None and r["position"] >= top:
            run.say(
                "warning", "role order", r["name"],
                "is at or above the bot's highest role; move the bot's role up",
            )
        else:
            movable.append(r)
    slots = sorted(r["position"] for r in movable)
    want = dict(zip((r["id"] for r in reversed(movable)), slots))
    changes = [{"id": rid, "position": pos} for rid, pos in want.items() if by_id[rid]["position"] != pos]
    if changes:
        run.api.write("PATCH", f"/guilds/{run.gid}/roles", changes)
        names = {r["id"]: r["name"] for r in roles}
        run.say(
            "update", "role order", "roles",
            ", ".join(f"{names[c['id']]} {by_id[c['id']]['position']}->{c['position']}" for c in changes),
        )
    else:
        run.say("unchanged", "role order", "roles")


def sync_guild(run):
    run.head("Guild settings")
    g, have = run.spec["guild"], run.api.get(f"/guilds/{run.gid}")
    want = {
        "name": g["name"],
        "description": g.get("description"),
        "verification_level": VERIFICATION[g["verification_level"]],
        "explicit_content_filter": FILTER[g["explicit_content_filter"]],
        "default_message_notifications": NOTIFS[g["default_message_notifications"]],
    }
    if g.get("preferred_locale"):
        want["preferred_locale"] = g["preferred_locale"]
    for key in ("system_channel", "rules_channel", "public_updates_channel", "safety_alerts_channel"):
        if g.get(key) and run.chan_id(g[key], f"guild {key}") is not None:
            want[key + "_id"] = run.chan[g[key]]
    d = drift(want, have)
    # Community is required for announcement/forum channels referenced in server.json.
    if "COMMUNITY" not in have.get("features", []):
        d.append("features+COMMUNITY")
        want["features"] = sorted(set(have.get("features", [])) | {"COMMUNITY"})
    if d:
        body = {k: v for k, v in want.items() if k in d or k == "features"}
        run.api.write("PATCH", f"/guilds/{run.gid}", body)
        run.say("update", "guild", g["name"], ", ".join(d))
    else:
        run.say("unchanged", "guild", g["name"])


def overwrites(run, *layers):
    merged = {}
    for layer in layers:
        merged.update(layer or {})
    return [
        {
            "id": run.roles[r],
            "type": 0,
            "allow": str(perm_bits(o.get("allow", []))),
            "deny": str(perm_bits(o.get("deny", []))),
        }
        for r, o in merged.items()
    ]


def refresh_live(run):
    run.live = {c["id"]: c for c in run.api.get(f"/guilds/{run.gid}/channels")}


def find_live(run, name, is_cat, ctype=None):
    other = None
    for c in run.live.values():
        if norm_name(c["name"]) == norm_name(name) and (c["type"] == 4) == is_cat:
            if ctype is None or c["type"] == ctype:
                return c
            other = other or c
    return other


def sync_categories(run):
    run.head("Categories")
    refresh_live(run)
    for spec in run.spec["categories"]:
        have = find_live(run, spec["name"], True)
        if have:
            run.cats[spec["name"]] = have["id"]
            run.say("unchanged", "category", spec["name"])
        else:
            c = run.api.write(
                "POST", f"/guilds/{run.gid}/channels",
                {"name": spec["name"], "type": 4, "permission_overwrites": overwrites(run, spec.get("overwrites"))},
            )
            run.cats[spec["name"]] = c["id"]
            run.live[c["id"]] = dict(c, name=spec["name"], type=4)
            run.say("create", "category", spec["name"])
    known = {norm_name(c["name"]) for c in run.spec["categories"]}
    for c in run.live.values():
        if c["type"] == 4 and norm_name(c["name"]) not in known:
            run.say("unmanaged", "category", c["name"])


def want_channel(run, c):
    t = CH_TYPES[c["type"]]
    w = {"parent_id": run.cats[c["category"]]}
    if t != 2:
        w["topic"] = c.get("topic") or ""
    if t in (0, 15):
        w["rate_limit_per_user"] = channel_slowmode(c)
    if t == 15:
        w.update(default_sort_order=0, default_forum_layout=1)
    return t, w


def sync_channels(run, only=None):
    run.head("Channels" + (" (bootstrap for Community)" if only else ""))
    for spec in run.spec["channels"]:
        name = spec["name"]
        if name in run.done or (only is not None and name not in only):
            continue
        run.done.add(name)
        t, want = want_channel(run, spec)
        have = find_live(run, name, False, t)
        if have and have["type"] != t:
            run.say(
                "conflict", "channel", name,
                f"exists with type {have['type']}, wanted {t}; left alone",
            )
            continue
        if have is None:
            body = dict(
                want,
                name=name,
                type=t,
                permission_overwrites=overwrites(run, run.spec_cat(spec).get("overwrites"), spec.get("overwrites")),
            )
            if t == 15:
                body["available_tags"] = [forum_tag_payload(x) for x in channel_forum_tags(spec)]
            c = run.api.write("POST", f"/guilds/{run.gid}/channels", body)
            run.chan[name] = c["id"]
            run.live[c["id"]] = dict(
                c, name=name, type=t,
                permission_overwrites=body["permission_overwrites"],
                available_tags=body.get("available_tags", []),
            )
            run.say("create", "channel", f"#{name}", spec["type"])
            continue
        run.chan[name] = have["id"]
        d = drift(want, have)
        if d:
            run.api.write("PATCH", f"/channels/{have['id']}", {k: want[k] for k in d})
            run.say("update", "channel", f"#{name}", ", ".join(d))
        else:
            run.say("unchanged", "channel", f"#{name}")
    known = {norm_name(c["name"]) for c in run.spec["channels"]}
    for c in run.live.values():
        if c["type"] != 4 and norm_name(c["name"]) not in known:
            run.say("unmanaged", "channel", f"#{c['name']}")


def sync_overwrites(run):
    run.head("Permission overwrites")
    items = [
        ("category", c["name"], run.cats[c["name"]], overwrites(run, c.get("overwrites")))
        for c in run.spec["categories"]
    ]
    items += [
        (
            "channel",
            "#" + c["name"],
            run.chan.get(c["name"]),
            overwrites(run, run.spec_cat(c).get("overwrites"), c.get("overwrites")),
        )
        for c in run.spec["channels"]
    ]
    names = {v: k for k, v in run.roles.items()}
    for _kind, name, cid, want in items:
        live = run.live.get(cid)
        if cid is not None and is_dry(cid):
            run.say("create", "overwrites", name, "set when the object is created")
            continue
        if cid is None:
            run.say("warning", "overwrites", name, "no usable channel; skipped")
            continue
        if live is None:
            continue
        have = {o["id"]: o for o in live.get("permission_overwrites", [])}
        changed = False
        for w in want:
            h = have.pop(w["id"], None)
            if h is not None and int(h["allow"]) == int(w["allow"]) and int(h["deny"]) == int(w["deny"]):
                continue
            run.api.write(
                "PUT", f"/channels/{cid}/permissions/{w['id']}",
                {"allow": w["allow"], "deny": w["deny"], "type": 0},
            )
            run.say("update" if h else "create", "overwrite", f"{name} / {names.get(w['id'], w['id'])}")
            changed = True
        for extra in have:
            run.say("unmanaged", "overwrite", f"{name} / {names.get(extra, extra)}")
        if not changed:
            run.say("unchanged", "overwrites", name)


def sync_tags(run):
    run.head("Forum tags")
    for spec in run.spec["channels"]:
        cid = run.chan.get(spec["name"])
        if spec["type"] != "forum" or cid is None or is_dry(cid) or cid not in run.live:
            continue
        live_tags = run.live[cid].get("available_tags", [])
        merged, changes = [dict(t) for t in live_tags], []
        by_name = {t["name"].casefold(): t for t in merged}
        for tag in channel_forum_tags(spec):
            want = forum_tag_payload(tag)
            h = by_name.get(want["name"].casefold())
            if h is None:
                merged.append(want)
                changes.append("create " + want["name"])
            elif bool(h.get("moderated")) != want.get("moderated", False):
                h.update(moderated=want.get("moderated", False))
                changes.append("update " + want["name"])
        if len(merged) > 20:
            raise ConfigError(f"#{spec['name']}: Discord allows at most 20 forum tags")
        if changes:
            run.api.write("PATCH", f"/channels/{cid}", {"available_tags": merged})
            run.say("update", "tags", f"#{spec['name']}", "; ".join(changes))
        else:
            run.say("unchanged", "tags", f"#{spec['name']}")
        want_names = {forum_tag_payload(t)["name"].casefold() for t in channel_forum_tags(spec)}
        for t in live_tags:
            if t["name"].casefold() not in want_names:
                run.say("unmanaged", "tag", f"#{spec['name']} / {t['name']}")


def note_skipped_sections(run):
    run.head("Skipped (not applied by this script)")
    if "state_template" in run.spec:
        run.say(
            "skipped", "runtime", "state_template",
            "per-State roles/channels are created by the bot when a State opens",
        )
    automod = run.spec.get("automod")
    if isinstance(automod, list) and automod and all(isinstance(x, str) for x in automod):
        run.say(
            "skipped", "design", "automod",
            f"{len(automod)} design notes in server.json; structured AutoMod rules not applied yet",
        )
    elif isinstance(automod, list) and automod:
        run.say(
            "skipped", "design", "automod",
            "structured automod present but not wired in this trimmed applier",
        )


def export_guild(api, gid):
    g, roles = api.get(f"/guilds/{gid}"), api.get(f"/guilds/{gid}/roles")
    chans = api.get(f"/guilds/{gid}/channels")
    rname = {r["id"]: r["name"] for r in roles}
    rname[gid] = "@everyone"
    cname = {c["id"]: c["name"] for c in chans}
    inv = lambda d, v: next((k for k, x in d.items() if x == v), v)  # noqa: E731

    def ov(c):
        return {
            rname.get(o["id"], o["id"]): {
                "allow": perm_names(o["allow"]),
                "deny": perm_names(o["deny"]),
            }
            for o in c.get("permission_overwrites", [])
            if o["type"] == 0
        }

    types = {v: k for k, v in CH_TYPES.items()}
    out = {
        "guild": {
            "name": g["name"],
            "description": g.get("description"),
            "verification_level": inv(VERIFICATION, g["verification_level"]),
            "explicit_content_filter": inv(FILTER, g["explicit_content_filter"]),
            "default_message_notifications": inv(NOTIFS, g["default_message_notifications"]),
            "features": g.get("features", []),
        },
        "roles": [
            {
                "name": r["name"],
                "color": "#%06x" % r["color"] if r["color"] else None,
                "hoist": r["hoist"],
                "mentionable": r["mentionable"],
                "permissions": perm_names(r["permissions"]),
            }
            for r in sorted(roles, key=lambda r: -r["position"])
            if not r.get("managed")
        ],
    }
    for key in ("system_channel", "rules_channel", "public_updates_channel", "safety_alerts_channel"):
        if g.get(key + "_id"):
            out["guild"][key] = cname.get(g[key + "_id"])
    out["categories"] = [
        {"name": c["name"], "overwrites": ov(c)}
        for c in sorted(chans, key=lambda c: c["position"])
        if c["type"] == 4
    ]
    out["channels"] = []
    for c in sorted(chans, key=lambda c: c["position"]):
        if c["type"] == 4:
            continue
        e = {
            "name": c["name"],
            "category": cname.get(c.get("parent_id")),
            "type": types.get(c["type"], c["type"]),
            "topic": c.get("topic"),
            "slowmode_seconds": c.get("rate_limit_per_user", 0),
            "overwrites": ov(c),
        }
        if c["type"] == 15:
            e["forum_tags"] = [t["name"] for t in c.get("available_tags", [])]
        out["channels"].append(e)
    return out


def run_all(api, spec, gid):
    run = Run(api, spec, gid)
    api.get(f"/guilds/{gid}")
    sync_roles(run)
    sync_categories(run)
    g = spec["guild"]
    boot = {
        g[k]
        for k in ("system_channel", "rules_channel", "public_updates_channel", "safety_alerts_channel")
        if g.get(k)
    }
    sync_channels(run, only=boot)
    sync_guild(run)
    sync_channels(run)
    sync_overwrites(run)
    sync_tags(run)
    note_skipped_sections(run)
    return run


def load_spec(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def parse_args(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--guild", help="guild (server) id; default env DISCORD_GUILD_ID")
    mode = ap.add_mutually_exclusive_group()
    mode.add_argument(
        "--apply",
        action="store_true",
        help="mutate the live server (also requires DISCORD_APPLY_CONFIRM=1; refused in CI)",
    )
    mode.add_argument(
        "--dry-run",
        action="store_true",
        help="plan only: read live guild, print create/update, mutate nothing (default)",
    )
    ap.add_argument("--export", action="store_true", help="print the live guild in server.json shape and exit")
    ap.add_argument("--config", default=str(HERE / "server.json"))
    ap.add_argument("--validate-only", action="store_true", help="validate server.json and exit (no network, no token)")
    return ap.parse_args(argv)


def main(argv=None):
    args = parse_args(argv)
    want_apply = bool(args.apply) and not args.dry_run

    cfg = Path(args.config)
    try:
        spec = load_spec(cfg)
        validate(spec)
    except (OSError, ValueError) as e:
        sys.exit(f"config error: cannot read {cfg}: {e}")
    except ConfigError as e:
        sys.exit(f"config error: {e}")

    if args.validate_only:
        print(f"OK: {cfg} validates (offline; no Discord calls)")
        return 0

    refuse = apply_allowed(want_apply)
    if refuse:
        sys.exit(f"error: {refuse}")

    token = os.environ.get("DISCORD_BOT_TOKEN", "").strip()
    if not token:
        sys.exit(
            "error: DISCORD_BOT_TOKEN is not set. Export the bot token "
            "(Developer Portal > Bot > Reset Token). Never put it in a file in git."
        )
    gid = args.guild or os.environ.get("DISCORD_GUILD_ID")
    if not gid:
        sys.exit(
            "error: give the server id with --guild or DISCORD_GUILD_ID "
            "(right-click the server with Developer Mode on)."
        )

    # Final guard: export and dry-run never enable write path.
    mutate = want_apply and not args.export
    api = Discord(token, mutate)
    try:
        if args.export:
            print(json.dumps(export_guild(api, gid), indent=2, ensure_ascii=False))
            return 0
        if mutate:
            print(f"APPLYING (mutations enabled) for guild {gid}")
        else:
            print(f"DRY RUN (no mutations; pass --apply with DISCORD_APPLY_CONFIRM=1) for guild {gid}")
        run = run_all(api, spec, gid)
    except ConfigError as e:
        sys.exit(f"config error: {e}")
    except ApiError as e:
        sys.exit(f"error: {e}")

    counts = {}
    for action, _, _ in run.log:
        counts[action] = counts.get(action, 0) + 1
    print("\nSummary: " + ", ".join(f"{n} {a}" for a, n in sorted(counts.items())))
    if not mutate and (counts.get("create") or counts.get("update")):
        print(
            "Dry run only — server unchanged. To mutate (human, non-CI): "
            "DISCORD_APPLY_CONFIRM=1 python3 apply.py --apply"
        )
    elif mutate:
        print("Apply finished. Re-run without --apply to confirm the live guild matches.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
