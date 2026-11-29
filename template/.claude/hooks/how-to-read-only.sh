#!/usr/bin/env bash
# how-to-read-only.sh — stop a session's file tools editing or writing in the user guide, how-to/,
# but for the project's own two folders there.
#
# Registered in .claude/settings.json under hooks.PreToolUse, matcher
# "Edit|Write|MultiEdit|NotebookEdit". The entry resolves this script from the git root and
# exits 0 where there is no root or no script, so a missing script is a silent no-op: it runs
# before every edit, and an error there would show on each one.
#
# how-to/ is the user guide the project's templates ship, and it is read-only. The project's rules
# say so, .claude/settings.json denies edits to the guide's own files, and every template update
# puts the guide's files back as the template wrote them. This hook refuses a file tool's edit or
# write at or under the project's how-to/ whatever the settings say, so a deny rule that was
# removed, or a session started in a subfolder, never opens the guide. It judges the path the tool
# names, as written and as the disk resolves it, never the file's contents. It does not read shell
# commands: the rules alone keep a shell command out of the guide, and a template's update, which
# runs as a shell command, is never stopped. Written for macOS, Linux and WSL; on native Windows
# it may let a write through.
#
# Two folders there are the project's own, and a session may write in them: how-to/src/project/
# (its own guide chapters) and how-to/workflows/local/ (its own procedures). LOCAL, below, names
# them. A target is let through only where the path as written and the path the disk resolves
# both lie in one of them, judged folder by folder in any letter case: a link from either folder
# back into the guide, a '..' that climbs out of it and a folder that is itself a link into the
# guide are still refused. A folder that is a link to somewhere outside the guide is the
# owner's choice and is let through.
#
# It needs Python 3.14 or later (PYTHON_MIN, below). On an older python3 it judges nothing: it
# lets the call through and prints, on stdout, the JSON that has Claude Code warn the person
# (systemMessage) and the session (additionalContext) that it did NOT work and that Python needs
# upgrading. It makes no permission decision there, so the deny rules still apply, but they name
# only the guide's own files (how-to/*.md, how-to/docs/, how-to/src/*.md,
# how-to/src/TEMPLATE-GUIDE/, how-to/workflows/*.md and how-to/workflows/syntek-*/): any other
# path under how-to/, and a link from either of the project's two folders back into the guide,
# stays unguarded until Python is upgraded. The Python below parses as Python 3.8, so an old
# python3 reaches that warning, never a SyntaxError.
#
# stdin  = the PreToolUse JSON payload (tool_name, tool_input, cwd).
# stderr = on a refusal, the reason, which the session reads.
# stdout = on a python3 older than PYTHON_MIN, the warning JSON; otherwise nothing.
# Exit codes: 2 = refused (the target is in how-to/, outside the project's two folders there) ·
# 0 = anything else, an older python3 (with its warning), bad input, a missing python3 and the
# hook's own errors included: a guard that errs must never block other work.
set -uo pipefail

command -v python3 >/dev/null 2>&1 || exit 0
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." 2>/dev/null && pwd)" || exit 0

IFS= read -r -d '' GUARD <<'PY'
import json
import os
import sys

# The one place the minimum is set: the move to a newer Python changes this line and the
# header above, nothing else.
PYTHON_MIN = (3, 14)
FIELDS = {"Edit": "file_path", "Write": "file_path", "MultiEdit": "file_path",
          "NotebookEdit": "notebook_path"}
GUIDE = "how-to"
# The project's own folders in the guide, as the folders below GUIDE, compared in any letter case.
LOCAL = (("src", "project"), ("workflows", "local"))
REASON = ("how-to/ is the user guide this project's templates ship, and it is read-only: no "
          "session edits, writes or deletes a file there, and every template update puts the "
          "guide's files back. Record how this project departs from the guide where the "
          "project's rules under .claude/rules/ say a departure is recorded. The project's own "
          "guide chapters go in how-to/src/project/ and its own procedures in "
          "how-to/workflows/local/, the two folders of how-to/ a session may write in (a link "
          "from either back into the guide is refused); keep its other notes outside how-to/.")


def within(path, top):
    a, b = os.path.normcase(path), os.path.normcase(top)
    try:
        return os.path.commonpath([a, b]) == b
    except ValueError:
        return False


def below(path, top):
    """The names of path's parts below top, where top or a folder the disk holds as the same one
    is an ancestor of path (or path itself); None where it is not."""
    a, b, parts = os.path.normcase(path), os.path.normcase(top), []
    while True:
        if a == b:
            return parts[::-1]
        try:
            if os.path.lexists(path) and os.path.exists(top) and os.path.samefile(path, top):
                return parts[::-1]
        except OSError:
            pass
        parent = os.path.dirname(path)
        if parent == path:
            return None
        parts.append(os.path.basename(path))
        path, a = parent, os.path.normcase(parent)


def local_part(parts):
    """True where parts, below the guide, name a path inside one of the LOCAL folders."""
    return (parts is not None and len(parts) > 2
            and (parts[0].casefold(), parts[1].casefold()) in LOCAL)


