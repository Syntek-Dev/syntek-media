#!/usr/bin/env python3
"""Carry the deny and ask rules of .claude/settings.json to the other coding agents.

Claude Code reads its permission rules from .claude/settings.json. Codex, Gemini CLI,
OpenCode and Antigravity each keep their own, in their own format. This script reads
permissions.{allow, ask, deny} from .claude/settings.json and, for each client:

  - prints the plan: every rule it can write, where, and in what form;
  - prints every rule it cannot express there, and why;
  - reports every allow rule as left to the client (an allow is never written: a Codex
    allow, for one, runs the command outside the sandbox);
  - with --write, adds the missing rules to a client file that ALREADY exists, changing
    only that file's permission keys. It never creates a file or a folder, never removes
    or reorders a rule, and never writes outside the project.

Drift is a mapped rule missing from an existing client file, or one a later, less strict
rule overrides: in opencode.json that includes an agent's own rules (agents.<id>.permissions),
which OpenCode applies after the file's, so --write cannot outweigh them and only reports
them. Rules a client file holds beyond the mapped ones belong to the project's owner and are
never flagged or removed. One exception is only noted: an ask in the form this script writes
for an mcp__S__T ask (OpenCode's top-level S_T rule, Codex's approval_mode = "prompt", Gemini
CLI's mcp_S_T) whose tool settings.json now allows (by mcp__S__T, mcp__S or mcp__S__*, with no
ask or deny over it). That client still asks first, so the run prints a note naming the rule
to delete by hand; it is never removed and never drift. Rules OpenCode reads from outside the
project (the user's own configuration) are beyond what this script can see.

What is written (version 1: deny and ask rules only):

  OpenCode (opencode.json, the V2 'permissions' array; the last matching rule wins;
  resources are relative to the folder OpenCode starts in, the project root, and '*'
  crosses '/'):
    Edit(**/*.ext)    -> {"action": "edit", "resource": "*.ext", "effect": ...}
    Edit(dir/**)      -> {"action": "edit", "resource": "dir/*", ...}
    Edit(**/dir/**)   -> "dir/*" and "*/dir/*"
    mcp__S__T         -> {"action": "S_T", "resource": "*", ...}
    Bash(cmd *)       -> {"action": "shell", "resource": "cmd *", ...} (plain words only)
    AskUserQuestion   -> deferred: whether a deny hides OpenCode's question tool is unverified
  Asks are appended, then denies, after every existing rule, so no broad rule overrides them.

  Codex (.codex/config.toml):
    mcp__S__T ask     -> [mcp_servers.S.tools.T] approval_mode = "prompt", only where the
                         file declares [mcp_servers.S]
    path rules        -> cannot be expressed (a glob rule stops Codex starting)
    AskUserQuestion   -> nothing to write (Codex offers no such tool in Default mode)

  Gemini CLI (.gemini/settings.json):
    AskUserQuestion   -> tools.exclude contains "ask_user"
    mcp__S__T ask     -> tools.confirmationRequired contains "mcp_S_T" (S must hold no '_')
    path rules        -> cannot be expressed in a project file (workspace policies are
                         disabled); a user policy sketch is printed for the owner

  Antigravity: nothing is written; the script prints what to set in the app (a
  'dir/**' or '/dir/**' rule as write_file(dir), which covers the folder; other globs
  are reported).

  Gemini CLI warns at every start that tools.exclude is deprecated (0.64.0). It is the
  only project-level way to hide ask_user while workspace policies are disabled, so it
  stays until Gemini CLI removes it.

What Codex and Gemini CLI read takes effect only in a trusted project or folder.

Python 3.14 or later (PYTHON_MIN, below), standard library only, no network. On an older
Python it does NOT run: it reads and writes nothing, prints a framed message on stderr naming
the Python it found and the one it needs, and exits 2 (--help still prints this text). The
check runs before any other import, and the file parses as Python 3.8, so an old Python
reaches the message instead of a SyntaxError.

Usage: python3 .claude/<this file> [--check | --write] [--client NAME]... [--root DIR]
       python3 .claude/<this file> --self-test

Exit codes: 0 = every expressible rule is in place (or written)
            1 = drift: a rule is missing or overridden (--check), or could not be written
            2 = an input could not be read, or bad arguments
"""

from __future__ import annotations

import sys

# The one place the minimum is set: the move to a newer Python changes this line and the text
# above, nothing else.
PYTHON_MIN = (3, 14)
RULE = "=" * 78


def too_old_text(version):
    """The framed message printed on stderr, in place of any run, on a Python older than PYTHON_MIN."""
    need, have = "%d.%d" % tuple(PYTHON_MIN), "%d.%d" % tuple(version[:2])
    return "\n".join([
        RULE,
        "ERROR: the permissions script did NOT run, because this is Python %s and it needs Python %s "
        "or later." % (have, need),
        "No client file was read, checked or written.",
        "Upgrade to Python %s or later, then run the command again." % need,
        RULE]) + "\n"


if __name__ == "__main__" and sys.version_info < PYTHON_MIN:
    if sys.argv[1:2] in (["-h"], ["--help"]):
        print(__doc__)
        sys.exit(0)
    sys.stderr.write(too_old_text(sys.version_info))
    sys.stderr.flush()
    sys.exit(2)

import argparse
import contextlib
import io
import json
import os
import re
import tempfile
import tomllib
from pathlib import Path

CLIENTS = ("opencode", "codex", "gemini-cli", "antigravity")
STRICTNESS = {"allow": 0, "ask": 1, "deny": 2}
SHELL_SAFE = re.compile(r"[A-Za-z0-9_./=,+@%-]+")
NAME_SAFE = re.compile(r"[A-Za-z0-9_-]+")
TOML_BARE = re.compile(r"[A-Za-z0-9_-]+")


class Unreadable(Exception):
    """An input file is missing, or is not what its format requires."""


# ── Reading the Claude rules ────────────────────────────────────────────────


def read_rules(root: Path) -> list[tuple[str, str]]:
    """Every (effect, rule) of .claude/settings.json, in file order: deny, ask, allow."""
    path = root / ".claude" / "settings.json"
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        raise Unreadable(f"{path} does not exist") from None
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as err:
        raise Unreadable(f"{path} is not readable JSON: {err}") from None
    perms = data.get("permissions", {}) if isinstance(data, dict) else None
    if not isinstance(perms, dict):
        raise Unreadable(f"{path}: 'permissions' is not an object")
    rules = []
    for effect in ("deny", "ask", "allow"):
        items = perms.get(effect, [])
        if not isinstance(items, list) or not all(isinstance(i, str) for i in items):
            raise Unreadable(f"{path}: permissions.{effect} is not a list of strings")
        rules.extend((effect, i.strip()) for i in items)
    return rules


