#!/usr/bin/env bash
#
# coexist-test.sh — Prove syntek-media shares a project with the real syntek-author, both ways.
#
#                   Media is applied to repositories syntek-author made (DESIGN.md D4, Section
#                   8), and both templates update the same project for years. That works only if
#                   neither can write over the other: each keeps its own answers file, its own
#                   rules folder and its own skills, and the shared files both ship are seeds in
#                   both — written by whichever came first, updated by neither (D11). Nothing
#                   fails loudly when that breaks. A copy that collides stops only for want of
#                   a terminal; an update that collides writes conflict markers into the other
#                   template's files, on some later day, in the author's project (Section 10).
#                   So this test takes the REAL syntek-author — a snapshot of the --author
#                   working tree, uncommitted work included — and, per brand kind:
#
#                     1. renders syntek-author with the paired DOC_TYPE and commits it, then runs
#                        syntek-author's own doc-references.sh on it;
#                     2. applies media over it WITHOUT --overwrite, and runs that audit again;
#                     3. changes one template-owned file in each template, and updates both;
#                     4. updates each again with nothing changed;
#                     5. deletes a shared file and updates media;
#                     6. updates media with one platform and one media kind taken away;
#                     7. applies the two the other way round in a fresh project, then updates
#                        syntek-author and media there;
#                     8. once per run, copies media over a syntek-author project whose how-to/
#                        was deleted, as one older than v0.6.0 has none.
#
#                   Thirty-one checks per brand kind (13, 20, 22 and 23 once per run):
#                     1. Media applies over the syntek-author project without --overwrite —
#                        nothing it ships collides with what is there.
#                     2. Both answers files exist, under different names.
#                     3. syntek-author's update succeeds and delivers its change.
#                     4. Media's update succeeds and delivers its change.
#                     5. Each template's changed file survives the other's update.
#                     6. No file is owned by both: a path one template renders and does not seed
#                        is never shipped by the other.
#                     7. No conflict is left behind (no *.rej file, no conflict marker).
#                     8. Media's copy changed no byte that was there, but for the entries its
#                        baseline task adds once to .claude/settings.json (D81): every other
#                        difference there (a key removed or changed, an entry reordered, an
#                        entry migrations/family-refresh.json does not list) is a finding
#                        (_common.sh sm_settings_offered_only).
#                     9. syntek-author's update touched only its own paths and answers file.
#                    10. Media's update touched only its own paths (B_OWNED: what media's copy
#                        added) and its answers file.
#                    11. A second syntek-author update changes nothing — no media file perturbed
#                        its three-way merge.
#                    12. Existing author shared paths and newly filled media shared paths
#                        retain their bytes and link targets through both updates (D73, D76:
#                        .agents/skills and .agents/mcp_config.json, never the folder itself,
#                        whose entries carry the fingerprint), D84's fourteen how-to paths
#                        among them, which keep syntek-author's bytes; .claude/settings.json
#                        apart from the entries media's baseline task added once (D81).
#                    13. No media skill or top-level path shares a name with anything in
#                        syntek-author's template/ — every variant, read from the live tree —
#                        the shared files, the .claude/ and .codex/ containers, and the
#                        family-shared set excepted (D80: the seven family skills and every
#                        top-level entry a family path passes through, .gemini, handoffs,
#                        opencode.json and, since 0.6.0, how-to (D84) among them, are both
#                        templates' by design).
#                    14. Both rules folders are present: .claude/rules/syntek-author/ and
#                        .claude/rules/syntek-media/.
#                    15. Media first, then syntek-author: both apply without --overwrite.
#                    16. A second media update with no template change leaves
#                        `git status --porcelain` empty.
#                    17. A shared file deleted and committed (.claude/skills/CLAUDE.md) stays
#                        absent after media's update. Asserted on media's step only:
#                        syntek-author's update recreates its own seeds by design.
#                    18. A media update that removes one platform and one media kind succeeds,
#                        changes only paths in B_OWNED (and media's answers file), and leaves
#                        every syntek-author file byte-identical. Each is the project's value
#                        with the most catalogue paths (_common.sh removable_value; DESIGN.md
#                        Section 7): podcast and audiobook for author-nonfiction, so the
#                        removal that deletes a whole gated folder is the one proved.
#                    19. Media's copy output (without --quiet) carries every _message_after_copy
#                        line of _common.sh's lists: the shared files (D84's fourteen among them
#                        since 0.6.0) and the skip rule, each D13 allow, ask and Edit deny, the
#                        ELEVENLABS_MCP_BASE_PATH line, the filter.lfs.required line, the check
#                        --setup line and the -a update command, run as uvx --python '>=3.14'
#                        copier (D81); since 0.6.0 item (2)'s 'did NOT run' line, the guide
#                        guard and the data-root guard that no lane offers (D81, D84); and
#                        Section 8's lines: Copier's 'conflict' then 'skip' is expected, the
#                        optional line in .claude/CLAUDE.md, and nothing to add to .gitignore
#                        or .mcp.json. It also never carries D84's copy-time warning, which
#                        check 23 proves prints where syntek-author's guide is missing.
#                    20. syntek-author-names.txt equals the names of the --author tree. Drift
#                        fails: run --refresh-names, re-check every new name against media's
#                        paths, and record the new baseline in CHANGELOG.md (DESIGN.md D27).
#                    21. syntek-author's own doc-references.sh, run on the composite, reports
#                        nothing it does not report on the syntek-author-only project.
#                    22. Media's family-shared.json agrees with the --author tree's own
#                        (DESIGN.md D80, D85): the --author manifest exists, is syntek-author's
#                        format 1, and records release SM_FAMILY_RELEASE, the tag media vendors
#                        from (CI pins the same tag as SYNTEK_AUTHOR_TAG); every file media
#                        vendors is listed there with the same kind, scope, size, SHA-256, mode
#                        and link target, and every block with the same markers, destination,
#                        size and SHA-256; every file or block it lists is one media vendors,
#                        none deferred since 0.6.0 (D81: SM_FAMILY_DEFERRED is empty), so a
#                        family file added in a later tag fails until it is adopted; and
#                        _common.sh's family asks, denies (the guide's Edit(/how-to/**) among
#                        them, D84), top-level values (autoCompactEnabled, idleCompaction,
#                        outputStyle) and hooks equal the --author tree's own settings seed (its
#                        gates removed), which media's seed copies (D13 as D80, D81 and D84
#                        amend it). Since 0.6.0 it also holds the family lists of media's
#                        migrations/family-refresh.json (its refresh paths and restore, its
#                        hooks, the AskUserQuestion deny, syntek-author D54's asks and deny,
#                        the guide's deny, the three top-level values and the mcp lane) to the
#                        --author tree's own, and _common.sh's SM_BASELINE_TASK to the
#                        --author tree's last _tasks entry (D81).
#                        Together with shipped-seeds.sh checks 21–27, which hold
#                        media's files to its manifest, it proves the vendored bytes are the
#                        tag's. Against syntek-author's main (CI's advisory job) it reports the
#                        drift the next adoption will take.
#                    23. Once per run, media's copy over a syntek-author project without its
#                        guide (the first kind's syntek-author render with how-to/ deleted and
#                        committed, as a syntek-author older than v0.6.0 has none) succeeds and
#                        prints D84's copy-time warning, naming
#                        how-to/src/TEMPLATE-GUIDE/syntek-author/01-overview.md beside
#                        .copier-answers.syntek-author.yml; check 19's copy over the full render
#                        never prints it (Copier's own 'Running task' lines, which echo the
#                        command, are left out of both).
#                    24. In each composite, syntek-author's `make lint SCOPE=how-to/src` and
#                        `make flags SCOPE=how-to/src` print no line naming a file under
#                        media's chapters, how-to/src/TEMPLATE-GUIDE/syntek-media/ (DESIGN.md
#                        Section 6.18; syntek-author D56). The output is parsed, never STRICT=1's
#                        exit, which also counts syntek-author's own files and the shared
#                        chapters. A named SKIP where the --author tree's VERSION is older than
#                        0.6.0 or make is absent; a SKIP is never a pass.
#                    25. In both orders (check 2's project and step 7's), after the copies and
#                        again after both templates' updates: each hook entry (its event,
#                        matcher and command) stands exactly once in .claude/settings.json;
#                        each MCP server media's refresh data lists stands exactly once in
#                        .mcp.json and in the MCP file of each client either answers file
#                        records (.agents/mcp_config.json, .gemini/settings.json and
#                        opencode.json at their JSON keys, .codex/config.toml as TOML tables),
#                        where that file exists; and both templates' records,
#                        refs/syntek-author/template and refs/syntek-media/template, stand side
#                        by side (D81; syntek-author D51, D52).
#                    26. In both orders (the over-author project of steps 1–2, and step 7's
#                        media-first project, check 15's), lessons planted after the first
#                        copy and committed — at learning/<topic>/ one marked `Template:
#                        syntek-author`, one `Template: syntek-media` and one unmarked, at
#                        learning/syntek-author/<topic>/ and at learning/syntek-media/<topic>/
#                        — stay byte for byte through the second copy and both templates'
#                        updates, with no conflict marker or *.rej under learning/ and no line
#                        of media's copy or update output naming a path there (DESIGN.md D86;
#                        syntek-author D57). Invented topics, written at run time.
#                    27. In both orders, media's copy and media's update leave
#                        learning/CONTEXT.md and learning/CLAUDE.md as syntek-author's render
#                        left them (its bytes, or their absence), and media's render record,
#                        refs/syntek-media/template, holds no path under learning/ (D86;
#                        syntek-author D57, mirroring its checks 51 and 52).
#                    28. In each composite (both orders, after both updates), in a scratch copy
#                        whose two answers files record DATA_STORE external (the layout keys
#                        made to agree, invented where missing), then repo: no folder media's
#                        map names equals, contains or lies inside a folder another template's
#                        map names; syntek-author's own resolver,
#                        `.claude/syntek-author-dataroot.py status`, run without
#                        SYNTEK_DATA_ROOT, reports no map it cannot read and no two maps that
#                        'claim one folder'; and its `store` exits 0 (D86). The maps are the
#                        --author tree's and media's own, so a later syntek-author claim under
#                        production/ fails here.
#                    29. In each composite (both orders, after both updates), media's scoped
#                        rules (SM_SCOPED_RULES) still open with exactly their SM_RULE_PATHS_*
#                        frontmatter, syntek-author's rules 04 and 09 still open with --- then
#                        paths:, and no other media rules file opens with ---, so neither
#                        update strips or adds the other's frontmatter (DESIGN.md D87;
#                        syntek-author D59). The composite's always-loaded total, counted as
#                        syntek-author's check 24 counts it, is logged for the release entry,
#                        never a finding.
#                    30. In each composite (both orders, after both updates), media's unscoped
#                        share is over SM_COMPANION_SHARE (DESIGN.md D88; syntek-author D59
#                        'Combined'): every .claude/rules/syntek-media/*.md without paths
#                        frontmatter, with each file it imports that the root files do not
#                        already load, counted as shipped-brands.sh check 18 counts it, the
#                        five largest named. The share is logged beside check 29's total.
#                        Copies here take media's defaults, so shipped-brands.sh check 18 holds
#                        the cap for every platform and media kind.
#                    31. In a fresh scratch copy of each composite (both orders, after both
#                        updates) for each resolver, .claude/syntek-author-dataroot.py and
#                        .claude/syntek-media-dataroot.py, under each store with a data root of
#                        its own (marked, named by SYNTEK_DATA_ROOT, under ${TMPDIR:-/tmp}): an
#                        `add` of a clip in production/src/footage/raw/ under a role the folder
#                        does not bind (asset, and under repo generated too) exits 2 and writes
#                        no production/src/footage/external.toml; `--role footage` files it under
#                        external (exit 0, the storage manifest written) and writes nothing under
#                        repo (exit 0, nothing under the root); and under external, with the
#                        work-tree copies removed, a whole `pull` prints its 'pull leaves out
#                        production/src/footage' line and restores a file filed in research/src/
#                        (a folder syntek-author's map claims in every composite) but not the
#                        clip, which `pull 'production/src/footage/*'` restores (DESIGN.md D89;
#                        syntek-author D61). D86's claim is held only by the rules without the
#                        binding, and a whole pull would copy every footage file to a machine.
#                        The clips are fake bytes written at run time. It cannot check `plan
#                        --copy`, a path that reaches the folder through a link, or a resolver
#                        older than v0.11.0, which ignores both keys; nor any role but the two
#                        it tries, and the resolver's own self-test covers the rest.
#
#                   Without syntek-author (no --author, no SYNTEK_AUTHOR_DIR, no
#                   ../syntek-author) the test prints a named SKIP and exits 0. A SKIP is never
#                   a pass, and a release is never tagged on one (D27).
#
#                   --refresh-names writes syntek-author-names.txt from the --author tree — a
#                   header naming the date and syntek-author's commit "plus working tree", then
#                   one sorted line per name — prints what moved, and runs nothing else. It is
#                   the only writer of that file.
#
#                   Copier prints a MissingFileWarning on a fresh copy (the previous answers are
#                   read through _external_data, D14). It is expected and never a finding. Since
#                   0.6.0 every copy runs the baseline task and every update the family update
#                   script, on the Python that runs Copier (3.14, which _common.sh pins); over
#                   syntek-author its own baseline adds its own entries to a media-first
#                   settings.json, which is expected and no finding of checks 15 or 25.
#
#                   Numbers are stable identifiers. Append, never renumber.
#
#                   What it CANNOT check: a syntek-author release that does not exist yet, or a
#                   collision only some answer combination this test does not render would
#                   reveal (check 13 reads every variant's NAMES, not every variant's files).
#                   Nor that the --author tree IS the tag its manifest names: check 22 reads the
#                   manifest's release, which syntek-author's own family-shared.sh check 1 ties
#                   to its tags; a working tree that edits a family file without --write leaves
#                   its manifest behind, which that audit, not this one, reports. Nor a copy over
#                   a real syntek-author older than v0.6.0 through the whole flow, for which
#                   check 23's render with its guide deleted stands in (DESIGN.md Section 11).
#
# SELF-TEST. --self-test runs the whole flow with the fixture syntek-author and the fixture
#            media of _common.sh (no real syntek-author needed), proves the result clean, then
#            mutates the result once per check and asserts exactly one finding each. For checks
#            27 and 28 the fixture syntek-author also ships a learning/ pair, a map of its own
#            and the family resolver under its name, as the real one does since v0.8.0; for
#            check 29 it ships rules 04 and 09 with paths frontmatter, as the real one does
#            since its D59, and the fixture media its rules 04 with SM_RULE_PATHS_04. For check
#            31 the fixture syntek-author's map also claims research/src, which it ships, and
#            the fixture media ships its real map, resolver and production/src/footage/raw/.
#
# Requirements: bash 4.3+, git, rsync, uvx (or COPIER_CMD), python3 3.14 or later, make (check
#               24; without it a named SKIP). Network on the first uvx run only. A syntek-author
#               working tree for the real run.
#
# Usage: coexist-test.sh [--root DIR] [--author DIR] [--brand-kind K[,K…]] [--refresh-names]
#                        [--quiet] [--self-test] [--help]
#
# Exit codes:  0 = the two templates share every project cleanly, or a named SKIP
#              1 = finding(s), or the self-test no longer separates
#              2 = script error (bad arguments, missing tools, an --author that is not
#                  syntek-author, --refresh-names without one)