def exempt(raw, root, tops):
    """True only where the target lies in one of the project's own folders both as written (raw,
    normalised) and as the disk resolves it. As written: the guide's name then a LOCAL folder,
    in any letter case, or a path outside the guide altogether (a link elsewhere to a LOCAL
    folder). As resolved: inside the guide, only in a LOCAL folder; outside it, only in the
    place the written LOCAL folder resolves to (a folder that is a link to elsewhere)."""
    target = os.path.normpath(raw)
    home = None
    for top in tops:
        if within(target, top):
            parts = os.path.relpath(target, top).split(os.sep)
            if parts[0].casefold() == GUIDE:
                if not local_part(parts[1:]):
                    return False
                home = os.path.realpath(os.path.join(top, *parts[:3]))
    guide = os.path.realpath(os.path.join(root, GUIDE))
    for real in {os.path.realpath(raw), os.path.realpath(target)}:
        inside = below(real, guide)
        if inside is not None:
            if not local_part(inside):
                return False
        elif home is None or below(real, home) is None:
            return False
    return True


def refused(payload, root):
    tool, given = payload.get("tool_name"), payload.get("tool_input")
    if not isinstance(tool, str) or tool not in FIELDS or not isinstance(given, dict):
        return False
    target = given.get(FIELDS[tool])
    if not isinstance(target, str) or not target:
        return False
    # The name the client will write: a lone surrogate becomes U+FFFD, as in Node. A NUL names
    # no file the disk can judge.
    target = node_name(target)
    if "\0" in target:
        return True
    base = payload.get("cwd")
    if not isinstance(base, str) or not os.path.isabs(base) or "\0" in base:
        base = os.getcwd()
    raw = os.path.join(node_name(base), os.path.expanduser(target))
    target = os.path.normpath(raw)
    tops = {os.path.normpath(root), os.path.realpath(root)}
    try:
        if exempt(raw, root, tops):
            return False
    except (OSError, ValueError):
        pass  # not shown to lie in a folder of the project's own; judged below
    if any(within(target, os.path.join(top, GUIDE)) for top in tops):
        return True
    try:
        return resolved(target, root, tops)
    except (OSError, ValueError):
        # The disk cannot say where the target leads: refused inside the project or past a link,
        # let through only outside the project and through no link.
        return any(within(target, top) for top in tops) or linked(target)


def node_name(path):
    """path as Node writes it: each lone surrogate replaced by U+FFFD."""
    return path.encode("utf-16", "surrogatepass").decode("utf-16", "replace")


def linked(path):
    """True where path or a folder on the way to it is a link, or the disk cannot say."""
    while True:
        try:
            os.lstat(path)
        except FileNotFoundError:
            pass
        except (OSError, ValueError):
            return True
        if os.path.islink(path):
            return True
        parent = os.path.dirname(path)
        if parent == path:
            return False
        path = parent


def resolved(target, root, tops):
    """True where the target, as the disk resolves it, lies in the guide."""
    guide = os.path.join(root, GUIDE)
    if os.path.isdir(guide) and not os.path.islink(guide):
        # A link into the guide, or the guide named in another letter case on a disk that
        # ignores case. Only where the guide is a real folder: a guide that is a link would
        # otherwise lock whatever folder it points at.
        if within(os.path.realpath(target), os.path.realpath(guide)):
            return True
        for top in tops:
            if within(target, top):
                first = os.path.relpath(target, top).split(os.sep)[0]
                if first != GUIDE and first.casefold() == GUIDE:
                    try:
                        if os.path.samefile(os.path.join(top, first), guide):
                            return True
                    except OSError:
                        pass
    return False


def too_old(version):
    """The warning JSON for a python3 older than PYTHON_MIN: no permission decision, so the call
    goes ahead under the usual rules; Claude Code shows systemMessage to the person and adds
    additionalContext to the session."""
    need, have = "%d.%d" % PYTHON_MIN, "%d.%d" % tuple(version[:2])
    person = ("WARNING: the guide guard did NOT work: python3 here is Python %s, and the guard "
              "needs Python %s or later. It let this call through unchecked: the deny rules keep "
              "edits out of the guide's own files only, and any other path under how-to/, or a "
              "link from the project's two folders back into the guide, is unguarded. Upgrade to "
              "Python %s or later." % (have, need, need))
    session = ("The project's guide guard, .claude/hooks/how-to-read-only.sh, did not run for this "
               "call: python3 here is Python %s, and the guard needs Python %s or later, so it let "
               "the call through unchecked and will do so for every edit until Python is upgraded. "
               "how-to/ is still read-only under the project's rules, but the deny rules cover only "
               "the guide's own files: any other path under how-to/, and a link from "
               "how-to/src/project/ or how-to/workflows/local/ back into the guide, is unguarded. "
               "The person has to upgrade to Python %s or later for the guard to work, and needs "
               "to hear this from the session." % (have, need, need))
    return json.dumps({"systemMessage": person,
                       "hookSpecificOutput": {"hookEventName": "PreToolUse", "additionalContext": session}})


def main():
    if sys.version_info < PYTHON_MIN:
        try:
            sys.stdin.buffer.read()   # the whole call, so the client never writes to a closed pipe
        except Exception:
            pass
        sys.stdout.write(too_old(sys.version_info) + "\n")
        sys.stdout.flush()
        return 0
    try:
        payload = json.loads(sys.stdin.buffer.read().decode("utf-8", "replace"))
    except ValueError:
        return 0
    if isinstance(payload, dict) and refused(payload, sys.argv[1]):
        sys.stderr.write(REASON + "\n")
        return 2
    return 0


try:
    code = main()
except Exception:
    code = 0
sys.exit(code)
PY

rc=0
python3 -I -c "$GUARD" "$ROOT" || rc=$?
[ "$rc" -eq 2 ] && exit 2
exit 0