def split_rule(rule: str) -> tuple[str, str | None]:
    """'Edit(build/**)' -> ('Edit', 'build/**'); 'AskUserQuestion' -> ('AskUserQuestion', None)."""
    m = re.fullmatch(r"([A-Za-z0-9_-]+)(?:\((.*)\))?", rule, re.S)
    if not m:
        return rule, ""
    return m.group(1), m.group(2)


def mcp_parts(tool: str) -> tuple[str, str] | None:
    """'mcp__server__tool' -> ('server', 'tool'); None for any other name."""
    m = re.fullmatch(r"mcp__(.+?)__(.+)", tool)
    return (m.group(1), m.group(2)) if m else None


def edit_resources(spec: str | None) -> tuple[list[str] | None, str]:
    """A Claude Edit path pattern as OpenCode resources, or (None, why it cannot be exact)."""
    if spec is None or spec in ("**", "*", "**/*"):
        return ["*"], ""
    p = spec
    if p.startswith("//") or p.startswith("~"):
        return None, "an absolute or home path; OpenCode resources are relative to the project"
    if p.startswith("./"):
        p = p[2:]
    elif p.startswith("/"):
        p = p[1:]
    if any(c in p for c in "?[]{}!\\"):
        return None, "a character class, brace or escape has no OpenCode equivalent"
    lead = p.startswith("**/")
    if lead:
        p = p[3:]
    trail = p.endswith("/**")
    if trail:
        p = p[:-3]
    if not p or "**" in p:
        return None, "'**' inside a path has no exact OpenCode equivalent"
    star = "*" in p
    if lead and not trail and star and "/" not in p and p.startswith("*") and "*" not in p[1:]:
        return [p], ""  # **/*.ext: OpenCode's '*' already crosses '/'
    if star:
        return None, "OpenCode's '*' crosses '/', so this '*' would deny more than Claude does"
    if lead:
        return ([f"{p}/*", f"*/{p}/*"] if trail else [p, f"*/{p}"]), ""
    return ([f"{p}/*"] if trail else [p]), ""


def shell_resource(spec: str | None) -> tuple[str | None, str]:
    """A Claude Bash pattern as an OpenCode shell resource, when it is plain words."""
    if spec is None or spec in ("*", ""):
        return "*", ""
    p = spec[:-2] + " *" if spec.endswith(":*") else spec
    words = p[:-2] if p.endswith(" *") else p
    if words and all(SHELL_SAFE.fullmatch(w) for w in words.split(" ")):
        return p, ""
    return None, "only plain words, optionally ending ' *', map exactly to an OpenCode shell rule"


# ── Planning ────────────────────────────────────────────────────────────────


class Plan:
    """What one client receives: the rules to hold, and what is reported instead."""

    def __init__(self, client: str) -> None:
        self.client = client
        self.wanted: list[tuple[str, object, str]] = []  # (effect, client rule, from)
        self.unmapped: list[str] = []
        self.left: list[str] = []
        self.notes: list[str] = []


def opencode_plan(rules: list[tuple[str, str]]) -> Plan:
    plan = Plan("opencode")
    for effect, rule in rules:
        if effect == "allow":
            plan.left.append(f"{rule} (OpenCode's defaults already allow most tools)")
            continue
        tool, spec = split_rule(rule)
        mcp = mcp_parts(tool) if spec is None else None
        if tool == "Edit":
            res, why = edit_resources(spec)
            if res is None:
                plan.unmapped.append(f"{rule}: {why}")
            for r in res or []:
                plan.wanted.append((effect, {"action": "edit", "resource": r, "effect": effect}, rule))
        elif mcp:
            s, t = mcp
            if NAME_SAFE.fullmatch(s) and NAME_SAFE.fullmatch(t):
                plan.wanted.append((effect, {"action": f"{s}_{t}", "resource": "*", "effect": effect}, rule))
            else:
                plan.unmapped.append(f"{rule}: a server or tool name outside [A-Za-z0-9_-]; OpenCode's action name is unverified")
        elif tool == "Bash":
            res, why = shell_resource(spec)
            if res is None:
                plan.unmapped.append(f"{rule}: {why}")
            else:
                plan.wanted.append((effect, {"action": "shell", "resource": res, "effect": effect}, rule))
        elif tool == "AskUserQuestion" and spec is None:
            plan.unmapped.append(f"{rule}: deferred: unverified (OpenCode's action is 'question'; whether a deny hides the tool is untested)")
        else:
            plan.unmapped.append(f"{rule}: not mapped in version 1")
    # Asks first, then denies: the last match wins, so a deny is never overridden by an ask.
    plan.wanted.sort(key=lambda w: STRICTNESS[w[0]])
    return plan


def codex_plan(rules: list[tuple[str, str]]) -> Plan:
    plan = Plan("codex")
    for effect, rule in rules:
        if effect == "allow":
            plan.left.append(f"{rule} (never written: a Codex allow runs the command outside the sandbox)")
            continue
        tool, spec = split_rule(rule)
        mcp = mcp_parts(tool) if spec is None else None
        if mcp and effect == "ask":
            plan.wanted.append((effect, mcp, rule))
        elif tool in ("Edit", "Read", "Write"):
            plan.unmapped.append(f"{rule}: cannot be expressed (a glob path rule stops Codex starting)")
        elif tool == "AskUserQuestion" and spec is None:
            plan.unmapped.append(f"{rule}: nothing to write (Codex offers no question tool in Default mode)")
        else:
            plan.unmapped.append(f"{rule}: not mapped in version 1")
    return plan


def gemini_policy(rule: str, spec: str | None) -> str:
    p = (spec or "**").removeprefix("./").lstrip("/").removeprefix("**/")
    rx = re.escape(p).replace(r"\*\*", '[^"]*').replace(r"\*", '[^/"]*')
    return (
        f"      # {rule} (a sketch to adapt and test; tool arguments carry absolute paths)\n"
        "      [[rule]]\n"
        '      toolName = "write_file"   # repeat the rule for "replace"\n'
        f"      argsPattern = '\"file_path\":\"[^\"]*/{rx}\"'\n"
        '      decision = "deny"\n'
        "      priority = 500"
    )