set -euo pipefail
SCRIPT_NAME="coexist-test.sh"
# shellcheck source=_common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_common.sh"

SELF_TEST=false
REFRESH=false
AUTHOR_ARG=""
KINDS="$SM_KINDS"

usage() {
  cat <<'EOF'
coexist-test.sh — Prove syntek-media shares a project with the real syntek-author, both ways

Usage: coexist-test.sh [--root DIR] [--author DIR] [--brand-kind K[,K…]] [--refresh-names]
                       [--quiet] [--self-test] [--help]

  --root DIR         The syntek-media repository (default: this repository)
  --author DIR       The syntek-author working tree (default: $SYNTEK_AUTHOR_DIR, else
                     ../syntek-author; none = a named SKIP)
  --brand-kind LIST  Which kinds to test (default: business,author-fiction,author-nonfiction)
  --refresh-names    Rewrite syntek-author-names.txt from the --author tree, and stop
  --quiet            Print findings only
  --self-test        Prove the checks still fire against the fixture templates
  --help             Show this message

Exit codes: 0 = coexist cleanly, or SKIP (named)  1 = finding(s), or the self-test no longer
            separates  2 = script error
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)          [[ $# -gt 1 ]] || die "--root needs a value"; SM_ROOT="$(cd "$2" && pwd)" || die "no such directory: $2"; shift 2 ;;
    --author)        [[ $# -gt 1 ]] || die "--author needs a value"; AUTHOR_ARG="$2"; shift 2 ;;
    --brand-kind)    [[ $# -gt 1 ]] || die "--brand-kind needs a value"; KINDS="${2//,/ }"; shift 2 ;;
    --refresh-names) REFRESH=true; shift ;;
    --quiet|-q)      QUIET=true; shift ;;
    --self-test)     SELF_TEST=true; shift ;;
    --help|-h)       usage; exit 0 ;;
    *)               die "unknown argument: $1" ;;
  esac
done

A_MARK="<!-- coexist-test: a syntek-author change -->"
B_MARK="<!-- coexist-test: a syntek-media change -->"
B_RULE=".claude/rules/syntek-media/01-layout-and-routing.md"
S17_FILE=".claude/skills/CLAUDE.md"

AUTHOR_SRC=""; MEDIA_SRC=""
KIND=""; W=""; PROJ=""; A_RULE=""
A_COPY=0; B_COPY=0; A_UPDATE=0; B_UPDATE=0; A_AGAIN_STATUS=0; B_AGAIN_STATUS=0
S17_STATUS=0; S17_BACK=false; R_STATUS=0; R_WHAT=""; REV_A=0; REV_B=0
A_OWNED=(); A_ALL=(); B_TOWNED=(); B_ALL=()
A_TOP_NAMES=(); A_SKILL_NAMES=(); B_TOP_NAMES=(); B_SKILL_NAMES=()
NAMES_DRIFT=""; FAMILY_DRIFT=""; GLOBAL=false
C23_STATUS=0; C23_RAN=false; C24_SKIP=""
MEDIA_CHAPTERS="how-to/src/TEMPLATE-GUIDE/syntek-media/"
# Check 26's lessons (D86): invented topics in every placement, each with its Template: line or
# none, planted after the first copy in each order.
C26_LESSONS="learning/tide-tables/MISSION.md:syntek-author learning/knots/MISSION.md:syntek-media learning/ferry-sound/MISSION.md:- learning/syntek-author/drafting/MISSION.md:syntek-author learning/syntek-media/framing/MISSION.md:syntek-media"
C27_PAIR="learning/CONTEXT.md learning/CLAUDE.md"

# Check 24: syntek-author's lint and flags over how-to/src in a composite, their output kept.
capture_lint() { # $1 = project, $2 = out file
  local t
  : > "$2"
  for t in lint flags; do
    (cd "$1" && make --no-print-directory "$t" SCOPE=how-to/src 2>&1) >> "$2" || true
  done
}

# Check 25: every hook entry and family server once, and both records, in one project. Prints
# one problem per line. Servers: what media's refresh data lists; clients: what either answers
# file records.
c25_state() { # $1 = project, $2 = media's refresh data
  local clients
  clients="$( { answer_list AGENT_CLIENTS "$1/$SM_ANSWERS_FILE" 2>/dev/null; answer_list AGENT_CLIENTS "$1/$SM_AUTHOR_ANSWERS" 2>/dev/null; } | LC_ALL=C sort -u | paste -sd' ' -)"
  C25_CLIENTS="$clients" python3 -I - "$1" "$2" <<'PYC25'
import json, os, re, sys, tomllib
proj, refresh = sys.argv[1], sys.argv[2]
out = []
try:
    servers = json.load(open(refresh, encoding="utf-8"))["mcp"]["servers"]
except Exception:
    servers = []
class Obj(dict):
    pass
def pairs(items):
    d = Obj(items)
    d.names = [k for k, _ in items]
    return d
def jload(path):
    return json.load(open(path, encoding="utf-8"), object_pairs_hook=pairs)
sp = os.path.join(proj, ".claude/settings.json")
if os.path.isfile(sp):
    try:
        data = jload(sp)
        seen = {}
        for event, entries in (data.get("hooks") or {}).items():
            for e in entries if isinstance(entries, list) else []:
                for h in (e.get("hooks") or []) if isinstance(e, dict) else []:
                    key = (event, e.get("matcher", ""), h.get("command", "") if isinstance(h, dict) else "")
                    seen[key] = seen.get(key, 0) + 1
        for (event, matcher, cmd), n in sorted(seen.items()):
            if n > 1:
                script = (re.findall(r"[A-Za-z0-9._-]+\.(?:sh|py)", cmd) or ["?"])[-1]
                out.append(f".claude/settings.json holds the hook entry {event} {matcher or '(no matcher)'} ({script}) {n} times, not once")
    except (OSError, ValueError) as err:
        out.append(f".claude/settings.json does not parse ({err.__class__.__name__})")
files = {".mcp.json": ["mcpServers"]}
for c, (f, k) in {"antigravity": (".agents/mcp_config.json", ["mcpServers"]), "gemini-cli": (".gemini/settings.json", ["mcpServers"]),
                  "codex": (".codex/config.toml", None), "opencode": ("opencode.json", ["mcp", "servers"])}.items():
    if c in os.environ.get("C25_CLIENTS", "").split():
        files[f] = k
for f, keys in files.items():
    path = os.path.join(proj, f)
    if not os.path.isfile(path):
        if f == ".mcp.json":
            out.append(".mcp.json is missing")
        continue
    counts = {}
    if keys is None:
        text = open(path, encoding="utf-8").read()
        try:
            tomllib.loads(text)
        except ValueError as err:
            out.append(f"{f} does not parse as TOML ({str(err)[:80]}), as a server declared twice does not")
        for name in servers:
            counts[name] = len(re.findall(r'^\s*\[\s*mcp_servers\.(?:"%s"|%s)\s*\]' % (re.escape(name), re.escape(name)), text, re.M))
    else:
        try:
            node = jload(path)
        except (OSError, ValueError) as err:
            out.append(f"{f} does not parse ({err.__class__.__name__})")
            continue
        for k in keys:
            node = node.get(k) if isinstance(node, dict) else None
        names = getattr(node, "names", []) if isinstance(node, dict) else []
        for name in servers:
            counts[name] = names.count(name)
    for name, n in counts.items():
        if n != 1:
            out.append(f"{f} declares the server {name} {n} times, not once")
print("\n".join(out))
PYC25
  local r
  for r in refs/syntek-author/template refs/syntek-media/template; do
    git -C "$1" show-ref --verify -q "$r" 2>/dev/null || printf '%s is missing: both templates record their render side by side\n' "$r"
  done
}