def gemini_plan(rules: list[tuple[str, str]]) -> Plan:
    plan = Plan("gemini-cli")
    for effect, rule in rules:
        if effect == "allow":
            plan.left.append(f"{rule} (a later version may write tools.allowed)")
            continue
        tool, spec = split_rule(rule)
        mcp = mcp_parts(tool) if spec is None else None
        if tool == "AskUserQuestion" and spec is None and effect == "deny":
            plan.wanted.append((effect, ("exclude", "ask_user"), rule))
        elif mcp and effect == "ask":
            s, t = mcp
            if "_" in s:
                plan.unmapped.append(f"{rule}: the server name holds '_', which Gemini CLI's tool name cannot carry")
            else:
                plan.wanted.append((effect, ("confirmationRequired", f"mcp_{s}_{t}"), rule))
        elif tool in ("Edit", "Write") and effect == "deny":
            plan.unmapped.append(
                f"{rule}: cannot be expressed in a project file (workspace policies are disabled); "
                "a user policy in ~/.gemini/policies/ could hold:\n" + gemini_policy(rule, spec)
            )
        else:
            plan.unmapped.append(f"{rule}: not mapped in version 1")
    return plan


def antigravity_folder(spec: str | None) -> str | None:
    """'dir/**' or '/dir/**' (no other wildcard; a leading / anchors at the project) as the
    folder an Antigravity rule names, else None."""
    if not spec or not spec.endswith("/**"):
        return None
    p = spec[:-3]
    if p.startswith("./"):
        p = p[2:]
    elif p.startswith("/") and not p.startswith("//"):
        p = p[1:]  # project-anchored, as edit_resources reads it for OpenCode
    if not p or p.startswith(("/", "~")) or any(c in p for c in "*?[]{}!\\"):
        return None
    return p


def antigravity_plan(rules: list[tuple[str, str]]) -> Plan:
    plan = Plan("antigravity")
    plan.notes.append("Antigravity keeps its permissions in the app; nothing is written here.")
    for effect, rule in rules:
        tool, spec = split_rule(rule)
        mcp = mcp_parts(tool) if spec is None else None
        if effect == "allow":
            plan.left.append(rule)
        elif mcp:
            plan.notes.append(f"set in the app: {rule} -> {effect} mcp({mcp[0]}/{mcp[1]}) "
                              "(MCP tools default to 'ask' under the Default and Request Review presets; Turbo allows them)")
        elif tool in ("Edit", "Write"):
            folder = antigravity_folder(spec)
            if folder:
                plan.notes.append(f"set in the app: {rule} -> {effect} write_file({folder}) (a folder rule covers everything in it)")
            else:
                plan.unmapped.append(f"{rule}: cannot be expressed (Antigravity's file rules take a path or a folder, not a glob)")
        elif tool == "AskUserQuestion":
            plan.unmapped.append(f"{rule}: cannot be expressed")
        else:
            plan.unmapped.append(f"{rule}: not mapped in version 1")
    return plan


PLANNERS = {"opencode": opencode_plan, "codex": codex_plan, "gemini-cli": gemini_plan, "antigravity": antigravity_plan}
FILES = {"opencode": "opencode.json", "codex": ".codex/config.toml", "gemini-cli": ".gemini/settings.json"}


# ── Reading and writing client files ────────────────────────────────────────


def load_json(path: Path) -> dict:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as err:
        raise Unreadable(f"{path} is not readable JSON: {err}") from None
    if not isinstance(data, dict):
        raise Unreadable(f"{path}: the top level is not an object")
    return data


def dump_json(path: Path, data: dict) -> None:
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def glob_match(value: str, pattern: str) -> bool:
    """OpenCode's wildcard match: '*' is any run of characters, '?' one; a trailing ' *' is optional."""
    rx = re.sub(r"[.+^${}()|\[\]\\]", lambda m: "\\" + m.group(0), pattern.replace("\\", "/"))
    rx = rx.replace("*", ".*").replace("?", ".")
    if rx.endswith(" .*"):
        rx = rx[:-3] + "( .*)?"
    return re.fullmatch(rx, value.replace("\\", "/"), re.S) is not None


def opencode_state(rules: list, want: dict) -> str:
    """'ok', 'missing' or 'overridden' for one wanted rule in an OpenCode permissions array."""
    level = STRICTNESS[want["effect"]]
    last = -1
    for i, r in enumerate(rules):
        if (
            isinstance(r, dict)
            and r.get("action") == want["action"]
            and r.get("resource") == want["resource"]
            and STRICTNESS.get(r.get("effect"), -1) >= level
        ):
            last = i
    if last < 0:
        return "missing"
    for r in rules[last + 1:]:
        if (
            isinstance(r, dict)
            and isinstance(r.get("action"), str)
            and isinstance(r.get("resource"), str)
            and STRICTNESS.get(r.get("effect"), 3) < level
            and glob_match(want["action"], r["action"])
            and glob_match(want["resource"], r["resource"])
        ):
            return "overridden"
    return "ok"


def agent_overrides(data: dict, rules: list, want: dict) -> list[str]:
    """The agents whose own permissions array overrides one wanted rule. OpenCode appends an
    agent's rules (agents.<id>.permissions) after the file's own, and the last match wins, so a
    less strict rule there outweighs anything the top-level array holds."""
    agents = data.get("agents")
    if not isinstance(agents, dict):
        return []
    base = rules if opencode_state(rules, want) == "ok" else rules + [want]
    return [str(name) for name, agent in agents.items()
            if isinstance(agent, dict) and isinstance(agent.get("permissions"), list)
            and opencode_state(base + agent["permissions"], want) == "overridden"]


def apply_opencode(path: Path, plan: Plan, write: bool, out: list[str]) -> int:
    data = load_json(path)
    if "permissions" not in data and "permission" in data:
        out.append(f"  ! {path.name} uses the V1 'permission' key; move it to the V2 'permissions' array by hand")
        return len(plan.wanted)
    rules = data.get("permissions", [])
    if not isinstance(rules, list):
        raise Unreadable(f"{path}: 'permissions' is not a list")
    drift = stuck = 0
    for _effect, want, src in plan.wanted:
        state = opencode_state(rules, want)
        if state != "ok":
            drift += 1
            if write:
                rules.append(dict(want))
                out.append(f"  + {src} -> {json.dumps(want)} (was {state}; appended)")
            else:
                out.append(f"  ✗ {src} -> {json.dumps(want)} is {state}")
        # An agent's own rules come after the file's, so --write cannot outweigh them: they are
        # the owner's, reported and never changed.
        agents = agent_overrides(data, rules, want)
        if agents:
            stuck += 1
            out.append(f"  ✗ {src} -> {json.dumps(want)} is overridden by "
                       + ", ".join(f"agents.{a}.permissions" for a in agents)
                       + ", which OpenCode applies after these rules: change that rule by hand")
        elif state == "ok":
            out.append(f"  ✓ {src} -> {json.dumps(want)}")
    if write:
        if drift:
            data["permissions"] = rules
            dump_json(path, data)
        return stuck
    return drift + sum(1 for _e, want, _s in plan.wanted
                       if opencode_state(rules, want) == "ok" and agent_overrides(data, rules, want))


def toml_key(k: str) -> str:
    return k if TOML_BARE.fullmatch(k) else json.dumps(k)


def apply_codex(path: Path, plan: Plan, write: bool, out: list[str]) -> int:
    try:
        text = path.read_text(encoding="utf-8")
        data = tomllib.loads(text)
    except (OSError, UnicodeDecodeError, tomllib.TOMLDecodeError) as err:
        raise Unreadable(f"{path} is not readable TOML: {err}") from None
    servers = data.get("mcp_servers", {})
    drift = 0
    additions = []
    for _effect, (s, t), src in plan.wanted:
        server = servers.get(s) if isinstance(servers, dict) else None
        if not isinstance(server, dict):
            out.append(f"  - {src}: [mcp_servers.{toml_key(s)}] is not declared here, so nothing is written")
            continue
        tool = server.get("tools", {}).get(t) if isinstance(server.get("tools"), dict) else None
        label = f"[mcp_servers.{toml_key(s)}.tools.{toml_key(t)}] approval_mode = \"prompt\""
        if isinstance(tool, dict) and tool.get("approval_mode") == "prompt":
            out.append(f"  ✓ {src} -> {label}")
            continue
        drift += 1
        if tool is not None:
            out.append(f"  ✗ {src} -> {label}: the table exists with another value; set it by hand")
            continue
        additions.append(f"\n[mcp_servers.{toml_key(s)}.tools.{toml_key(t)}]\napproval_mode = \"prompt\"\n")
        out.append(f"  {'+' if write else '✗'} {src} -> {label}{' (appended)' if write else ' is missing'}")
    if write and additions:
        new = text + ("" if text.endswith("\n") or not text else "\n") + "".join(additions)
        try:
            tomllib.loads(new)
        except tomllib.TOMLDecodeError as err:
            out.append(f"  ! appending would break {path.name} ({err}); add the tables by hand")
            return drift
        path.write_text(new, encoding="utf-8")
        drift -= len(additions)
    return drift


def apply_gemini(path: Path, plan: Plan, write: bool, out: list[str]) -> int:
    data = load_json(path)
    tools = data.get("tools", {})
    if not isinstance(tools, dict):
        raise Unreadable(f"{path}: 'tools' is not an object")
    for key in ("exclude", "confirmationRequired"):
        if not isinstance(tools.get(key, []), list):
            raise Unreadable(f"{path}: tools.{key} is not a list")
    drift = 0
    for _effect, (key, name), src in plan.wanted:
        if name in tools.get(key, []):
            out.append(f"  ✓ {src} -> tools.{key} holds {json.dumps(name)}")
            continue
        drift += 1
        if write:
            tools.setdefault(key, []).append(name)
            out.append(f"  + {src} -> tools.{key} += {json.dumps(name)}")
        else:
            out.append(f"  ✗ {src} -> tools.{key} lacks {json.dumps(name)}")
    if write and drift:
        data["tools"] = tools
        dump_json(path, data)
        return 0
    return drift


APPLIERS = {"opencode": apply_opencode, "codex": apply_codex, "gemini-cli": apply_gemini}


# ── Asks left behind by an allow ────────────────────────────────────────────


def mcp_rule_parts(rule: str) -> tuple[str, str | None] | None:
    """'mcp__S__T' -> (S, T); 'mcp__S' and 'mcp__S__*' -> (S, None), the whole server; else None."""
    star = rule.endswith("__*") and NAME_SAFE.fullmatch(rule[:-3]) is not None
    tool, spec = (rule[:-3], None) if star else split_rule(rule)
    if spec is not None or not tool.startswith("mcp__"):
        return None
    if star:
        return (tool[5:], None) if mcp_parts(tool) is None and tool[5:] else None
    parts = mcp_parts(tool)
    if parts is None:
        return (tool[5:], None) if tool[5:] else None
    return (parts[0], None) if parts[1] == "*" else parts


def allowed_mcp(rules: list[tuple[str, str]]) -> tuple[set[str], set[str], callable]:
    """The servers settings.json allows a tool of, every server any of its MCP rules names, and a
    test of (S, T): true when an allow covers the tool and no ask or deny does (Claude Code's deny
    and ask outrank an allow)."""
    held: dict[str, list[tuple[str, str | None, str]]] = {"allow": [], "ask": [], "deny": []}
    for effect, rule in rules:
        parts = mcp_rule_parts(rule)
        if parts:
            held[effect].append((*parts, rule))

    def covers(effect: str, s: str, t: str) -> str | None:
        for rule_s, rule_t, rule in held[effect]:
            if rule_s == s and rule_t in (None, t):
                return rule
        return None

    def allows(s: str, t: str) -> str | None:
        if covers("ask", s, t) or covers("deny", s, t):
            return None
        return covers("allow", s, t)

    named = {s for effect in held for s, _t, _r in held[effect]}
    return {s for s, _t, _r in held["allow"]}, named, allows


def name_splits(name: str) -> list[tuple[str, str]]:
    """Every (S, T) an underscore-joined 'S_T' could stand for: a server name may hold '_'."""
    if not NAME_SAFE.fullmatch(name):
        return []  # a glob or other character: never a form this script writes
    return [(name[:i], name[i + 1:]) for i, c in enumerate(name) if c == "_" and 0 < i < len(name) - 1]