# Check 26 (D86): plant the lessons and commit them; then, after each later step, every planted
# byte still there, nothing conflicted under learning/, and no line of media's output naming a
# path there. Prints one problem per line.
c26_plant() { # $1 = project, $2 = sums file written
  local e f t
  for e in $C26_LESSONS; do
    f="${e%%:*}"; t="${e#*:}"
    mkdir -p "$(dirname "$1/$f")"
    if [[ "$t" == - ]]; then
      printf '# %s\n\nA practice topic, invented for the coexistence test.\n' "$(basename "$(dirname "$f")")" > "$1/$f"
    else
      printf '# %s\n\nTemplate: %s\n\nA practice topic, invented for the coexistence test.\n' "$(basename "$(dirname "$f")")" "$t" > "$1/$f"
    fi
    printf '# Progress\n\n| Lesson | Reviewed |\n|---|---|\n' > "$(dirname "$1/$f")/PROGRESS.md"
  done
  sm_commit_all "$1" 'the author: lessons in every placement'
  c26_sums "$1" > "$2"
}
c26_sums() { # $1 = project → path<TAB>fingerprint for every planted file
  local e f
  for e in $C26_LESSONS; do
    f="${e%%:*}"
    printf '%s\t%s\n' "$f" "$(path_fingerprint "$1/$f")"
    printf '%s\t%s\n' "${f%/*}/PROGRESS.md" "$(path_fingerprint "$1/${f%/*}/PROGRESS.md")"
  done
}
c26_state() { # $1 = project, $2 = sums when planted, $3... = media's output logs
  local p="$1" sums="$2" f l
  shift 2
  f="$(diff "$sums" <(c26_sums "$p") | grep -E '^>' | sed 's/^> //' | cut -f1 | paste -sd' ' - || true)"
  [[ -z "$f" ]] || printf 'a lesson changed or went missing: %s\n' "$f"
  f="$(conflicts_in "$p" | grep -E '^learning/' | paste -sd' ' - || true)"
  [[ -z "$f" ]] || printf 'a conflict was left under learning/: %s\n' "$f"
  for l in "$@"; do
    f="$(sed -e 's/\x1b\[[0-9;]*m//g' "$l" 2>/dev/null | grep -E -- "$SM_LEARNING_PATH_RE" | head -1 | sed 's/^[[:space:]]*//' || true)"
    [[ -z "$f" ]] || printf "media's output in %s names a path under learning/: %s\n" "${l##*/}" "${f:0:160}"
  done
}

# Check 27 (D86): the learning/ pair as syntek-author left it, and media's record of its render.
c27_pair() { # $1 = project → path<TAB>fingerprint for the pair
  local f
  for f in $C27_PAIR; do printf '%s\t%s\n' "$f" "$(path_fingerprint "$1/$f")"; done
}
c27_state() { # $1 = project, $2 = the pair before media's step, $3 = that step's name
  local f
  f="$(diff <(printf '%s\n' "$2") <(c27_pair "$1") | grep -E '^>' | sed 's/^> //' | cut -f1 | paste -sd' ' - || true)"
  [[ -z "$f" ]] || printf "media's %s changed what syntek-author's render left at %s\n" "$3" "$f"
  if git -C "$1" rev-parse -q --verify refs/syntek-media/template >/dev/null 2>&1; then
    f="$(git -C "$1" ls-tree -r --name-only refs/syntek-media/template 2>/dev/null | grep -E '^learning(/|$)' | head -3 | paste -sd' ' - || true)"
    [[ -z "$f" ]] || printf "media's render record refs/syntek-media/template holds %s, under learning/, after its %s\n" "$f" "$3"
  fi
}

# Check 29 (D87): in a composite after both updates, each template's scoped rules keep their
# frontmatter, no other media rules file gains any, and the composite's always-loaded total
# (syntek-author's check 24 counting, characters) is logged for the release entry. Check 30
# (D88) is counted in the same pass, so media's share leaves out what the root files load.
# Prints 'F<TAB>problem' per check 29 problem, 'G<TAB>problem' for check 30, and one
# 'L<TAB>total' line.
c29_state() { # $1 = project, $2 = the order's name
  SM_RULE_PATHS_04="$SM_RULE_PATHS_04" SM_SCOPED_RULES="$SM_SCOPED_RULES" \
    SM_COMPANION_SHARE="$SM_COMPANION_SHARE" python3 -I - "$1" "$2" <<'PY29' \
    || printf 'F\t%s: the D87 check could not run\n' "$2"
import os, re, sys
tree, order = sys.argv[1], sys.argv[2]
M, A = ".claude/rules/syntek-media/", ".claude/rules/syntek-author/"
FM = re.compile(r'---\npaths:\n((?:  - "[^"\n]+"\n)+)---\n')
want = {M + f: os.environ["SM_RULE_PATHS_" + f[:2]].split("\n") for f in os.environ["SM_SCOPED_RULES"].split()}
def read(p):
    with open(p, encoding="utf-8") as fh:
        return fh.read()
for rel, globs in want.items():
    p = os.path.join(tree, rel)
    m = FM.match(read(p)) if os.path.isfile(p) else None
    if not m or [l[5:-1] for l in m.group(1).splitlines()] != globs:
        print(f"F\t{order}: {rel} no longer opens with exactly SM_RULE_PATHS_{rel[len(M):][:2]}'s frontmatter, so it would load at launch or for other files")
for f in ("04-build-pipeline.md", "09-data-root.md"):
    p = os.path.join(tree, A + f)
    if not os.path.isfile(p) or not read(p).startswith("---\npaths:\n"):
        print(f"F\t{order}: syntek-author's {A + f} no longer opens with --- then paths: (its D59), so media's update stripped or moved its frontmatter")
md = os.path.join(tree, M)
for f in sorted(os.listdir(md)) if os.path.isdir(md) else []:
    if f.endswith(".md") and M + f not in want and read(os.path.join(md, f)).startswith("---"):
        print(f"F\t{order}: {M + f} opens with ---; only {', '.join(sorted(w[len(M):] for w in want))} is path-scoped (D87)")
loaded, seen = [], set()
def take(p, depth):
    p = os.path.normpath(p)
    if depth > 4 or p in seen or not os.path.isfile(p):
        return
    seen.add(p); t = read(p); loaded.append((p, len(t))); fence = False
    for line in t.splitlines():
        if line.lstrip().startswith("```"):
            fence = not fence; continue
        if not fence:
            for m in re.finditer(r'(?:^|\s)@([^\s`]+)', re.sub(r'`[^`]*`', '', line)):
                take(os.path.join(os.path.dirname(p), m.group(1)), depth + 1)
for s in (".claude/CLAUDE.md", "CLAUDE.md", "CLAUDE.local.md"):
    take(os.path.join(tree, s), 0)
shared, cap = [], int(os.environ["SM_COMPANION_SHARE"])
for root, dirs, files in os.walk(os.path.join(tree, ".claude", "rules")):
    dirs.sort()
    for f in sorted(x for x in files if x.endswith(".md")):
        p = os.path.join(root, f)
        if not FM.match(read(p)):
            k = len(loaded); take(p, 0)
            if os.path.relpath(p, tree).startswith(M):
                shared.extend(loaded[k:])  # D88: media's file and what only it imports
share = sum(n for _, n in shared)
if share > cap:
    top = ", ".join(f"{os.path.relpath(p, tree)} {n:,}" for p, n in sorted(shared, key=lambda x: -x[1])[:5])
    print(f"G\t{order}: media's unscoped share is {share:,} characters; the cap beside syntek-author is {cap:,}: {top}")
print(f"L\t{order}: the composite's always-loaded instruction files total {sum(n for _, n in loaded):,} characters (logged for the release entry, never a finding; D87); media's unscoped share {share:,}, its cap {cap:,} (D88)")
PY29
}

# Checks 28 and 31: make both answers files in a scratch copy record one store, the layout keys
# made to agree (invented where missing).
set_store() { # $1 = scratch copy, $2 = external or repo
  python3 -I - "$1" "$2" <<'PYSTORE'
import pathlib, re, sys
root, store = pathlib.Path(sys.argv[1]), sys.argv[2]
keys = ["DATA_STORE", "DATA_AREA", "DATA_SLUG", "DATA_KIND_DOCS", "DATA_KIND_PHOTOS", "DATA_KIND_AUDIO", "DATA_KIND_VIDEOS"]
files = sorted(root.glob(".copier-answers.syntek-*.yml"))
known = {}
for f in files:
    for line in f.read_text(encoding="utf-8").splitlines():
        m = re.match(r"^(DATA_[A-Z_]+):\s*(.*)$", line)
        if m and m.group(1) in keys[1:] and m.group(2).strip() and m.group(1) not in known:
            known[m.group(1)] = m.group(2).strip()
invented = {"DATA_AREA": "Projects", "DATA_SLUG": "harbour-lane", "DATA_KIND_DOCS": "Documents",
            "DATA_KIND_PHOTOS": "Photos", "DATA_KIND_AUDIO": "Audio", "DATA_KIND_VIDEOS": "Videos"}
values = dict(invented, **known, DATA_STORE=store)
for f in files:
    lines = [l for l in f.read_text(encoding="utf-8").splitlines() if not re.match(r"^(%s):" % "|".join(keys), l)]
    lines += ["%s: %s" % (k, values[k]) for k in keys]
    f.write_text("\n".join(lines) + "\n", encoding="utf-8")
PYSTORE
}

# Check 28 (D86): in a scratch copy of a composite, under each store, the maps never overlap
# and syntek-author's own resolver reads media's map. Prints one problem per line.
c28_state() { # $1 = project, $2 = the order's name
  local scr store out rc
  scr="$(sm_mktemp)"; rm -rf "$scr"; cp -a "$1" "$scr" || { printf '%s: could not copy the composite\n' "$2"; return 0; }
  if [[ ! -f "$scr/.claude/syntek-author-dataroot.py" ]]; then
    printf "%s: syntek-author's resolver .claude/syntek-author-dataroot.py is not in the composite\n" "$2"
    rm -rf "$scr"; return 0
  fi
  for store in external repo; do
    set_store "$scr" "$store" || printf '%s, %s: the answers files could not be set\n' "$2" "$store"
    python3 -I - "$scr" <<'PYMAPS' | sed "s/^/$2, $store: /"
import json, pathlib, re, sys
claude = pathlib.Path(sys.argv[1]) / ".claude"
maps = {}
for f in sorted(claude.glob("syntek-*-dataroot.json")):
    name = re.match(r"syntek-(.+)-dataroot\.json$", f.name).group(1)
    try:
        maps[name] = [e["path"].strip("/") for e in json.loads(f.read_text(encoding="utf-8")).get("folders", [])]
    except Exception as err:
        print(f".claude/{f.name} does not parse ({err.__class__.__name__})")
mine = maps.get("media", [])
for other, folders in maps.items():
    if other == "media":
        continue
    for a in mine:
        for b in folders:
            if a == b or a.startswith(b + "/") or b.startswith(a + "/"):
                print(f"media's map names {a}, which meets {b} in .claude/syntek-{other}-dataroot.json: every folder belongs to one template's map (DESIGN.md D86)")
PYMAPS
    rc=0; out="$( (cd "$scr" && env -u SYNTEK_DATA_ROOT -u MEDIA_CHROMIUM python3 .claude/syntek-author-dataroot.py status) 2>&1)" || rc=$?
    grep -E 'cannot be read|claim one folder' <<< "$out" | head -2 | sed "s/^/$2, $store: syntek-author's status reports: /" || true
    rc=0; out="$( (cd "$scr" && env -u SYNTEK_DATA_ROOT python3 .claude/syntek-author-dataroot.py store) 2>&1)" || rc=$?
    [[ "$rc" -eq 0 ]] || printf "%s, %s: syntek-author's store exits %s: %s\n" "$2" "$store" "$rc" "$(tail -1 <<< "$out" | cut -c1-160)"
  done
  rm -rf "$scr"
}

# Check 31 (D89; syntek-author D61): in a fresh scratch copy of a composite for each resolver
# and each store, with a data root of its own, the footage folder's binding refuses a role it
# does not list, and a whole pull leaves the folder out. Prints one problem per line. The
# resolvers and stores default to all four pairs; the self-test narrows them, so that one
# mutation gives one finding.
C31_FOLDER="production/src/footage"
C31_OTHER="research/src"   # a folder syntek-author's map claims in every composite
c31_state() { # $1 = project, $2 = the order's name, [$3 = resolvers, $4 = stores]
  local res store scr root
  for res in ${3:-author media}; do
    for store in ${4:-external repo}; do
      scr="$(sm_mktemp)"; rm -rf "$scr"
      cp -a "$1" "$scr" || { printf '%s, %s: could not copy the composite\n' "$2" "$store"; continue; }
      if [[ ! -f "$scr/.claude/syntek-$res-dataroot.py" ]]; then
        printf '%s: the resolver .claude/syntek-%s-dataroot.py is not in the composite\n' "$2" "$res"
        sm_rmtree "$scr"; break
      fi
      root="$(sm_mktemp)"
      set_store "$scr" "$store" || printf '%s, %s: the answers files could not be set\n' "$2" "$store"
      C31_FOLDER="$C31_FOLDER" C31_OTHER="$C31_OTHER" python3 -I - "$scr" "$root" "$res" "$store" <<'PY31' \
        | sed "s#^#$2, .claude/syntek-$res-dataroot.py, $store: #" \
        || printf '%s, %s, %s: the D89 check could not run\n' "$2" "$res" "$store"
import os, subprocess, sys
proj, root, res, store = sys.argv[1:5]
F, O = os.environ["C31_FOLDER"], os.environ["C31_OTHER"]
tool = f".claude/syntek-{res}-dataroot.py"
env = {k: v for k, v in os.environ.items() if k not in ("SYNTEK_DATA_ROOT", "MEDIA_CHROMIUM")}
env["SYNTEK_DATA_ROOT"] = root
open(os.path.join(root, ".syntek-data-root"), "w").close()
manifest = os.path.join(proj, *F.split("/"), "external.toml")
out = []
def run(*a):
    p = subprocess.run([sys.executable, tool, *a], cwd=proj, env=env, capture_output=True, text=True)
    lines = [l.strip() for l in (p.stdout + p.stderr).splitlines() if l.strip()]
    return p.returncode, p.stdout + p.stderr, (lines[-1][:160] if lines else "(no output)")
def write(rel, data):
    path = os.path.join(proj, *rel.split("/"))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh:
        fh.write(data)
    return path
def under_root():
    return sorted(os.path.relpath(os.path.join(d, f), root) for d, _, fs in os.walk(root) for f in fs if f != ".syntek-data-root")
if not os.path.isdir(os.path.join(proj, *F.split("/"))):
    print(f"{F} is not in the composite, so its binding cannot be proved")
    sys.exit(0)
# Fake bytes, written at run time: the resolver hashes and copies, and never decodes a clip.
refused, clip, note = F + "/raw/c31-refused.mp4", F + "/raw/c31-take.mp4", O + "/c31-note.pdf"
write(refused, b"\x00\x00\x00\x18ftypmp42 an invented clip, refused\n")
clip_path = write(clip, b"\x00\x00\x00\x18ftypmp42 an invented clip, filed\n")
for role in ["asset"] + (["generated"] if store == "repo" else []):
    rc, _, last = run("add", refused, "--role", role)
    wrote = os.path.exists(manifest)
    if rc != 2 or wrote:
        out.append(f"add {refused} --role {role} exits {rc}" + (" and writes " + F + "/external.toml" if wrote else "")
                   + f", where the folder binds only footage and approved-take: exit 2, writing nothing, is D89's: {last}")
    if wrote:
        os.remove(manifest)
rc, _, last = run("add", clip, "--role", "footage")
if store == "repo":
    left = under_root() + (["external.toml"] if os.path.exists(manifest) else [])
    if rc != 0 or left:
        out.append(f"add {clip} --role footage exits {rc}" + (f" and writes {', '.join(left[:3])}" if left else "")
                   + f", where under repo it files nothing and exits 0: {last}")
elif rc != 0 or not os.path.exists(manifest):
    out.append(f"add {clip} --role footage exits {rc}" + ("" if os.path.exists(manifest) else f" with no {F}/external.toml")
               + f", where under external it files the clip: {last}")
elif not os.path.isdir(os.path.join(proj, *O.split("/"))):
    out.append(f"{O} is not in the composite, so a whole pull cannot be shown to restore another folder's file")
else:
    note_path = write(note, b"%PDF-1.4 an invented research note\n")
    rc, _, last = run("add", note, "--role", "archive")
    if rc != 0:
        out.append(f"add {note} --role archive exits {rc}, so a whole pull cannot be proved: {last}")
    else:
        os.remove(clip_path); os.remove(note_path)
        rc, text, last = run("pull")
        faults = []
        if f"pull leaves out {F}" not in text:
            faults.append(f"prints no 'pull leaves out {F}' line")
        if os.path.exists(clip_path):
            faults.append(f"restores {clip}")
        if not os.path.exists(note_path):
            faults.append(f"does not restore {note}")
        if faults:
            out.append(f"a whole pull (exit {rc}) " + "; ".join(faults) + f", where the map says \"pull\": \"named\": {last}")
        rc, _, last = run("pull", F + "/*")
        if not os.path.exists(clip_path):
            out.append(f"pull '{F}/*' exits {rc} and does not restore {clip}: {last}")
for line in out:
    print(line)
PY31
      sm_rmtree "$scr"; sm_rmtree "$root"
    done
  done
}

# syntek-author's own doc-references.sh on a tree: its findings, sorted, in OUT; its exit
# status in OUT.status ("missing" when syntek-author has no such audit).
author_doc_references() { # $1 = syntek-author snapshot, $2 = tree, $3 = out file
  local s="$1/.github/scripts/doc-references.sh" st=0
  : > "$3"
  if [[ ! -f "$s" ]]; then printf 'missing\n' > "$3.status"; return 0; fi
  bash "$s" --quiet "$2" > "$3.raw" 2>&1 || st=$?
  printf '%s\n' "$st" > "$3.status"
  { grep -E '^[[:space:]]*· ' "$3.raw" || true; } | sed 's/^[[:space:]]*//' | LC_ALL=C sort -u > "$3"
}

# The names check 13 compares: syntek-author's from its live template/ (every variant), media's
# from its own template/.
collect_names() { # $1 = syntek-author repo, $2 = syntek-media repo
  local kind name
  A_TOP_NAMES=(); A_SKILL_NAMES=(); B_TOP_NAMES=(); B_SKILL_NAMES=()
  while read -r kind name; do
    case "$kind" in top) A_TOP_NAMES+=("$name") ;; skill) A_SKILL_NAMES+=("$name") ;; esac
  done < <(author_names "$1")
  while IFS= read -r name; do B_TOP_NAMES+=("$name"); done < <(find "$2/template" -mindepth 1 -maxdepth 1 -printf '%f\n' | LC_ALL=C sort)
  if [[ -d "$2/template/.claude/skills" ]]; then
    while IFS= read -r name; do B_SKILL_NAMES+=("$name"); done < <(find "$2/template/.claude/skills" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | LC_ALL=C sort)
  fi
}