def stale_asks(client: str, path: Path, rules: list[tuple[str, str]]) -> list[str]:
    """Notes on each ask in the form this script writes for an mcp__S__T ask (OpenCode's
    top-level S_T rule, Codex's approval_mode = "prompt", Gemini CLI's mcp_S_T) whose tool
    settings.json now allows. The rule still prompts in that client. It is never removed and
    never counted as drift: whether the allow is meant for that client too is the owner's call.
    OpenCode's and Gemini CLI's names join server and tool with '_', and a server name may hold
    '_', so a rule is noted only when every reading of its name whose server settings.json
    names is a tool it allows: a rule still mapped from an ask is never noted."""
    servers, named, allows = allowed_mcp(rules)
    if not servers:
        return []
    found: list[tuple[str, list[tuple[str, str]]]] = []  # (client rule, its readings as (S, T))
    if client == "opencode":
        data = load_json(path)
        perms = data.get("permissions") if isinstance(data.get("permissions"), list) else []
        for i, r in enumerate(perms):
            if not (isinstance(r, dict) and r.get("effect") == "ask" and r.get("resource") == "*"
                    and isinstance(r.get("action"), str)):
                continue
            # OpenCode applies the last matching rule: a later rule for this action decides it.
            later = [x for x in perms[i + 1:] if isinstance(x, dict) and isinstance(x.get("action"), str)
                     and isinstance(x.get("resource"), str) and glob_match(r["action"], x["action"])
                     and glob_match("*", x["resource"])]
            if later and later[-1].get("effect") != "ask":
                continue
            found.append((json.dumps(r), name_splits(r["action"])))
    elif client == "codex":
        try:
            data = tomllib.loads(path.read_text(encoding="utf-8"))
        except (OSError, UnicodeDecodeError, tomllib.TOMLDecodeError) as err:
            raise Unreadable(f"{path} is not readable TOML: {err}") from None
        table = data.get("mcp_servers", {})
        for s in sorted(servers):
            server = table.get(s) if isinstance(table, dict) else None
            tools = server.get("tools") if isinstance(server, dict) else None
            for t, tool in (tools.items() if isinstance(tools, dict) else []):
                if isinstance(tool, dict) and tool.get("approval_mode") == "prompt":
                    found.append((f"[mcp_servers.{toml_key(s)}.tools.{toml_key(t)}] approval_mode = \"prompt\"", [(s, t)]))
    elif client == "gemini-cli":
        data = load_json(path)
        tools = data.get("tools", {})
        names = tools.get("confirmationRequired", []) if isinstance(tools, dict) else []
        for name in names if isinstance(names, list) else []:
            if isinstance(name, str) and name.startswith("mcp_"):
                found.append((f"tools.confirmationRequired holds {json.dumps(name)}", name_splits(name[4:])))
    notes = []
    for label, readings in found:
        verdicts = [allows(s, t) for s, t in readings if s in named]
        if verdicts and all(verdicts):
            notes.append(f"note: {label} still asks first, but settings.json allows {verdicts[0]}; "
                         "if the allow is meant for this client too, delete that rule by hand")
    return notes


# ── The run ─────────────────────────────────────────────────────────────────


def run(root: Path, clients: list[str], write: bool) -> int:
    rules = read_rules(root)
    print(f"Rules from {root / '.claude' / 'settings.json'}: "
          f"{sum(e == 'deny' for e, _ in rules)} deny, {sum(e == 'ask' for e, _ in rules)} ask, "
          f"{sum(e == 'allow' for e, _ in rules)} allow")
    total = stale = 0
    for client in clients:
        plan = PLANNERS[client](rules)
        out: list[str] = []
        rel = FILES.get(client)
        if rel is None:
            head = f"{client}: document only"
        elif not (root / rel).is_file():
            head = f"{client}: {rel} is not present; nothing checked or written"
        else:
            head = f"{client}: {rel}"
            total += APPLIERS[client](root / rel, plan, write, out)
            left_behind = stale_asks(client, root / rel, rules)
            stale += len(left_behind)
            out += [f"  {n}" for n in left_behind]
        print(f"\n{head}")
        if rel is not None and not (root / rel).is_file():
            out = [f"  · would hold {json.dumps(w[1]) if isinstance(w[1], dict) else w[1]} ({w[2]})" for w in plan.wanted]
        for line in out + [f"  {n}" for n in plan.notes]:
            print(line)
        for line in plan.unmapped:
            print(f"  not expressed: {line}")
        for line in plan.left:
            print(f"  left to the client: {line}")
    print()
    if stale:
        print(f"· {stale} client rule(s) still ask first for a tool settings.json allows; see the notes above "
              "(never removed, and not drift)")
    if total:
        print(f"✗ {total} rule(s) missing or overridden" + ("; they could not be written, so set them by hand" if write else "; run with --write to add them"))
        return 1
    print("✓ Every expressible rule is in place." if not write else "✓ Every expressible rule is in place; nothing else was changed.")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Carry the deny and ask rules of .claude/settings.json to Codex, Gemini CLI, "
        "OpenCode and Antigravity.",
        epilog="Exit codes: 0 = in place; 1 = drift; 2 = unreadable input or bad arguments.",
    )
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="report the plan and any drift (the default)")
    mode.add_argument("--write", action="store_true", help="add missing rules to client files that already exist")
    mode.add_argument("--self-test", action="store_true", help="prove every mapping in temporary folders")
    parser.add_argument("--client", action="append", choices=CLIENTS, help="limit the run to one client (repeatable)")
    parser.add_argument("--root", type=Path, help="the project root (default: the folder above .claude/)")
    try:
        args = parser.parse_args(argv)
    except SystemExit as exc:
        return 0 if exc.code == 0 else 2
    if args.self_test:
        return self_test()
    root = (args.root or Path(__file__).resolve().parent.parent).resolve()
    clients = [c for c in CLIENTS if c in (args.client or CLIENTS)]
    try:
        return run(root, clients, args.write)
    except Unreadable as err:
        print(f"error: {err}", file=sys.stderr)
        return 2


# ── Self-test ───────────────────────────────────────────────────────────────

SETTINGS = {
    "model": "opus",
    "permissions": {
        "allow": ["Bash(make *)", "WebSearch"],
        "ask": ["mcp__voice__speak", "mcp__my_srv__go", "Bash(git push *)"],
        "deny": [
            "AskUserQuestion",
            "Edit(**/*.pdf)",
            "Edit(build/**)",
            "Edit(**/generated/**)",
            "Edit(/out/x.txt)",
            "Edit(src/*.tex)",
            "Edit(//etc/**)",
            "Bash(rm -rf $(pwd))",
            "WebFetch",
        ],
    },
    "hooks": {},
}
OPENCODE = {
    "$schema": "https://opencode.ai/config.json",
    "model": "named/model",
    "compaction": {"auto": False},
    "permissions": [{"action": "edit", "resource": "notes/*", "effect": "deny"}],
}
GEMINI = {"model": {"name": "m"}, "mcpServers": {}}
CODEX = "# a comment the owner wrote\nmodel = 'm'\n\n[mcp_servers.voice]\ncommand = 'voice-mcp'\n"


def self_test() -> int:
    fails = 0
    probes = 0

    def check(label: str, ok: bool) -> None:
        nonlocal fails, probes
        probes += 1
        print(f"  {'✓' if ok else '✗'} {label}")
        fails += 0 if ok else 1

    def quiet(argv: list[str]) -> tuple[int, str]:
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf), contextlib.redirect_stderr(buf):
            code = main(argv)
        return code, buf.getvalue()

    print("▸ permissions --self-test\n")
    # An older Python: read from PYTHON_MIN, never typed.
    import ast
    import subprocess
    source = Path(__file__).read_text(encoding="utf-8")
    try:
        ast.parse(source, feature_version=(3, 8))
        parses = True
    except SyntaxError:
        parses = False
    check("the file parses as Python 3.8, so an old Python reaches the version check", parses)
    check("the version check runs before any other import",
          source.index("sys.version_info < PYTHON_MIN:") < source.index("\nimport argparse\n"))
    need = "%d.%d" % PYTHON_MIN
    check("the docstring states the minimum PYTHON_MIN sets",
          f"Python {need} or later (PYTHON_MIN, below)" in " ".join((__doc__ or "").split()))
    older = (PYTHON_MIN[0], PYTHON_MIN[1] - 1)

    def older_python(argv: list[str]) -> subprocess.CompletedProcess:
        code = ("import runpy, sys; sys.version_info = %r; sys.argv = [%r] + %r; "
                "runpy.run_path(sys.argv[0], run_name='__main__')" % (older + (0, "final", 0), str(Path(__file__)), argv))
        return subprocess.run([sys.executable, "-I", "-c", code], capture_output=True, text=True, check=False)

    for argv in (["--check"], ["--write"], ["--self-test"], []):
        r = older_python(argv)
        lines = r.stderr.splitlines()
        check(f"older Python: {' '.join(argv) or 'no option'} exits 2 with the framed ERROR message alone, on stderr",
              r.returncode == 2 and r.stdout == "" and r.stderr == too_old_text(older)
              and lines[0] == lines[-1] == RULE
              and lines[1] == (f"ERROR: the permissions script did NOT run, because this is Python "
                               f"{older[0]}.{older[1]} and it needs Python {need} or later.")
              and lines[3] == f"Upgrade to Python {need} or later, then run the command again.")
    r = older_python(["--help"])
    check("older Python: --help still prints the docstring", r.returncode == 0 and "PYTHON_MIN" in r.stdout and r.stderr == "")

    # The mappings themselves.
    check("Edit(**/*.pdf) -> *.pdf", edit_resources("**/*.pdf") == (["*.pdf"], ""))
    check("Edit(build/**) -> build/*", edit_resources("build/**") == (["build/*"], ""))
    check("Edit(**/generated/**) -> generated/* and */generated/*",
          edit_resources("**/generated/**") == (["generated/*", "*/generated/*"], ""))
    check("Edit(sample/src/parts/.base/**) -> sample/src/parts/.base/*",
          edit_resources("sample/src/parts/.base/**") == (["sample/src/parts/.base/*"], ""))
    check("Edit(/out/x.txt) -> out/x.txt", edit_resources("/out/x.txt") == (["out/x.txt"], ""))
    check("Edit(**/secret.txt) -> secret.txt and */secret.txt",
          edit_resources("**/secret.txt") == (["secret.txt", "*/secret.txt"], ""))
    check("bare Edit -> *", edit_resources(None) == (["*"], ""))
    for bad in ("src/*.tex", "//etc/**", "~/x/**", "a/**/b", "**/x?.md", "**/foo*.txt"):
        check(f"Edit({bad}) is reported, not approximated", edit_resources(bad)[0] is None)
    check("Bash(git push *) -> shell 'git push *'", shell_resource("git push *") == ("git push *", ""))
    check("Bash(npm run:*) -> shell 'npm run *'", shell_resource("npm run:*") == ("npm run *", ""))
    check("Bash(rm -rf $(pwd)) is reported", shell_resource("rm -rf $(pwd)")[0] is None)
    check("mcp__S__T splits at the first '__'", mcp_parts("mcp__my_srv__go__now") == ("my_srv", "go__now"))
    check("an MCP rule names one tool, or with mcp__S or mcp__S__* the whole server",
          [mcp_rule_parts(x) for x in ("mcp__a__b", "mcp__a", "mcp__a__*", "mcp__a__b__*", "mcp__a(x)", "Bash(x)")]
          == [("a", "b"), ("a", None), ("a", None), None, None, None])
    check("OpenCode's matcher: '*' crosses '/'", glob_match("a/b/c.pdf", "*.pdf") and glob_match("make", "make *"))

    rules = [(e, r) for e in ("deny", "ask", "allow") for r in SETTINGS["permissions"][e]]
    oc = opencode_plan(rules)
    wanted = [w[1] for w in oc.wanted]
    check("OpenCode: asks come before denies", [w["effect"] for w in wanted] == sorted((w["effect"] for w in wanted), key=STRICTNESS.get))
    check("OpenCode: mcp__voice__speak -> action voice_speak", {"action": "voice_speak", "resource": "*", "effect": "ask"} in wanted)
    check("OpenCode: AskUserQuestion is deferred", any("AskUserQuestion: deferred: unverified" in u for u in oc.unmapped))
    check("OpenCode: allow rules are left to the client", len(oc.left) == 2)
    check("OpenCode: an overriding later allow is drift",
          opencode_state([{"action": "edit", "resource": "*.pdf", "effect": "deny"},
                          {"action": "*", "resource": "*", "effect": "allow"}],
                         {"action": "edit", "resource": "*.pdf", "effect": "deny"}) == "overridden")
    check("OpenCode: a stricter owner rule satisfies an ask",
          opencode_state([{"action": "voice_speak", "resource": "*", "effect": "deny"}],
                         {"action": "voice_speak", "resource": "*", "effect": "ask"}) == "ok")
    gm = gemini_plan(rules)
    check("Gemini CLI: AskUserQuestion -> tools.exclude ask_user", ("exclude", "ask_user") in [w[1] for w in gm.wanted])
    check("Gemini CLI: mcp__voice__speak -> confirmationRequired mcp_voice_speak",
          ("confirmationRequired", "mcp_voice_speak") in [w[1] for w in gm.wanted])
    check("Gemini CLI: a server name with '_' is reported", any("mcp__my_srv__go" in u for u in gm.unmapped))
    check("Gemini CLI: path rules print a user policy", any("[[rule]]" in u for u in gm.unmapped))
    cx = codex_plan(rules)
    check("Codex: path rules are reported", any("Edit(build/**): cannot be expressed" in u for u in cx.unmapped))
    check("Codex: AskUserQuestion has nothing to write", any("AskUserQuestion: nothing to write" in u for u in cx.unmapped))
    ag = antigravity_plan(rules)
    check("Antigravity: document only", any("mcp(voice/speak)" in n for n in ag.notes))
    check("Antigravity: Edit(build/**) -> deny write_file(build)", any("deny write_file(build)" in n for n in ag.notes))
    check("Antigravity: Edit(**/*.pdf) is reported", any(u.startswith("Edit(**/*.pdf): cannot be expressed") for u in ag.unmapped))
    check("Antigravity: /how-to/** -> folder how-to", antigravity_folder("/how-to/**") == "how-to")
    check("Antigravity: Edit(/how-to/**) -> deny write_file(how-to)",
          any("deny write_file(how-to)" in n for n in antigravity_plan([("deny", "Edit(/how-to/**)")]).notes))
    # The guide's six denies: two are folders every client can hold, four name '*' and are reported.
    guide = [("deny", f"Edit(/how-to/{s})") for s in ("*.md", "docs/**", "src/*.md", "src/TEMPLATE-GUIDE/**",
                                                       "workflows/*.md", "workflows/syntek-*/**")]
    held = {"Edit(/how-to/docs/**)": "how-to/docs", "Edit(/how-to/src/TEMPLATE-GUIDE/**)": "how-to/src/TEMPLATE-GUIDE"}
    starred = [r for _e, r in guide if r not in held]
    check("OpenCode: the guide's two folder denies -> how-to/docs/* and how-to/src/TEMPLATE-GUIDE/*",
          [w[1]["resource"] for w in opencode_plan(guide).wanted] == [f"{f}/*" for f in held.values()])
    check("OpenCode: the guide's four '*' denies are reported, never widened",
          [u.split(":")[0] for u in opencode_plan(guide).unmapped] == starred)
    ag6 = antigravity_plan(guide)
    check("Antigravity: the guide's two folder denies -> deny write_file(how-to/docs), write_file(how-to/src/TEMPLATE-GUIDE)",
          all(any(f"{r} -> deny write_file({f})" in n for n in ag6.notes) for r, f in held.items()))
    check("Antigravity: the guide's four '*' denies are reported",
          [u.split(":")[0] for u in ag6.unmapped] == starred)
    shipped = [{"action": "edit", "resource": r, "effect": e} for r, e in (
        ("how-to/*", "deny"), ("how-to/src/project/*", "ask"), ("how-to/workflows/local/*", "ask"),
        ("how-to/docs/*", "deny"), ("how-to/src/TEMPLATE-GUIDE/*", "deny"))]
    check("OpenCode: the project folders' asks after how-to/* leave both guide denies in force",
          all(opencode_state(shipped, w[1]) == "ok" for w in opencode_plan(guide).wanted))
    check("OpenCode: an ask matching a guide folder, placed after its deny, overrides it",
          opencode_state(shipped[3:] + [{"action": "edit", "resource": "how-to/*", "effect": "ask"}],
                         shipped[3]) == "overridden")
    for bad in ("//how-to/**", "/**", "~/how-to/**", "/a/*/b/**"):
        check(f"Antigravity: {bad} names no folder", antigravity_folder(bad) is None)
    check("Gemini CLI: the policy sketch for **/*.pdf", '[^"]*/[^/"]*\\.pdf"' in gemini_policy("Edit(**/*.pdf)", "**/*.pdf"))

    # A project: check, write, write again.
    with tempfile.TemporaryDirectory(prefix="permissions-selftest-") as tmp:
        root = Path(tmp)
        (root / ".claude").mkdir()
        (root / ".claude" / "settings.json").write_text(json.dumps(SETTINGS), encoding="utf-8")
        r = ["--root", str(root)]
        code, text = quiet(r)
        check("no client file present: exit 0, nothing created",
              code == 0 and sorted(p.name for p in root.iterdir()) == [".claude"] and "is not present" in text)
        (root / ".codex").mkdir()
        (root / ".gemini").mkdir()
        (root / ".codex" / "config.toml").write_text(CODEX, encoding="utf-8")
        dump_json(root / ".gemini" / "settings.json", GEMINI)
        dump_json(root / "opencode.json", OPENCODE)
        before = {p: p.read_bytes() for p in (root / "opencode.json", root / ".gemini/settings.json", root / ".codex/config.toml")}
        code, text = quiet(r + ["--check"])
        check("--check on files lacking the rules exits 1", code == 1)
        check("--check changes nothing", all(p.read_bytes() == b for p, b in before.items()))
        code, _ = quiet(r + ["--write", "--client", "gemini-cli"])
        check("--client limits --write to one client",
              code == 0 and (root / "opencode.json").read_bytes() == before[root / "opencode.json"])
        code, _ = quiet(r + ["--write"])
        check("--write exits 0", code == 0)
        oc_after = load_json(root / "opencode.json")
        check("--write keeps every other key and its order",
              list(oc_after) == list(OPENCODE) and oc_after["model"] == "named/model")
        check("--write keeps the owner's rule first and appends denies last",
              oc_after["permissions"][0] == OPENCODE["permissions"][0]
              and oc_after["permissions"][-1]["effect"] == "deny")
        check("--write writes 2-space JSON with a trailing newline",
              (root / "opencode.json").read_text() == json.dumps(oc_after, indent=2) + "\n")
        gm_after = load_json(root / ".gemini" / "settings.json")
        check("Gemini CLI: tools.exclude and tools.confirmationRequired written",
              gm_after["tools"] == {"exclude": ["ask_user"], "confirmationRequired": ["mcp_voice_speak"]}
              and list(gm_after)[:2] == ["model", "mcpServers"])
        cx_text = (root / ".codex" / "config.toml").read_text()
        check("Codex: the declared server's tool gets approval_mode = \"prompt\", the rest untouched",
              cx_text.startswith(CODEX) and tomllib.loads(cx_text)["mcp_servers"]["voice"]["tools"]["speak"] == {"approval_mode": "prompt"}
              and "my_srv" not in cx_text)
        after = {p: p.read_bytes() for p in before}
        code, _ = quiet(r + ["--write"])
        check("a second --write changes nothing", code == 0 and all(p.read_bytes() == b for p, b in after.items()))
        code, _ = quiet(r + ["--check"])
        check("--check after --write exits 0", code == 0)
        # An ask the owner moves to allow: the client rules written for it are noted, never removed.
        written = {p: p.read_bytes() for p in before}
        moved = json.loads(json.dumps(SETTINGS))
        moved["permissions"]["ask"].remove("mcp__voice__speak")
        moved["permissions"]["allow"].append("mcp__voice__speak")
        (root / ".claude" / "settings.json").write_text(json.dumps(moved), encoding="utf-8")
        code, text = quiet(r + ["--check"])
        check("an ask moved to allow: --check exits 0 and notes the rule left in each client",
              code == 0 and text.count("settings.json allows mcp__voice__speak") == 3
              and '"action": "voice_speak"' in text and "[mcp_servers.voice.tools.speak]" in text
              and 'confirmationRequired holds "mcp_voice_speak"' in text
              and "3 client rule(s) still ask first" in text)
        code, _ = quiet(r + ["--write"])
        check("an ask moved to allow: --write removes nothing",
              code == 0 and all(p.read_bytes() == b for p, b in written.items()))
        moved["permissions"]["allow"][-1] = "mcp__voice"
        moved["permissions"]["ask"].append("mcp__voice__speak")
        (root / ".claude" / "settings.json").write_text(json.dumps(moved), encoding="utf-8")
        code, text = quiet(r + ["--check"])
        check("a server-wide allow with the tool still asked: no note", code == 0 and "note:" not in text)
        moved["permissions"]["ask"].remove("mcp__voice__speak")
        moved["permissions"]["allow"][-1] = "mcp__voice__*"
        (root / ".claude" / "settings.json").write_text(json.dumps(moved), encoding="utf-8")
        code, text = quiet(r + ["--check"])
        check("mcp__voice__* allows the whole server: the rule in each client is noted",
              code == 0 and text.count("settings.json allows mcp__voice__*") == 3)
        moved["permissions"]["allow"].pop()
        (root / ".claude" / "settings.json").write_text(json.dumps(moved), encoding="utf-8")
        code, text = quiet(r + ["--check"])
        check("an ask removed without an allow: no note (Claude Code asks by default)", code == 0 and "note:" not in text)
        for label, perms, oc_rules in (
            ("a rule still mapped from an ask, read through a shorter allowed server: no note",
             {"allow": ["mcp__a", "mcp__a__b_c"], "ask": ["mcp__a_b__c"], "deny": []},
             [{"action": "a_b_c", "resource": "*", "effect": "ask"}]),
            ("an owner's glob ask is never read as the script's form: no note",
             {"allow": ["mcp__voice"], "ask": [], "deny": []},
             [{"action": "voice_*", "resource": "*", "effect": "ask"}]),
            ("a later OpenCode allow already decides the action: no note",
             {"allow": ["mcp__voice__speak"], "ask": [], "deny": []},
             [{"action": "voice_speak", "resource": "*", "effect": "ask"},
              {"action": "voice_speak", "resource": "*", "effect": "allow"}]),
        ):
            (root / ".claude" / "settings.json").write_text(json.dumps({"permissions": perms}), encoding="utf-8")
            keep = (root / "opencode.json").read_bytes()
            dump_json(root / "opencode.json", {"permissions": oc_rules})
            code, text = quiet(r + ["--check", "--client", "opencode"])
            check(label, code == 0 and "note:" not in text)
            (root / "opencode.json").write_bytes(keep)
        (root / ".claude" / "settings.json").write_text(
            json.dumps({"permissions": {"allow": ["mcp__a", "mcp__a_b"], "ask": [], "deny": []}}), encoding="utf-8")
        keep = (root / "opencode.json").read_bytes()
        dump_json(root / "opencode.json", {"permissions": [{"action": "a_b_c", "resource": "*", "effect": "ask"}]})
        code, text = quiet(r + ["--check", "--client", "opencode"])
        check("every reading allowed: one note for one rule", code == 0 and text.count("note:") == 1)
        (root / ".claude" / "settings.json").write_text(
            json.dumps({"permissions": {"allow": ["mcp__voice__read_aloud"], "ask": [], "deny": []}}), encoding="utf-8")
        dump_json(root / "opencode.json", {"permissions": [{"action": "voice_read_aloud", "resource": "*", "effect": "ask"}]})
        gkeep = (root / ".gemini" / "settings.json").read_bytes()
        dump_json(root / ".gemini" / "settings.json", {"tools": {"confirmationRequired": ["mcp_voice_read_aloud"]}})
        code, text = quiet(r + ["--check", "--client", "opencode", "--client", "gemini-cli"])
        check("a tool name holding '_' (read_aloud) is still noted in OpenCode and Gemini CLI",
              code == 0 and text.count("settings.json allows mcp__voice__read_aloud") == 2)
        (root / "opencode.json").write_bytes(keep)
        (root / ".gemini" / "settings.json").write_bytes(gkeep)
        (root / "opencode.json").write_bytes(keep)
        (root / ".claude" / "settings.json").write_text(json.dumps(SETTINGS), encoding="utf-8")
        data = load_json(root / "opencode.json")
        data["permissions"] = [p for p in data["permissions"] if p.get("resource") != "build/*"]
        dump_json(root / "opencode.json", data)
        code, text = quiet(r + ["--check", "--client", "opencode"])
        check("a dropped rule is drift, named", code == 1 and '"build/*"' in text and "missing" in text)
        data["permissions"].append({"action": "edit", "resource": "*", "effect": "allow"})
        dump_json(root / "opencode.json", data)
        quiet(r + ["--write", "--client", "opencode"])
        code, _ = quiet(r + ["--check", "--client", "opencode"])
        check("--write re-asserts an overridden deny after the broad allow", code == 0)
        data = load_json(root / "opencode.json")
        data["agents"] = {"build": {"permissions": [{"action": "voice_*", "resource": "*", "effect": "allow"}]}}
        dump_json(root / "opencode.json", data)
        code, text = quiet(r + ["--check", "--client", "opencode"])
        check("OpenCode: an agent's own allow that overrides an ask is drift, named",
              code == 1 and "agents.build.permissions" in text and "voice_speak" in text)
        code, text = quiet(r + ["--write", "--client", "opencode"])
        check("OpenCode: --write cannot outweigh an agent's rule: exit 1, and the agent's rule is kept",
              code == 1 and load_json(root / "opencode.json")["agents"] == data["agents"])
        data["agents"] = {"build": {"permissions": [{"action": "voice_*", "resource": "*", "effect": "allow"},
                                                     {"action": "voice_speak", "resource": "*", "effect": "ask"}]}}
        dump_json(root / "opencode.json", data)
        code, _ = quiet(r + ["--check", "--client", "opencode"])
        check("OpenCode: an agent whose own later ask restores the prompt is no drift", code == 0)
        del data["agents"]
        dump_json(root / "opencode.json", data)
        (root / ".gemini" / "settings.json").write_text("{ // a comment\n}\n", encoding="utf-8")
        code, _ = quiet(r + ["--check"])
        check("an unreadable client file exits 2", code == 2)
        (root / ".gemini" / "settings.json").unlink()
        (root / ".claude" / "settings.json").write_text("{", encoding="utf-8")
        code, _ = quiet(r)
        check("an unreadable settings.json exits 2", code == 2)
        code, _ = quiet(["--client", "nobody"])
        check("an unknown client exits 2", code == 2)
        check("no file or folder was created", sorted(os.listdir(root)) == [".claude", ".codex", ".gemini", "opencode.json"])

    print()
    if fails:
        print(f"✗ Self-test failed: {fails} of {probes} probes.")
        return 1
    print(f"✓ Self-test passed — {probes} probes.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