global_state() { # $1 = syntek-author repo, $2 = syntek-media repo
  collect_names "$1" "$2"
  if [[ -f "$SM_AUTHOR_NAMES_FILE" ]]; then NAMES_DRIFT="$(names_drift "$1")"
  else NAMES_DRIFT="missing"; fi
  # Check 22: read-only on both sides (sm_family_py compare writes nothing).
  FAMILY_DRIFT="$(sm_family_py compare "$2" "$1")" || die "the family-shared.json reader failed"
}

run_flow() { # $1 = BRAND_KIND, $2 = work dir — fills the state the checks read
  local kind="$1" w="$2" a="$2/a" b="$2/b" log="$2/flow.log" doc k p rp rk f
  KIND="$kind"; W="$w"; PROJ="$w/proj"; doc="$(author_doc_for_kind "$kind")"
  A_COPY=0; B_COPY=0; A_UPDATE=0; B_UPDATE=0; A_AGAIN_STATUS=0; B_AGAIN_STATUS=0
  S17_STATUS=0; S17_BACK=false; R_STATUS=0; R_WHAT=""; REV_A=0; REV_B=0
  A_OWNED=(); A_ALL=(); B_TOWNED=(); B_ALL=()
  for f in pre-media.sha post-media.sha shared-after.sha a-changed.txt b-changed.txt a-again.txt \
           b-again.txt r-changed.txt pre-remove.sha post-remove.sha b-added.txt b-copy.log \
           lint.txt c25-copy.txt c25-update.txt c25-rev-copy.txt c25-rev-update.txt \
           c26.txt c26-planted.sha c26-rev-planted.sha c27.txt c28.txt c29.txt c31.txt b-update.log rev-b-copy.log rev-b-update.log; do : > "$w/$f"; done
  rm -f "$w/pre-settings.json" "$w/post-settings.json" "$w/settings-after.json"
  C24_SKIP=""
  sm_snapshot "$AUTHOR_SRC" "$a" >>"$log" 2>&1 || die "could not snapshot $AUTHOR_SRC"
  sm_snapshot "$MEDIA_SRC" "$b" >>"$log" 2>&1 || die "could not snapshot $MEDIA_SRC"
  [[ ${#SM_COPIER[@]} -gt 0 ]] || copier_init

  # 1. syntek-author first, committed, and audited by its own doc-references.sh.
  sm_render_author "$a" "$PROJ" "$doc" >>"$log" 2>&1 || A_COPY=$?
  [[ "$A_COPY" -eq 0 ]] || return 0
  [[ -d "$PROJ/.git" ]] || sm_git "$PROJ" init -q
  sm_commit_all "$PROJ" 'syntek-author'
  while read -r k p; do
    if [[ "$k" == O ]]; then A_OWNED+=("$p"); else A_ALL+=("$p"); fi
  done < <(owned_and_all "$PROJ" "$a/copier.yml" "$SM_AUTHOR_ANSWERS")
  # Checks 26 and 27 (D86): the author's lessons, and the pair syntek-author's render left.
  c26_plant "$PROJ" "$w/c26-planted.sha"
  local c27_before
  c27_before="$(c27_pair "$PROJ")"
  hash_tree "$PROJ" > "$w/pre-media.sha"
  [[ -f "$PROJ/.claude/settings.json" ]] && cp "$PROJ/.claude/settings.json" "$w/pre-settings.json"
  author_doc_references "$a" "$PROJ" "$w/dr-author.txt"

  # Media alone, for what it owns.
  sm_render "$b" "$w/b-alone" "$kind" >>"$log" 2>&1 || true
  if [[ -d "$w/b-alone" ]]; then
    while read -r k p; do
      if [[ "$k" == O ]]; then B_TOWNED+=("$p"); else B_ALL+=("$p"); fi
    done < <(owned_and_all "$w/b-alone" "$b/copier.yml" "$SM_ANSWERS_FILE")
  fi

  # 2. Media over it, without --overwrite; B_OWNED is what its copy added. D76's pre-copy
  # check (_common.sh sm_agents_copy_args): syntek-author's .agents link (its D47 at v0.3.0)
  # takes --exclude /.agents; its D76-shaped folder, whose skills entry is a link, takes none.
  local -a agents_args=()
  mapfile -t agents_args < <(sm_agents_copy_args "$PROJ")
  sm_render "$b" "$PROJ" "$kind" "${agents_args[@]}" >"$w/b-copy.log" 2>&1 || B_COPY=$?
  cat "$w/b-copy.log" >> "$log"
  hash_tree "$PROJ" > "$w/post-media.sha"
  [[ -f "$PROJ/.claude/settings.json" ]] && cp "$PROJ/.claude/settings.json" "$w/post-settings.json"
  LC_ALL=C comm -13 <(cut -f1 "$w/pre-media.sha" | LC_ALL=C sort) <(cut -f1 "$w/post-media.sha" | LC_ALL=C sort) > "$w/b-added.txt"
  sm_commit_all "$PROJ" 'syntek-media'
  c26_state "$PROJ" "$w/c26-planted.sha" "$w/b-copy.log" | sed 's/^/(copy) /' >> "$w/c26.txt"
  c27_state "$PROJ" "$c27_before" copy | sed 's/^/(copy) /' >> "$w/c27.txt"
  author_doc_references "$a" "$PROJ" "$w/dr-composite.txt"
  c25_state "$PROJ" "$b/$SM_REFRESH_DATA" > "$w/c25-copy.txt"
  # Check 24: syntek-author's own lint and flags over the guide, where its release has them.
  local av
  av="$(tr -d '[:space:]' < "$a/VERSION" 2>/dev/null || true)"
  if ! command -v make >/dev/null 2>&1; then
    C24_SKIP="make is not installed"
  elif [[ ! "$av" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || [[ "$(printf '%s\n' "$av" 0.6.0 | sort -V | head -1)" != 0.6.0 ]]; then
    C24_SKIP="the --author tree's VERSION is '${av:-none}', older than 0.6.0, whose make lint and flags first read how-to/"
  else
    capture_lint "$PROJ" "$w/lint.txt"
  fi

  # 3. Both templates move on; each project takes its own template's update.
  A_RULE=".claude/skills/run-workflow/SKILL.md"
  [[ -f "$a/template/$A_RULE" ]] || A_RULE=".claude/rules/syntek-author/01-layout-and-routing.md"
  [[ -f "$a/template/$A_RULE" ]] || die "syntek-author has neither run-workflow/SKILL.md nor its layout rule — nothing template-owned to change"
  [[ -f "$b/template/$B_RULE" ]] || die "syntek-media has no $B_RULE — nothing template-owned to change"
  printf '\n%s\n' "$A_MARK" >> "$a/template/$A_RULE"; sm_commit_all "$a" 'coexist-test: a syntek-author change'
  printf '\n%s\n' "$B_MARK" >> "$b/template/$B_RULE"; sm_commit_all "$b" 'coexist-test: a syntek-media change'

  sm_update_author "$PROJ" >>"$log" 2>&1 || A_UPDATE=$?
  changed_paths "$PROJ" > "$w/a-changed.txt"; sm_commit_all "$PROJ" 'update syntek-author'
  c27_before="$(c27_pair "$PROJ")"
  sm_update "$PROJ" >"$w/b-update.log" 2>&1 || B_UPDATE=$?
  cat "$w/b-update.log" >> "$log"
  changed_paths "$PROJ" > "$w/b-changed.txt"; sm_commit_all "$PROJ" 'update syntek-media'
  c25_state "$PROJ" "$b/$SM_REFRESH_DATA" > "$w/c25-update.txt"
  c26_state "$PROJ" "$w/c26-planted.sha" "$w/b-update.log" | sed 's/^/(update) /' >> "$w/c26.txt"
  c27_state "$PROJ" "$c27_before" update | sed 's/^/(update) /' >> "$w/c27.txt"
  c28_state "$PROJ" over-author >> "$w/c28.txt"
  c29_state "$PROJ" over-author >> "$w/c29.txt"
  c31_state "$PROJ" over-author >> "$w/c31.txt"

  # 4. Each again, with nothing changed. The shared files are fingerprinted between the two.
  sm_update_author "$PROJ" >>"$log" 2>&1 || A_AGAIN_STATUS=$?
  changed_paths "$PROJ" > "$w/a-again.txt"; sm_commit_all "$PROJ" 'update syntek-author again'
  for p in $SM_SHARED; do
    # An entry under a linked folder (syntek-author's .agents -> .claude) is not a path of its
    # own: hash_tree never follows the link, so fingerprinting through it would invent a change.
    [[ "$p" == */* && -L "$PROJ/${p%/*}" ]] && continue
    # An if, never `[[ ]] &&`: a last path that is absent must not fail the pipeline (pipefail).
    if [[ -f "$PROJ/$p" || -L "$PROJ/$p" ]]; then printf '%s\t%s\n' "$p" "$(path_fingerprint "$PROJ/$p")"; fi
  done | LC_ALL=C sort > "$w/shared-after.sha"
  [[ -f "$PROJ/.claude/settings.json" ]] && cp "$PROJ/.claude/settings.json" "$w/settings-after.json"
  sm_update "$PROJ" >>"$log" 2>&1 || B_AGAIN_STATUS=$?
  changed_paths "$PROJ" > "$w/b-again.txt"; sm_commit_all "$PROJ" 'update syntek-media again'

  # 5. A shared file the author deleted stays deleted through media's update.
  rm -f "$PROJ/$S17_FILE"; sm_commit_all "$PROJ" 'the author deletes a shared file'
  sm_update "$PROJ" >>"$log" 2>&1 || S17_STATUS=$?
  [[ -e "$PROJ/$S17_FILE" ]] && S17_BACK=true
  sm_commit_all "$PROJ" 'update syntek-media after a deletion'

  # 6. Media takes away one platform and one media kind that carry files.
  rp="$(removable_value PLATFORMS "$PROJ/$SM_ANSWERS_FILE" "$b/copier.yml")"
  rk="$(removable_value MEDIA_KINDS "$PROJ/$SM_ANSWERS_FILE" "$b/copier.yml")"
  if [[ -n "$rp" && -n "$rk" ]]; then
    R_WHAT="PLATFORMS without $rp, MEDIA_KINDS without $rk"
    hash_tree "$PROJ" > "$w/pre-remove.sha"
    sm_update "$PROJ" --data "PLATFORMS=$(list_without PLATFORMS "$PROJ/$SM_ANSWERS_FILE" "$rp")" \
      --data "MEDIA_KINDS=$(list_without MEDIA_KINDS "$PROJ/$SM_ANSWERS_FILE" "$rk")" >>"$log" 2>&1 || R_STATUS=$?
    changed_paths "$PROJ" > "$w/r-changed.txt"
    hash_tree "$PROJ" > "$w/post-remove.sha"
    sm_commit_all "$PROJ" 'update syntek-media without a platform and a media kind'
  else
    R_WHAT="none"
  fi

  # 7. The other order, in a fresh project: media first, then syntek-author.
  sm_render "$b" "$w/rev" "$kind" >"$w/rev-b-copy.log" 2>&1 || REV_B=$?
  cat "$w/rev-b-copy.log" >> "$log"
  if [[ "$REV_B" -eq 0 ]]; then
    [[ -d "$w/rev/.git" ]] || sm_git "$w/rev" init -q
    sm_commit_all "$w/rev" 'syntek-media first'
    c26_plant "$w/rev" "$w/c26-rev-planted.sha"
    # syntek-author's own pre-copy rule (its D47): a real .agents folder takes --exclude /.agents.
    agents_args=()
    [[ -d "$w/rev/.agents" && ! -L "$w/rev/.agents" ]] && agents_args=(--exclude /.agents)
    sm_render_author "$a" "$w/rev" "$doc" "${agents_args[@]}" >>"$log" 2>&1 || REV_A=$?
    if [[ "$REV_A" -eq 0 ]]; then
      sm_commit_all "$w/rev" 'syntek-author second'
      c25_state "$w/rev" "$b/$SM_REFRESH_DATA" > "$w/c25-rev-copy.txt"
      c26_state "$w/rev" "$w/c26-rev-planted.sha" "$w/rev-b-copy.log" | sed 's/^/(rev-copy) /' >> "$w/c26.txt"
      # Both templates' updates there too, syntek-author first (D84), each committed.
      sm_update_author "$w/rev" >>"$log" 2>&1 || true; sm_commit_all "$w/rev" 'update syntek-author'
      c27_before="$(c27_pair "$w/rev")"
      sm_update "$w/rev" >"$w/rev-b-update.log" 2>&1 || true; sm_commit_all "$w/rev" 'update syntek-media'
      cat "$w/rev-b-update.log" >> "$log"
      c25_state "$w/rev" "$b/$SM_REFRESH_DATA" > "$w/c25-rev-update.txt"
      c26_state "$w/rev" "$w/c26-rev-planted.sha" "$w/rev-b-update.log" | sed 's/^/(rev-update) /' >> "$w/c26.txt"
      c27_state "$w/rev" "$c27_before" update | sed 's/^/(rev-update) /' >> "$w/c27.txt"
      c28_state "$w/rev" media-first >> "$w/c28.txt"
      c29_state "$w/rev" media-first >> "$w/c29.txt"
      c31_state "$w/rev" media-first >> "$w/c31.txt"
    fi
  fi

  # 8. Once per run: a syntek-author project without its guide (D84's copy-time warning).
  if $GLOBAL; then
    C23_RAN=true; C23_STATUS=0
    if sm_render_author "$a" "$w/c23" "$doc" >"$w/c23-author.log" 2>&1; then
      rm -rf "${w:?}/c23/how-to"
      [[ -d "$w/c23/.git" ]] || sm_git "$w/c23" init -q
      sm_commit_all "$w/c23" 'syntek-author, without its guide'
      mapfile -t agents_args < <(sm_agents_copy_args "$w/c23")
      sm_render "$b" "$w/c23" "$kind" "${agents_args[@]}" >"$w/c23-copy.log" 2>&1 || C23_STATUS=$?
    else
      C23_STATUS=-1
    fi
  fi
  return 0
}

# A Copier log without Copier's own 'Running task' lines, which echo each task's command (and so
# the copy-time warning's text, whether or not it printed).
task_output() { # $1 = log
  grep -v 'Running task' "$1" 2>/dev/null | copier_message_text /dev/stdin
}

in_list() { # $1 = path, $2 = file of paths → true when listed
  grep -qxF -- "$1" "$2" 2>/dev/null
}

run_checks() {
  FINDINGS=()
  local p f n h want missing label="[$KIND]"
  local -A a_owned=() a_all=() b_towned=() b_all=() pre=() post=() rpre=() rpost=() shared=()
  if $GLOBAL; then
    # ── 13. No media name is syntek-author's ──────────────────────────────────
    for n in "${B_TOP_NAMES[@]}"; do
      case "$n" in .claude|.codex|"$SM_ANSWERS_FILE") continue ;; esac
      is_shared "$n" && continue
      is_family_entry "$n" && continue   # D80: .gemini, handoffs, opencode.json …
      for p in "${A_TOP_NAMES[@]}"; do
        [[ "$p" == "$n" ]] && finding "check 13 — media's top-level path $n is also in syntek-author's template/ — an update would overwrite one template's file with the other's"
      done
    done
    for n in "${B_SKILL_NAMES[@]}"; do
      is_family_skill "$n" && continue   # D80: the seven family skills ship in both
      for p in "${A_SKILL_NAMES[@]}"; do
        [[ "$p" == "$n" ]] && finding "check 13 — media's skill $n is also a syntek-author skill — the two would fight over .claude/skills/$n/"
      done
    done
    # ── 20. The frozen names are the live tree's ─────────────────────────────
    if [[ "$NAMES_DRIFT" == missing ]]; then
      finding "check 20 — $SM_AUTHOR_NAMES_FILE is missing — write it with --refresh-names --author DIR"
    elif [[ -n "$NAMES_DRIFT" ]]; then
      n="$(printf '%s\n' "$NAMES_DRIFT" | grep -c . || true)"
      finding "check 20 — syntek-author-names.txt has drifted from the --author tree ($n name(s): $(printf '%s\n' "$NAMES_DRIFT" | head -3 | paste -sd';' -)…) — run --refresh-names, re-check every new name against media's paths, and record the baseline in CHANGELOG.md"
    fi
    # ── 22. The vendored set is the --author tree's (D80, D85) ───────────────
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 22 — $f"
    done <<< "$FAMILY_DRIFT"
    # ── 23. The copy-time warning over a syntek-author without its guide (D84) ──
    if $C23_RAN; then
      if [[ "$C23_STATUS" -lt 0 ]]; then
        finding "check 23 — syntek-author did not render for the project without its guide — see $W/c23-author.log"
      elif [[ "$C23_STATUS" -ne 0 ]]; then
        finding "check 23 — media's copy over a syntek-author project without its guide failed (exit $C23_STATUS) — see $W/c23-copy.log"
      elif [[ "$(task_output "$W/c23-copy.log")" != *"$SM_AUTHOR_GUIDE_WARNING"* ]]; then
        finding "check 23 — media's copy over a syntek-author project without $SM_AUTHOR_GUIDE_START printed no copy-time warning ('$SM_AUTHOR_GUIDE_WARNING'; DESIGN.md D84)"
      fi
    fi
  fi

  if [[ "$A_COPY" -ne 0 ]]; then finding "check 1 — $label syntek-author itself did not render (exit $A_COPY) — see $W/flow.log"; return 0; fi
  [[ "$B_COPY" -eq 0 ]] || finding "check 1 — $label media could not apply over the syntek-author project without --overwrite (exit $B_COPY) — something it ships collides"
  if [[ ! -f "$PROJ/$SM_AUTHOR_ANSWERS" || ! -f "$PROJ/$SM_ANSWERS_FILE" ]]; then
    finding "check 2 — $label the project does not hold both $SM_AUTHOR_ANSWERS and $SM_ANSWERS_FILE"
  fi
  # A file that vanished is check 5's; 3 and 4 judge delivery to a file that is there.
  if [[ "$A_UPDATE" -ne 0 ]]; then finding "check 3 — $label syntek-author's update failed (exit $A_UPDATE)"
  elif [[ -f "$PROJ/$A_RULE" ]] && ! grep -qF "$A_MARK" "$PROJ/$A_RULE"; then finding "check 3 — $label syntek-author's change did not reach $A_RULE"; fi
  if [[ "$B_UPDATE" -ne 0 ]]; then finding "check 4 — $label media's update failed (exit $B_UPDATE)"
  elif [[ -f "$PROJ/$B_RULE" ]] && ! grep -qF "$B_MARK" "$PROJ/$B_RULE"; then finding "check 4 — $label media's change did not reach $B_RULE"; fi
  [[ -f "$PROJ/$A_RULE" ]] || finding "check 5 — $label syntek-author's $A_RULE did not survive media's update"
  [[ -f "$PROJ/$B_RULE" ]] || finding "check 5 — $label media's $B_RULE did not survive syntek-author's update"

  # ── 6. No file owned by both ────────────────────────────────────────────────
  for p in "${A_OWNED[@]}";  do a_owned["$p"]=1; done
  for p in "${A_ALL[@]}";    do a_all["$p"]=1; done
  for p in "${B_TOWNED[@]}"; do b_towned["$p"]=1; done
  for p in "${B_ALL[@]}";    do b_all["$p"]=1; done
  for p in "${!a_owned[@]}"; do
    [[ -n "${b_all[$p]:-}" ]] && finding "check 6 — $label $p is template-owned by syntek-author and shipped by media — seed it in both (DESIGN.md D11)"
  done
  for p in "${!b_towned[@]}"; do
    [[ -n "${a_all[$p]:-}" ]] && finding "check 6 — $label $p is template-owned by media and shipped by syntek-author"
  done

  # ── 7. No conflict left behind ──────────────────────────────────────────────
  while IFS= read -r f; do
    [[ -n "$f" ]] && finding "check 7 — $label conflict left behind: $f"
  done < <(conflicts_in "$PROJ")

  # ── 8. Media's copy changed no byte that was there, but the offered entries ──
  # .claude/settings.json may gain the entries media's refresh data lists, once each (D81);
  # any other difference there is a finding.
  local offered="$MEDIA_SRC/$SM_REFRESH_DATA"
  while IFS=$'\t' read -r p h; do [[ -n "$p" ]] && pre["$p"]="$h"; done < "$W/pre-media.sha"
  while IFS=$'\t' read -r p h; do [[ -n "$p" ]] && post["$p"]="$h"; done < "$W/post-media.sha"
  if [[ "$B_COPY" -eq 0 ]]; then
    for p in "${!pre[@]}"; do
      if [[ "$p" == .claude/settings.json && -f "$W/pre-settings.json" ]]; then
        while IFS= read -r f; do
          [[ -n "$f" ]] && finding "check 8 — $label media's copy changed syntek-author's .claude/settings.json beyond the entries its baseline task offers: $f (DESIGN.md D81)"
        done < <(sm_settings_offered_only "$W/pre-settings.json" "$W/post-settings.json" "$offered")
        continue
      fi
      [[ "${post[$p]:-gone}" == "${pre[$p]}" ]] || finding "check 8 — $label media's copy changed syntek-author's $p"
    done
  fi

  # ── 9 and 10. Each update touched only its own paths ────────────────────────
  while IFS= read -r p; do
    [[ -z "$p" || "$p" == "$SM_AUTHOR_ANSWERS" || -n "${a_all[$p]:-}" ]] && continue
    finding "check 9 — $label syntek-author's update touched $p, which is not syntek-author's"
  done < "$W/a-changed.txt"
  while IFS= read -r p; do
    [[ -z "$p" || "$p" == "$SM_ANSWERS_FILE" ]] && continue
    in_list "$p" "$W/b-added.txt" || finding "check 10 — $label media's update touched $p, which is not one of media's own paths (B_OWNED)"
  done < "$W/b-changed.txt"

  # ── 11. A second syntek-author update is a no-op ────────────────────────────
  if [[ "$A_AGAIN_STATUS" -ne 0 || -s "$W/a-again.txt" ]]; then
    finding "check 11 — $label a second syntek-author update was not a no-op (exit $A_AGAIN_STATUS; changed: $(head -3 "$W/a-again.txt" | paste -sd' ' -))"
  fi

  # ── 12. Existing and newly filled shared paths remain unchanged ─────────────
  while IFS=$'\t' read -r p h; do [[ -n "$p" ]] && shared["$p"]="$h"; done < "$W/shared-after.sha"
  for p in $SM_SHARED; do
    want="${pre[$p]:-${post[$p]:-absent}}"
    if [[ "$p" == .claude/settings.json && -f "$W/pre-settings.json" ]]; then
      # syntek-author's settings file keeps its bytes but for the entries media's baseline task
      # added once (D81), checked against what syntek-author's copy wrote.
      if [[ ! -f "$W/settings-after.json" ]]; then
        finding "check 12 — $label the shared path $p is gone after both updates"
      else
        while IFS= read -r f; do
          [[ -n "$f" ]] && finding "check 12 — $label the shared path $p changed after both updates beyond the entries media's baseline task offered once: $f (DESIGN.md D81)"
        done < <(sm_settings_offered_only "$W/pre-settings.json" "$W/settings-after.json" "$offered")
      fi
      continue
    fi
    [[ "${shared[$p]:-absent}" == "$want" ]] || finding "check 12 — $label the shared path $p changed after both updates (existing author paths and newly filled media paths must be preserved)"
  done

  # ── 14. Both rules folders ──────────────────────────────────────────────────
  for p in .claude/rules/syntek-author .claude/rules/syntek-media; do
    [[ -d "$PROJ/$p" ]] || finding "check 14 — $label $p/ is missing from the combined project"
  done

  # ── 15. The other order ─────────────────────────────────────────────────────
  if [[ "$REV_B" -ne 0 ]]; then finding "check 15 — $label media alone did not render as the first template (exit $REV_B)"
  elif [[ "$REV_A" -ne 0 ]]; then finding "check 15 — $label syntek-author could not apply over a media-first project without --overwrite (exit $REV_A)"; fi

  # ── 16. A second media update is a no-op ────────────────────────────────────
  if [[ "$B_AGAIN_STATUS" -ne 0 || -s "$W/b-again.txt" ]]; then
    finding "check 16 — $label a second media update with no template change was not a no-op (exit $B_AGAIN_STATUS; changed: $(head -3 "$W/b-again.txt" | paste -sd' ' -))"
  fi

  # ── 17. A deleted shared file stays deleted through media's update ──────────
  if [[ "$S17_STATUS" -ne 0 ]]; then finding "check 17 — $label media's update after the author deleted $S17_FILE failed (exit $S17_STATUS)"
  elif $S17_BACK; then finding "check 17 — $label media's update recreated $S17_FILE, which the author deleted (its update-gated _exclude line, DESIGN.md D11)"; fi

  # ── 18. Taking away a platform and a media kind ─────────────────────────────
  if [[ "$R_WHAT" == none ]]; then
    finding "check 18 — $label the project's answers name no gated platform and media kind that could be taken away"
  elif [[ "$R_STATUS" -ne 0 ]]; then
    finding "check 18 — $label media's update with $R_WHAT failed (exit $R_STATUS)"
  else
    while IFS= read -r p; do
      [[ -z "$p" || "$p" == "$SM_ANSWERS_FILE" ]] && continue
      in_list "$p" "$W/b-added.txt" || finding "check 18 — $label media's update with $R_WHAT touched $p, which is not one of media's own paths"
    done < "$W/r-changed.txt"
    while IFS=$'\t' read -r p h; do [[ -n "$p" ]] && rpre["$p"]="$h"; done < "$W/pre-remove.sha"
    while IFS=$'\t' read -r p h; do [[ -n "$p" ]] && rpost["$p"]="$h"; done < "$W/post-remove.sha"
    for p in "${!rpre[@]}"; do
      in_list "$p" "$W/b-added.txt" && continue
      [[ "$p" == "$SM_ANSWERS_FILE" ]] && continue
      [[ "${rpost[$p]:-gone}" == "${rpre[$p]}" ]] || finding "check 18 — $label media's update with $R_WHAT changed syntek-author's $p"
    done
  fi

  # ── 19. The copy message ────────────────────────────────────────────────────
  while IFS= read -r missing; do
    [[ -n "$missing" ]] && finding "check 19 — $label media's copy output does not carry '$missing' (_message_after_copy, DESIGN.md D13)"
  done < <(message_missing_lines "$W/b-copy.log")
  [[ "$(task_output "$W/b-copy.log")" == *"$SM_AUTHOR_GUIDE_WARNING"* ]] \
    && finding "check 19 — $label media's copy over a syntek-author project that has its guide printed D84's copy-time warning, which it must print only where $SM_AUTHOR_GUIDE_START is missing"

  # ── 21. syntek-author's own audit, before and after ─────────────────────────
  local sa sc
  sa="$(cat "$W/dr-author.txt.status" 2>/dev/null || echo missing)"
  sc="$(cat "$W/dr-composite.txt.status" 2>/dev/null || echo missing)"
  if [[ "$sa" == missing || "$sc" == missing ]]; then
    finding "check 21 — $label syntek-author has no .github/scripts/doc-references.sh to run on the composite"
  elif [[ "$sa" -ge 2 || "$sc" -ge 2 ]]; then
    finding "check 21 — $label syntek-author's doc-references.sh could not run (exit $sa alone, $sc on the composite)"
  else
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 21 — $label syntek-author's doc-references.sh reports on the composite only: ${f#· }"
    done < <(LC_ALL=C comm -13 "$W/dr-author.txt" "$W/dr-composite.txt")
  fi

  # ── 24. syntek-author's lint and flags find nothing in media's chapters (D84) ──
  if [[ -n "$C24_SKIP" ]]; then
    skip_named "coexist-test.sh check 24 $label (make lint and flags over media's chapters)" "$C24_SKIP"
  else
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 24 — $label syntek-author's make lint or flags reports a line in media's chapters: ${f:0:200} (DESIGN.md Section 6.18)"
    done < <(grep -F "$MEDIA_CHAPTERS" "$W/lint.txt" 2>/dev/null || true)
  fi

  # ── 25. Each hook entry and server once, both records, in both orders (D81) ──
  local when
  for when in copy update rev-copy rev-update; do
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 25 — $label ($when) $f (DESIGN.md D81; syntek-author D51, D52)"
    done < "$W/c25-$when.txt"
  done

  # ── 26–28. Lessons in both orders, the learning/ pair, the two maps (D86) ──
  while IFS= read -r f; do
    [[ -n "$f" ]] && finding "check 26 — $label $f (DESIGN.md D86; syntek-author D57: a lesson is the author's, and neither template writes there)"
  done < "$W/c26.txt"
  while IFS= read -r f; do
    [[ -n "$f" ]] && finding "check 27 — $label $f (DESIGN.md D86; syntek-author D57: only syntek-author ships the learning/ pair)"
  done < "$W/c27.txt"
  while IFS= read -r f; do
    [[ -n "$f" ]] && finding "check 28 — $label $f"
  done < "$W/c28.txt"

  # ── 29. Neither update strips or adds the other's frontmatter (D87) ────────
  while IFS=$'\t' read -r k f; do
    [[ "$k" == F && -n "$f" ]] && finding "check 29 — $label $f (DESIGN.md D87; syntek-author D59)"
  done < "$W/c29.txt"

  # ── 30. Media's unscoped share within the family ceiling (D88) ─────────────
  while IFS=$'\t' read -r k f; do
    [[ "$k" == G && -n "$f" ]] && finding "check 30 — $label $f (DESIGN.md D88; syntek-author D59 'Combined')"
  done < "$W/c29.txt"

  # ── 31. Each resolver holds the footage folder's binding and leaves it out of a whole pull (D89) ──
  while IFS= read -r f; do
    [[ -n "$f" ]] && finding "check 31 — $label $f (DESIGN.md D89; syntek-author D61)"
  done < "$W/c31.txt"
  return 0
}

# ── --refresh-names ──────────────────────────────────────────────────────────

refresh_names() { # $1 = syntek-author repo
  local commit drift tmp
  commit="$(git -C "$1" rev-parse --short HEAD 2>/dev/null || echo 'no commit')"
  drift=""; [[ -f "$SM_AUTHOR_NAMES_FILE" ]] && drift="$(names_drift "$1")"
  tmp="$(mktemp)"
  {
    printf '# syntek-author-names.txt — the names syntek-media never takes (DESIGN.md D27).\n'
    printf '#\n'
    printf '# Baseline: syntek-author %s plus working tree, read %s.\n' "$commit" "$(date +%d/%m/%Y)"
    printf '# Written only by: bash .github/scripts/coexist-test.sh --refresh-names --author DIR\n'
    printf '# Never edit by hand. shipped-brands.sh check 11 and skill-conformance.sh check 20 read it\n'
    printf '# on every run; coexist-test.sh check 20 fails when syntek-author moves past it.\n'
    printf '#\n'
    printf '# top <entry>     an entry of syntek-author'"'"'s template/, plus build\n'
    printf '# claude <entry>  an entry of its template/.claude/\n'
    printf '# skill <name>    a skill folder\n'
    printf '# rules <file>    a file of its rules folder\n'
    author_names "$1"
  } > "$tmp"
  mv "$tmp" "$SM_AUTHOR_NAMES_FILE"
  bold "▸ $SCRIPT_NAME --refresh-names"
  log "  wrote $(names_file_lines | grep -c .) name(s) ($(names_file_lines | grep -c '^skill ') skill(s)) from syntek-author $commit plus working tree"
  if [[ -n "$drift" ]]; then
    log "  moved since the last baseline (+ new, - gone) — re-check every new name against media's paths:"
    printf '%s\n' "$drift" | sed 's/^/    /'
  else
    log "  nothing moved since the last baseline"
  fi
  log "  record the baseline (commit and date) in CHANGELOG.md."
}

# ── Self-test ────────────────────────────────────────────────────────────────

write_family_fixtures() { # $1 = fixture media, $2 = fixture syntek-author
  SMF_FILES="$SM_FAMILY_SHARED" SMF_LINKS="$SM_FAMILY_LINKS" SMF_BLOCKS="$SM_FAMILY_BLOCKS" \
  SMF_RELEASE="$SM_FAMILY_RELEASE" SMF_HOOKS="$SM_SETTINGS_HOOKS" \
  SMF_ASK="$(printf '%s\n' "${SM_SETTINGS_FAMILY_ASK[@]}")" SMF_DENY="$(printf '%s\n' "${SM_SETTINGS_FAMILY_DENY[@]}")" \
  SMF_TOP="$(printf '%s\n' "${SM_SETTINGS_TOP[@]}")" \
  python3 - "$1" "$2" <<'PYFIX'
import hashlib, json, os, sys
from pathlib import Path
E = os.environ
media, author = Path(sys.argv[1]), Path(sys.argv[2])
links = set(E["SMF_LINKS"].split())
def manifest(owner, release, src_of, extra_files=(), extra_blocks=()):
    files = []
    for line in E["SMF_FILES"].splitlines():
        f = line.split()
        if not f:
            continue
        path, scope = f[0], (f[2] if len(f) > 2 else "project")
        e = {"path": path, "source": src_of(path, f[1]), "kind": "symlink" if path in links else "file"}
        if scope != "project":
            e["scope"] = scope
        if path in links:
            e["target"] = "../.claude/skills"
        else:
            e["bytes"], e["sha256"] = len(path), hashlib.sha256(path.encode()).hexdigest()
        files.append(e)
    files += list(extra_files)
    blocks = []
    for line in E["SMF_BLOCKS"].splitlines():
        if line.strip():
            n, src, dest, b, e = line.split("|")
            x = {"name": n, "source": src_of(n, src)}
            if dest:
                x["destination"] = dest
            x.update({"begin": b, "end": e, "bytes": len(n), "sha256": hashlib.sha256(n.encode()).hexdigest()})
            blocks.append(x)
    blocks += list(extra_blocks)
    return {"format": 1, "owner": owner, "release": release, "files": sorted(files, key=lambda e: e["path"]), "blocks": blocks}
(media / "family-shared.json").write_text(json.dumps(manifest("syntek-media", "unreleased", lambda p, s: s), indent=2) + "\n")
# Since D81 media vendors every entry the tag lists (the update script and its block among
# them, through SM_FAMILY_SHARED and SM_FAMILY_BLOCKS), so syntek-author's manifest holds no
# extra entry of its own here.
theirs = manifest("syntek-author", E["SMF_RELEASE"], lambda p, s: s.replace("syntek-media", "syntek-author"))
(author / "family-shared.json").write_text(json.dumps(theirs, indent=2) + "\n")
seed = author / "template" / ".claude" / "settings.json"
data = json.loads(seed.read_text())
for kv in [t for t in E["SMF_TOP"].splitlines() if t]:
    key, val = kv.split("=", 1)
    data[key] = json.loads(val)
data["permissions"] = {"ask": [a for a in E["SMF_ASK"].splitlines() if a],
                       "deny": ["AskUserQuestion", "Edit(**/*.pdf)", "Edit(build/**)", "Edit(/how-to/*.md)", "Edit(/how-to/docs/**)", "Edit(/how-to/src/*.md)", "Edit(/how-to/src/TEMPLATE-GUIDE/**)", "Edit(/how-to/workflows/*.md)", "Edit(/how-to/workflows/syntek-*/**)"] + [d for d in E["SMF_DENY"].splitlines() if d]}
data["hooks"] = json.loads(E["SMF_HOOKS"])
seed.write_text(json.dumps(data, indent=2) + "\n")
# D81: syntek-author's refresh data lists the family's entries as media's does; media's own
# asks and denies stay media's.
mine = json.loads((media / "migrations" / "family-refresh.json").read_text())
theirs = json.loads(json.dumps(mine))
theirs["template"] = "syntek-author"
(author / "migrations" / "family-refresh.json").write_text(json.dumps(theirs, indent=2) + "\n")
PYFIX
  sm_commit_all "$2" 'fixture: the family manifest and seed rules'
}

self_test() {
  local tmp real_names="$SM_AUTHOR_NAMES_FILE"
  bold "▸ $SCRIPT_NAME --self-test"; log ""
  copier_init
  tmp="$(sm_mktemp)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" RETURN
  sm_author_fixture_template "$tmp/author" >/dev/null
  # The fixture syntek-author's own audit: a stub that reports every .md file carrying a dead
  # end, in syntek-author's finding shape.
  mkdir -p "$tmp/author/.github/scripts"
  cat > "$tmp/author/.github/scripts/doc-references.sh" <<'STUB'
#!/usr/bin/env bash
tree="${!#}"; st=0
while IFS= read -r f; do printf '  · check 1 — %s cites a dead end\n' "${f#"$tree"/}"; st=1; done \
  < <(grep -rlF --include='*.md' 'DEAD-END' "$tree" 2>/dev/null | sort)
exit "$st"
STUB
  sm_commit_all "$tmp/author" 'fixture: its doc-references audit'
  # Checks 27 and 28 (D86): the learning/ pair, a map of its own and the family resolver under
  # its name, as syntek-author ships them since v0.8.0 (the resolver's bytes are media's
  # vendored copy, the family's).
  mkdir -p "$tmp/author/template/learning"
  printf '# CONTEXT.md — learning/\n' > "$tmp/author/template/learning/CONTEXT.md"
  printf '@./CONTEXT.md\n\n# CLAUDE.md — learning/\n' > "$tmp/author/template/learning/CLAUDE.md"
  printf '{"format": 1, "folders": [{"path": "library/src", "kind": "docs"}, {"path": "research/src"}, {"path": "assets"}]}\n' > "$tmp/author/template/.claude/syntek-author-dataroot.json"
  # Check 31 (D89): research/src, which syntek-author's map claims in every composite.
  mkdir -p "$tmp/author/template/research/src"
  printf '# CONTEXT.md — research/src/\n' > "$tmp/author/template/research/src/CONTEXT.md"
  cp "$SM_ROOT/template/.claude/syntek-media-dataroot.py" "$tmp/author/template/.claude/syntek-author-dataroot.py"
  sm_commit_all "$tmp/author" 'fixture: the learning pair, its map and the resolver'
  # Check 29 (D87): syntek-author's two scoped rules, and media's rules 04 with its paths list.
  local rn g
  for rn in 04-build-pipeline 09-data-root; do
    printf -- '---\npaths:\n  - "x/**"\n---\n\n# %s\n' "$rn" > "$tmp/author/template/.claude/rules/syntek-author/$rn.md"
  done
  sm_commit_all "$tmp/author" 'fixture: its path-scoped rules'
  sm_fixture_template "$tmp/media" >/dev/null
  { printf -- '---\npaths:\n'; while IFS= read -r g; do printf '  - "%s"\n' "$g"; done <<< "$SM_RULE_PATHS_04"
    printf -- '---\n\n# 04-toolkit-pipeline.md\n'; } > "$tmp/media/template/.claude/rules/syntek-media/04-toolkit-pipeline.md"
  sm_commit_all "$tmp/media" 'fixture: rules 04 with its paths list'
  # Check 31 (D89): media's own map, its resolver (the family's bytes) and the footage folder.
  mkdir -p "$tmp/media/template/production/src/footage/raw"
  cp "$SM_ROOT/template/.claude/syntek-media-dataroot.py" "$SM_ROOT/template/$SM_DATAROOT_MAP" "$tmp/media/template/.claude/"
  printf '# raw/\n\nCamera originals, never committed.\n' > "$tmp/media/template/production/src/footage/raw/README.md"
  sm_commit_all "$tmp/media" 'fixture: the data-root map, its resolver and the footage folder'
  # Check 22's inputs: the two manifests, as each template would write them for the same tag
  # (fixture bytes: each entry's hash is its path's), and the fixture syntek-author's seed with
  # the family's asks, deny and hooks.
  write_family_fixtures "$tmp/media" "$tmp/author"
  SM_AUTHOR_NAMES_FILE="$tmp/names.txt"
  { printf '# fixture names\n'; author_names "$tmp/author"; } > "$SM_AUTHOR_NAMES_FILE"
  AUTHOR_SRC="$tmp/author"; MEDIA_SRC="$tmp/media"; GLOBAL=true
  global_state "$AUTHOR_SRC" "$MEDIA_SRC"
  mkdir -p "$tmp/w"
  run_flow author-fiction "$tmp/w"
  st_baseline "the fixture media sharing a project with the fixture syntek-author"

  local h="$tmp/held"
  B_COPY=1;   probe "check 1 fires when media collides" "check 1 — [author-fiction] media could not apply"; B_COPY=0
  mv "$PROJ/$SM_ANSWERS_FILE" "$h"; probe "check 2 fires when an answers file is missing" "check 2"; mv "$h" "$PROJ/$SM_ANSWERS_FILE"
  A_UPDATE=1; probe "check 3 fires when syntek-author's update fails" "check 3"; A_UPDATE=0
  cp "$PROJ/$B_RULE" "$h"; grep -vF "$B_MARK" "$h" > "$PROJ/$B_RULE"
  probe "check 4 fires when media's change does not arrive" "check 4"; cp "$h" "$PROJ/$B_RULE"
  mv "$PROJ/$B_RULE" "$h"; probe "check 5 fires when one template's file vanishes" "check 5"; mv "$h" "$PROJ/$B_RULE"
  A_OWNED+=("README.md"); probe "check 6 fires on a shared file syntek-author owns" "check 6 — [author-fiction] README.md"; unset 'A_OWNED[-1]'
  printf 'x\n' > "$PROJ/CONTEXT.md.rej"; probe "check 7 fires on a rejected hunk" "check 7"; rm -f "$PROJ/CONTEXT.md.rej"
  cp "$W/post-media.sha" "$h"; sed -i -E '0,/^README\.md\t/s/^(README\.md\t).*/\1changed/' "$W/post-media.sha"
  probe "check 8 fires when media's copy changes a byte that was there" "check 8 — [author-fiction] media's copy changed syntek-author's README.md"; cp "$h" "$W/post-media.sha"
  cp "$W/post-settings.json" "$h"; sed -i 's/"model": "opus"/"model": "sonnet"/' "$W/post-settings.json"
  probe "check 8 fires when media's copy changes a settings value it does not offer (D81)" "check 8 — [author-fiction] media's copy changed syntek-author's .claude/settings.json beyond the entries its baseline task offers: model changed"; cp "$h" "$W/post-settings.json"
  printf 'brand/src/design-system/tokens.css\n' >> "$W/a-changed.txt"
  probe "check 9 fires when syntek-author's update touches a media path" "check 9"; sed -i '$d' "$W/a-changed.txt"
  printf '.claude/MEMORY.md\n' >> "$W/b-changed.txt"
  probe "check 10 fires when media's update touches a shared file" "check 10 — [author-fiction] media's update touched .claude/MEMORY.md"; sed -i '$d' "$W/b-changed.txt"
  printf 'README.md\n' > "$W/a-again.txt"; probe "check 11 fires when a second syntek-author update changes a file" "check 11"; : > "$W/a-again.txt"
  cp "$W/shared-after.sha" "$h"; sed -i -E 's/^(\.mcp\.json\t).*/\1changed/' "$W/shared-after.sha"
  probe "check 12 fires when a shared file is no longer syntek-author's" "check 12 — [author-fiction] the shared path .mcp.json"; cp "$h" "$W/shared-after.sha"
  sed -i -E 's/^(AGENTS\.md\t).*/\1changed/' "$W/shared-after.sha"
  probe "check 12 fires when a newly filled agent entrypoint changes" "check 12 — [author-fiction] the shared path AGENTS.md"; cp "$h" "$W/shared-after.sha"
  sed -i -E 's/^(\.agents\/skills\t).*/\1changed/' "$W/shared-after.sha"
  probe "check 12 fires when the shared skills link target changes" "check 12 — [author-fiction] the shared path .agents/skills"; cp "$h" "$W/shared-after.sha"
  A_TOP_NAMES+=("toolkit"); probe "check 13 fires on a top-level name syntek-author also takes" "check 13 — media's top-level path toolkit"; unset 'A_TOP_NAMES[-1]'
  A_SKILL_NAMES+=("write-script"); probe "check 13 fires on a skill name syntek-author also takes" "check 13 — media's skill write-script"; unset 'A_SKILL_NAMES[-1]'
  mv "$PROJ/.claude/rules/syntek-author" "$tmp/held-rules"; probe "check 14 fires when a rules folder is missing" "check 14 — [author-fiction] .claude/rules/syntek-author/"; mv "$tmp/held-rules" "$PROJ/.claude/rules/syntek-author"
  REV_A=1; probe "check 15 fires when syntek-author cannot follow media" "check 15"; REV_A=0
  printf 'publishing/src/publish-log.md\n' > "$W/b-again.txt"; probe "check 16 fires when a second media update changes a file" "check 16"; : > "$W/b-again.txt"
  S17_BACK=true; probe "check 17 fires when a deleted shared file comes back" "check 17 — [author-fiction] media's update recreated"; S17_BACK=false
  printf 'README.md\n' >> "$W/r-changed.txt"
  probe "check 18 fires when taking a platform away touches a shared file" "check 18 — [author-fiction] media's update with PLATFORMS without"; sed -i '$d' "$W/r-changed.txt"
  cp "$W/post-remove.sha" "$h"; sed -i -E 's#^(standards/style/style-sheet\.md\t).*#\1changed#' "$W/post-remove.sha"
  probe "check 18 fires when taking a platform away changes a syntek-author file" "check 18 — [author-fiction] media's update with PLATFORMS without youtube, MEDIA_KINDS without audiobook changed syntek-author's standards/style/style-sheet.md"; cp "$h" "$W/post-remove.sha"
  cp "$W/b-copy.log" "$h"; sed -i 's/filter\.lfs\.required/filter.lfs.(dropped)/g' "$W/b-copy.log"
  probe "check 19 fires when the copy message drops a line" "check 19 — [author-fiction] media's copy output does not carry 'filter.lfs.required'"; cp "$h" "$W/b-copy.log"
  NAMES_DRIFT="+ skill new-skill"; probe "check 20 fires when syntek-author has moved past the frozen names" "check 20"; NAMES_DRIFT=""
  printf '· check 1 — brand/CONTEXT.md cites a dead end\n' >> "$W/dr-composite.txt"
  probe "check 21 fires when syntek-author's audit reports something new on the composite" "check 21 — [author-fiction] syntek-author's doc-references.sh reports on the composite only"
  sed -i '$d' "$W/dr-composite.txt"
  # 23: the warning over the render without its guide.
  cp "$W/c23-copy.log" "$h"; grep -v 'older than v0.6.0' "$h" > "$W/c23-copy.log" || true
  probe "check 23 fires when the copy-time warning is missing (D84)" "check 23 — media's copy over a syntek-author project without"; cp "$h" "$W/c23-copy.log"
  cp "$W/b-copy.log" "$h"; printf 'syntek-media: %s.\n' "$SM_AUTHOR_GUIDE_WARNING" >> "$W/b-copy.log"
  probe "check 19 fires when the copy over a full render prints the copy-time warning (D84)" "check 19 — [author-fiction] media's copy over a syntek-author project that has its guide printed"; cp "$h" "$W/b-copy.log"
  # 24: a two-sentence line in a media chapter, read by the fixture's own make lint.
  mkdir -p "$PROJ/$MEDIA_CHAPTERS"; printf '# A chapter\n\nOne sentence. Another sentence.\n' > "$PROJ/${MEDIA_CHAPTERS}01-overview.md"
  capture_lint "$PROJ" "$W/lint.txt"
  probe "check 24 fires on a lint finding in a media chapter (D84)" "check 24 — [author-fiction] syntek-author's make lint or flags reports a line in media's chapters"
  rm -rf "${PROJ:?}/how-to/src/TEMPLATE-GUIDE/syntek-media"; capture_lint "$PROJ" "$W/lint.txt"
  # 25: a duplicated hook entry, a duplicated server, a record gone.
  local rev="$W/rev"
  cp "$rev/.claude/settings.json" "$h"
  python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["hooks"]["PreToolUse"].append(d["hooks"]["PreToolUse"][0]); json.dump(d, open(p, "w"), indent=2)' "$rev/.claude/settings.json"
  c25_state "$rev" "$MEDIA_SRC/$SM_REFRESH_DATA" > "$W/c25-rev-update.txt"
  probe "check 25 fires on a hook entry that stands twice (D81)" "check 25 — [author-fiction] (rev-update) .claude/settings.json holds the hook entry PreToolUse"; cp "$h" "$rev/.claude/settings.json"
  c25_state "$rev" "$MEDIA_SRC/$SM_REFRESH_DATA" > "$W/c25-rev-update.txt"
  cp "$PROJ/.mcp.json" "$h"; sed -i 's/{"mcpServers": {/{"mcpServers": {"scrapling": {}, /' "$PROJ/.mcp.json"
  c25_state "$PROJ" "$MEDIA_SRC/$SM_REFRESH_DATA" > "$W/c25-update.txt"
  probe "check 25 fires on a server declared twice (D81)" "check 25 — [author-fiction] (update) .mcp.json declares the server scrapling 2 times"; cp "$h" "$PROJ/.mcp.json"
  git -C "$PROJ" update-ref -d refs/syntek-media/template
  c25_state "$PROJ" "$MEDIA_SRC/$SM_REFRESH_DATA" > "$W/c25-update.txt"
  probe "check 25 fires when media's record is missing (D81)" "check 25 — [author-fiction] (update) refs/syntek-media/template is missing"
  c25_state "$rev" "$MEDIA_SRC/$SM_REFRESH_DATA" > "$W/c25-rev-update.txt"; : > "$W/c25-update.txt"
  # 26: the lessons, each fault on state recomputed here (D86).
  local lf="$PROJ/learning/knots/MISSION.md" ll="$tmp/media-update.log"
  cp "$lf" "$h"; printf 'x\n' >> "$lf"
  c26_state "$PROJ" "$W/c26-planted.sha" > "$W/c26.txt"; cp "$h" "$lf"
  probe "check 26 fires when an update changes a lesson's bytes" "check 26 — [author-fiction] a lesson changed or went missing: learning/knots/MISSION.md"
  rm "$rev/learning/syntek-media/framing/MISSION.md"
  c26_state "$rev" "$W/c26-rev-planted.sha" > "$W/c26.txt"; git -C "$rev" checkout -q -- learning/syntek-media/framing/MISSION.md
  probe "check 26 fires when a lesson in media's folder goes missing, media first" "check 26 — [author-fiction] a lesson changed or went missing: learning/syntek-media/framing/MISSION.md"
  printf 'x\n' > "$PROJ/learning/ferry-sound/MISSION.md.rej"
  c26_state "$PROJ" "$W/c26-planted.sha" > "$W/c26.txt"; rm -f "$PROJ/learning/ferry-sound/MISSION.md.rej"
  probe "check 26 fires on a rejected hunk under learning/" "check 26 — [author-fiction] a conflict was left under learning/: learning/ferry-sound/MISSION.md.rej"
  printf '    identical  learning/syntek-author/drafting/MISSION.md\n' > "$ll"
  c26_state "$PROJ" "$W/c26-planted.sha" "$ll" > "$W/c26.txt"
  probe "check 26 fires when media's output names a path under learning/" "check 26 — [author-fiction] media's output in media-update.log names a path under learning/: identical  learning/syntek-author/drafting/MISSION.md"
  : > "$W/c26.txt"
  # 27: the pair and media's record (D86).
  local pair
  pair="$(c27_pair "$PROJ")"; cp "$PROJ/learning/CLAUDE.md" "$h"; printf 'x\n' >> "$PROJ/learning/CLAUDE.md"
  c27_state "$PROJ" "$pair" update > "$W/c27.txt"; cp "$h" "$PROJ/learning/CLAUDE.md"
  probe "check 27 fires when media's update changes syntek-author's learning/ pair" "check 27 — [author-fiction] media's update changed what syntek-author's render left at learning/CLAUDE.md"
  local rold rblob ridx="$tmp/c27.index" rtree rnew
  rold="$(git -C "$rev" rev-parse refs/syntek-media/template)"
  rblob="$(printf '# a lesson\n' | git -C "$rev" hash-object -w --stdin)"
  GIT_INDEX_FILE="$ridx" git -C "$rev" read-tree "$rold"
  GIT_INDEX_FILE="$ridx" git -C "$rev" update-index --add --cacheinfo "100644,$rblob,learning/knots/MISSION.md"
  rtree="$(GIT_INDEX_FILE="$ridx" git -C "$rev" write-tree)"
  rnew="$(sm_git "$rev" commit-tree "$rtree" -p "$rold" -m 'a record holding a lesson')"
  git -C "$rev" update-ref refs/syntek-media/template "$rnew"
  c27_state "$rev" "$(c27_pair "$rev")" update > "$W/c27.txt"; git -C "$rev" update-ref refs/syntek-media/template "$rold"
  probe "check 27 fires when media's render record holds a path under learning/" "check 27 — [author-fiction] media's render record refs/syntek-media/template holds learning/knots/MISSION.md"
  : > "$W/c27.txt"
  # 28: the two maps and syntek-author's resolver (D86), the first problem each.
  printf '{"format": 1, "folders": [{"path": "library/src/scans"}]}\n' > "$PROJ/.claude/syntek-media-dataroot.json"
  c28_state "$PROJ" over-author > "$tmp/c28.all"; head -1 "$tmp/c28.all" > "$W/c28.txt"
  probe "check 28 fires when media's map claims a folder inside syntek-author's" "check 28 — [author-fiction] over-author, external: media's map names library/src/scans, which meets library/src"
  printf '{"format": 1, "folders": [{"path": "production/src/footage"}], "roles": [{"name": "footage", "evidence": "yes"}]}\n' > "$PROJ/.claude/syntek-media-dataroot.json"
  c28_state "$PROJ" over-author > "$tmp/c28.all"; head -1 "$tmp/c28.all" > "$W/c28.txt"
  probe "check 28 fires when syntek-author's resolver cannot read media's map" "check 28 — [author-fiction] over-author, external: syntek-author's status reports: "
  rm -f "$PROJ/.claude/syntek-media-dataroot.json"
  printf '{"format": 1, "folders": [{"path": "production/src/footage"}], "roles": [{"name": "footage", "evidence": true, "repo": "skip"}]}\n' > "$PROJ/.claude/syntek-media-dataroot.json"
  c28_state "$PROJ" over-author > "$W/c28.txt"
  probe_clean "check 28 is quiet where media's map claims only its footage folder, under either store"
  rm -f "$PROJ/.claude/syntek-media-dataroot.json"
  mv "$PROJ/.claude/syntek-author-dataroot.py" "$h"
  c28_state "$PROJ" over-author > "$W/c28.txt"; mv "$h" "$PROJ/.claude/syntek-author-dataroot.py"
  probe "check 28 fires when the composite has no syntek-author resolver" "check 28 — [author-fiction] over-author: syntek-author's resolver .claude/syntek-author-dataroot.py is not in the composite"
  : > "$W/c28.txt"
  # 29: the scoped rules' frontmatter after both updates (D87), one fault each.
  local r04="$PROJ/.claude/rules/syntek-media/04-toolkit-pipeline.md"
  cp "$W/c29.txt" "$tmp/c29.held"; cp "$r04" "$h"
  sed -i '1,/^---$/{/^---$/!d}; 1d' "$r04"
  c29_state "$PROJ" over-author > "$W/c29.txt"
  probe "check 29 fires when media's frontmatter is stripped in a composite" "check 29 — [author-fiction] over-author: .claude/rules/syntek-media/04-toolkit-pipeline.md no longer opens with exactly SM_RULE_PATHS_04's frontmatter"
  cp "$h" "$r04"
  local a09="$PROJ/.claude/rules/syntek-author/09-data-root.md"; cp "$a09" "$tmp/a09.held"
  printf '# 09 — data root\n' > "$a09"
  c29_state "$PROJ" over-author > "$W/c29.txt"
  probe "check 29 fires when syntek-author's frontmatter is stripped in a composite" "check 29 — [author-fiction] over-author: syntek-author's .claude/rules/syntek-author/09-data-root.md no longer opens"
  cp "$tmp/a09.held" "$a09"
  cp "$PROJ/.claude/rules/syntek-media/01-layout-and-routing.md" "$tmp/r01.held"
  { printf -- '---\npaths:\n  - "x"\n---\n'; cat "$tmp/r01.held"; } > "$PROJ/.claude/rules/syntek-media/01-layout-and-routing.md"
  c29_state "$PROJ" over-author > "$W/c29.txt"
  probe "check 29 fires when another media rules file gains frontmatter" "check 29 — [author-fiction] over-author: .claude/rules/syntek-media/01-layout-and-routing.md opens with ---"
  cp "$tmp/r01.held" "$PROJ/.claude/rules/syntek-media/01-layout-and-routing.md"
  c29_state "$PROJ" over-author > "$W/c29.txt"
  probe_clean "check 29 logs the composite's total and finds nothing once the frontmatter is back"
  # 30: media's unscoped share past the family ceiling (D88), and only media's.
  head -c "$SM_COMPANION_SHARE" /dev/zero | tr '\0' x >> "$PROJ/.claude/rules/syntek-media/01-layout-and-routing.md"
  c29_state "$PROJ" over-author > "$W/c29.txt"
  probe "check 30 fires when media's unscoped share passes the cap in a composite" "check 30 — [author-fiction] over-author: media's unscoped share is"
  cp "$tmp/r01.held" "$PROJ/.claude/rules/syntek-media/01-layout-and-routing.md"
  cp "$PROJ/.claude/CLAUDE.md" "$tmp/cm.held"
  head -c "$SM_COMPANION_SHARE" /dev/zero | tr '\0' x >> "$PROJ/.claude/CLAUDE.md"
  c29_state "$PROJ" over-author > "$W/c29.txt"
  probe_clean "check 30 leaves the root files out of media's share"
  cp "$tmp/cm.held" "$PROJ/.claude/CLAUDE.md"
  cp "$tmp/c29.held" "$W/c29.txt"
  # 31: each resolver and the footage folder's binding (D89), narrowed to one resolver and one
  # store per probe, so one mutation gives one finding. The map is rewritten, then put back.
  local mp="$PROJ/$SM_DATAROOT_MAP" p31="check 31 — [author-fiction] over-author, .claude/syntek-media-dataroot.py"
  local a31="check 31 — [author-fiction] over-author, .claude/syntek-author-dataroot.py"
  git -C "$PROJ" checkout -q -- "$SM_DATAROOT_MAP" research/src
  st_c31_map() { # $1 = the folder's roles (JSON), $2 = its pull key (JSON, or empty), $3 = footage's repo key
    printf '{"format": 1, "folders": [{"path": "production/src/footage", "roles": %s%s}], "roles": [{"name": "footage", "evidence": true%s}, {"name": "approved-take", "evidence": true, "repo": "skip"}]}\n' \
      "$1" "${2:+, \"pull\": $2}" "$3" > "$mp"
  }
  st_c31_map '["footage", "approved-take", "asset"]' '"named"' ', "repo": "skip"'
  c31_state "$PROJ" over-author media external > "$W/c31.txt"
  probe "check 31 fires when the folder's binding admits a role it should refuse" "$p31, external: add production/src/footage/raw/c31-refused.mp4 --role asset exits 0"
  st_c31_map '["footage", "approved-take", "generated"]' '"named"' ', "repo": "skip"'
  c31_state "$PROJ" over-author author repo > "$W/c31.txt"
  probe "check 31 fires when generated is filed in the folder under repo" "$a31, repo: add production/src/footage/raw/c31-refused.mp4 --role generated exits 0"
  st_c31_map '["approved-take"]' '"named"' ', "repo": "skip"'
  c31_state "$PROJ" over-author media external > "$W/c31.txt"
  probe "check 31 fires when --role footage is not filed under external" "$p31, external: add production/src/footage/raw/c31-take.mp4 --role footage exits 2"
  st_c31_map '["footage", "approved-take"]' '"named"' ''
  c31_state "$PROJ" over-author author repo > "$W/c31.txt"
  probe "check 31 fires when --role footage is refused under repo" "$a31, repo: add production/src/footage/raw/c31-take.mp4 --role footage exits 2"
  st_c31_map '["footage", "approved-take"]' '' ', "repo": "skip"'
  c31_state "$PROJ" over-author media external > "$W/c31.txt"
  probe "check 31 fires when a whole pull restores the footage folder" "$p31, external: a whole pull (exit 0) prints no 'pull leaves out production/src/footage' line; restores production/src/footage/raw/c31-take.mp4"
  git -C "$PROJ" checkout -q -- "$SM_DATAROOT_MAP"
  # A stand-in resolver that runs the real one but for a named pull, which it drops.
  local rv="$PROJ/.claude/syntek-media-dataroot.py"
  mv "$rv" "$PROJ/.claude/c31-held.py"
  printf 'import runpy, sys\nif sys.argv[1:2] == ["pull"] and len(sys.argv) > 2:\n    sys.exit(0)\nsys.argv[0] = ".claude/c31-held.py"\nrunpy.run_path(".claude/c31-held.py", run_name="__main__")\n' > "$rv"
  c31_state "$PROJ" over-author media external > "$W/c31.txt"
  probe "check 31 fires when a named pull leaves the clip out" "$p31, external: pull 'production/src/footage/*' exits 0 and does not restore production/src/footage/raw/c31-take.mp4"
  mv "$PROJ/.claude/c31-held.py" "$rv"
  rm -rf "${PROJ:?}/research/src"
  c31_state "$PROJ" over-author media external > "$W/c31.txt"
  probe "check 31 fires when the composite lacks research/src" "$p31, external: research/src is not in the composite"
  git -C "$PROJ" checkout -q -- research/src
  mv "$rv" "$h"
  c31_state "$PROJ" over-author media > "$W/c31.txt"; mv "$h" "$rv"
  probe "check 31 fires when the composite has no media resolver" "check 31 — [author-fiction] over-author: the resolver .claude/syntek-media-dataroot.py is not in the composite"
  c31_state "$PROJ" over-author > "$W/c31.txt"
  probe_clean "check 31 is quiet for both resolvers under both stores once the map and resolver are back"
  : > "$W/c31.txt"
  # 22: the comparison runs for real on the fixture manifests and seed, once per mutation.
  local am="$tmp/author/family-shared.json" seed="$tmp/author/template/.claude/settings.json"
  cp "$am" "$tmp/manifest.held"; cp "$seed" "$tmp/seed.held"
  python3 -c 'import json,sys; m=json.load(open(sys.argv[1])); [e.update(sha256="f"*64) for e in m["files"] if e["path"]==".mcp.json"]; json.dump(m,open(sys.argv[1],"w"))' "$am"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires when a vendored file's bytes differ from the --author tree's manifest" "check 22 — .mcp.json: media's family-shared.json records sha256"
  python3 -c 'import json,sys; m=json.load(open(sys.argv[1])); m["release"]="unreleased"; json.dump(m,open(sys.argv[2],"w"))' "$tmp/manifest.held" "$am"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires when the --author tree is not the tag media vendors from" "check 22 — the --author tree's family-shared.json records release 'unreleased', not $SM_FAMILY_RELEASE"
  python3 -c 'import json,sys; m=json.load(open(sys.argv[1])); m["files"].append({"path": ".claude/hooks/new-hook.sh", "source": "template/.claude/hooks/new-hook.sh", "kind": "file", "bytes": 1, "sha256": "0"*64}); json.dump(m,open(sys.argv[2],"w"))' "$tmp/manifest.held" "$am"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires on a family file a later tag adds, which media has not adopted" "check 22 — the --author tree's family-shared.json lists .claude/hooks/new-hook.sh"
  cp "$tmp/manifest.held" "$am"
  sed -i 's/"timeout": 10/"timeout": 20/' "$seed"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires when syntek-author's seed hooks differ from the ones media's seed copies" "check 22 — _common.sh's SM_SETTINGS_HOOKS is not the --author tree's seed's hooks key"
  cp "$tmp/seed.held" "$seed"
  sed -i 's/"idleCompaction": false/"idleCompaction": true/' "$seed"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires when syntek-author's seed sets a top-level value media's does not (D81)" "check 22 — _common.sh's SM_SETTINGS_TOP sets idleCompaction to false"
  cp "$tmp/seed.held" "$seed"
  sed -i 's#"Edit(/how-to/docs/\*\*)",##' "$seed"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires when syntek-author's seed no longer denies the guide's edits (D84, D98)" "check 22 — _common.sh's SM_SETTINGS_DENY holds the guide's Edit(/how-to/docs/**)"
  cp "$tmp/seed.held" "$seed"
  python3 -c 'import json,sys; m=json.load(open(sys.argv[1])); m["blocks"].append({"name": "later", "source": "copier.yml", "begin": "# BEGIN family-shared later (D48)", "end": "# END family-shared later (D48)", "bytes": 1, "sha256": "0"*64}); json.dump(m,open(sys.argv[2],"w"))' "$tmp/manifest.held" "$am"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires on a family block a later tag adds, which nothing defers since D81" "check 22 — the --author tree's family-shared.json lists the later block"
  cp "$tmp/manifest.held" "$am"
  local ar="$tmp/author/$SM_REFRESH_DATA" ac="$tmp/author/copier.yml"
  cp "$ar" "$tmp/refresh.held"; cp "$ac" "$tmp/copier.held"
  python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["refresh"].pop(0); json.dump(d, open(p, "w"), indent=2)' "$ar"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires when the two templates' refresh lists drift (D81)" "check 22 — media's migrations/family-refresh.json lists refresh"
  cp "$tmp/refresh.held" "$ar"
  # D98 (syntek-author D62): syntek-author's own copy-only tooling/local/ pair is in its refresh
  # list but not in its family manifest, so it is not drift; the supersedes swap is the family's.
  python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["refresh"].append("tooling/local/CLAUDE.md"); json.dump(d, open(p, "w"), indent=2)' "$ar"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe_clean "check 22 is quiet on a refresh entry of syntek-author's own that its manifest does not list (D98)"
  cp "$tmp/refresh.held" "$ar"
  python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["settings"]["supersedes"]=[{"key": "permissions.deny", "old": "Edit(/how-to/**)", "new": ["Edit(/how-to/*.md)"]}]; json.dump(d, open(p, "w"), indent=2)' "$ar"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires when the two templates' supersedes swaps drift (D98)" "check 22 — media's migrations/family-refresh.json supersedes"
  cp "$tmp/refresh.held" "$ar"
  python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["settings"]["newTopValue"]=True; json.dump(d, open(p, "w"), indent=2)' "$ar"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires on a top-level value syntek-author's refresh data adds, which media's lacks (D13)" "check 22 — media's migrations/family-refresh.json lists newTopValue \"absent\", the --author tree's true"
  cp "$tmp/refresh.held" "$ar"
  sed -i 's/ baseline --src / baseline --quiet --src /' "$ac"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe "check 22 fires when syntek-author's baseline task drifts from the one media transcribes (D81)" "check 22 — _common.sh's SM_BASELINE_TASK is not the --author tree's last _tasks entry"
  cp "$tmp/copier.held" "$ac"
  FAMILY_DRIFT="$(sm_family_py compare "$MEDIA_SRC" "$AUTHOR_SRC")"
  probe_clean "the fixtures share the project cleanly again once every mutation is undone"

  SM_AUTHOR_NAMES_FILE="$real_names"
  st_finish "templates that coexist from templates that collide"
}

if $SELF_TEST; then
  self_test
  exit $?
fi

resolve_author_dir "$AUTHOR_ARG"
if $REFRESH; then
  [[ -n "$SM_AUTHOR_DIR" ]] || die "--refresh-names needs syntek-author: --author DIR, SYNTEK_AUTHOR_DIR or ../syntek-author"
  refresh_names "$SM_AUTHOR_DIR"
  exit 0
fi
if [[ -z "$SM_AUTHOR_DIR" ]]; then
  bold "▸ $SCRIPT_NAME"
  skip_named "coexist-test.sh, every check" "no syntek-author working tree (--author DIR, SYNTEK_AUTHOR_DIR or ../syntek-author) — coexistence untested is not coexistence proven"
  exit 0
fi
[[ -f "$SM_ROOT/copier.yml" ]] || die "no copier.yml at $SM_ROOT"
for k in $KINDS; do [[ " $SM_KINDS " == *" $k "* ]] || die "unknown BRAND_KIND: $k"; done
copier_init
command -v python3 >/dev/null 2>&1 || die "python3 is not installed"

AUTHOR_SRC="$SM_AUTHOR_DIR"; MEDIA_SRC="$SM_ROOT"
bold "▸ $SCRIPT_NAME (syntek-author: $SM_AUTHOR_DIR, $(git -C "$SM_AUTHOR_DIR" rev-parse --short HEAD 2>/dev/null || echo '?') plus working tree)"
global_state "$AUTHOR_SRC" "$MEDIA_SRC"
STATUS=0; GLOBAL=true
for kind in $KINDS; do
  work="$(sm_mktemp)"
  run_flow "$kind" "$work"
  run_checks
  GLOBAL=false
  if [[ ${#FINDINGS[@]} -eq 0 ]]; then
    log "  ✓ $kind (over $(author_doc_for_kind "$kind")) — both applied, both updated twice, $(grep -c . "$work/b-added.txt") media path(s) and ${#A_OWNED[@]} syntek-author-owned path(s) disjoint; $R_WHAT; the other order applies"
    sed -n 's/^L\t/    · /p' "$work/c29.txt" | while IFS= read -r l; do log "$l"; done
    sm_rmtree "$work"
  else
    bold "✗ $kind — ${#FINDINGS[@]} finding(s) (work kept in $work; Copier's output in $work/flow.log):"
    print_findings
    sed -n 's/^L\t/    · /p' "$work/c29.txt" | while IFS= read -r l; do log "$l"; done
    if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
      echo "::group::Copier output for $kind (last 80 lines of flow.log)"
      tail -n 80 "$work/flow.log" 2>/dev/null || true
      echo "::endgroup::"
    fi
    STATUS=1
  fi
done
log ""
[[ "$STATUS" -eq 0 ]] && { bold "✓ syntek-media and syntek-author share every project cleanly, in either order."; exit 0; }
log "  DESIGN.md Section 9: own answers file, own rules folder, own skills, the shared paths seeded"
log "  in both and update-gated in media, the family-shared bytes one tag's (D80); Section 10 lists"
log "  what goes wrong when one slips."
exit 1
