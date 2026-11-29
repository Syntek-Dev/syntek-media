#!/usr/bin/env bash
#
# update-test.sh — Prove `copier update` keeps the author's work and delivers the template's.
#
#                  A generated project lives for years and takes template improvements by
#                  `copier update -a .copier-answers.syntek-media.yml` (DESIGN.md D3). Each
#                  ownership class (Section 3) is a promise about what an update does: a seed
#                  the author edited is kept, and one they deleted comes back; a seed-once
#                  example they deleted stays deleted; a copy-only shared file is never touched
#                  again, deleted or edited; their own pieces are never touched; a
#                  template-owned file takes the new version; a platform taken away takes the
#                  files it generated and nothing else, and leaves what the author wrote in a
#                  folder it gates. Every one of those promises rests on a line in
#                  copier.yml, and none of them fails loudly when the line is wrong — the
#                  update reports success either way. So this test performs real updates, the
#                  way an author meets them, per brand kind:
#
#                    1. snapshot the working tree as a template and render a project from it;
#                    2. act as the author: add a MEMORY.md entry, edit tokens.css, delete the
#                       seed-once examples, delete publish-log.md, write a piece of their own,
#                       delete .claude/skills/CLAUDE.md and edit CONTEXT.md; commit;
#                    3. change a template-owned skill in the template; commit;
#                    4. `copier update -a` (the answers file is not Copier's default); commit;
#                    5. update again with nothing changed;
#                    6. in a clone, try an update that changes BRAND_KIND (D14 refuses it);
#                    7. update with one platform taken away — the one with the most catalogue
#                       paths (podcast, where the project has it: DESIGN.md Section 7), after
#                       writing and committing a show register and its saved feed, as the
#                       author's project would, in the folder that platform gates;
#                    8. assert.
#
#                  Twenty-seven checks per brand kind:
#                    1. The project renders.
#                    2. `copier update` succeeds.
#                    3. The author's MEMORY.md entry survives.
#                    4. The author's edit to brand/src/design-system/tokens.css survives.
#                    5. The deleted seed-once examples stay deleted (and at least one shipped).
#                    6. The deleted publishing/src/publish-log.md comes back (skills cite it).
#                    7. The author's own piece is byte-for-byte untouched.
#                    8. The template-owned skill carries the template's change.
#                    9. No conflict is left behind (no *.rej file, no conflict marker).
#                   10. An update that changes BRAND_KIND is refused, by BRAND_KIND's own
#                       validator ("BRAND_KIND cannot change on update"), not by some other
#                       failure such as a dirty tree.
#                   11. The refused update touched nothing: the clone's work tree is clean and
#                       its answers file still records the original BRAND_KIND.
#                   12. The update printed _message_before_update ("Before you answer: removing
#                       a platform or a media kind deletes …"), naming every platform and every
#                       media kind — the only warning before a removal deletes filled-in seeds.
#                   13. An update that takes one platform away succeeds, deletes exactly the
#                       files the project held under that platform's catalogue paths and
#                       nothing else, and leaves no conflict (D16). The platform is the one
#                       with the most catalogue paths (_common.sh removable_value): two files
#                       for most; for podcast also the feed folder's pair, the feed workflow's
#                       four files and the feed guide. Where it is podcast, a fixture show
#                       register publishing/src/podcast/harbour-lane-talks.toml and its saved
#                       feed harbour-lane-talks.feed.xml, written and committed before the
#                       removal, are still there and byte-identical after it (D59: the
#                       author's registers and feeds stay).
#                   14. A copy-only shared file the author deleted stays deleted, and one they
#                       edited stays as edited (D11: copy only, never on update).
#                       D73 and D76 extend this to every agent path, preserving an edited
#                       skills link target and native configuration as well as deleted
#                       entrypoints, and never recreating the retired .claude/mcp_config.json.
#                   15. A second update with no template change leaves `git status
#                       --porcelain` empty.
#
#                   16. Copies over existing agent entrypoints, configuration, a real .agents
#                       folder, a real .agents/skills folder, a .agents/skills link to another
#                       folder in the project, an .agents link to another folder in the
#                       project and the 0.4.1 link to .claude preserve every prior byte and
#                       link target, write nothing new through or into an existing .agents
#                       link, skills folder or skills link, and explain manual setup (D73,
#                       D76). Since 0.6.0 every copy runs the baseline task, which offers the
#                       family's two servers to an existing MCP file of a recorded client
#                       (D81), so the existing .codex/config.toml already declares both: the
#                       offer is then a no-op and every prior byte is still kept. A copy takes D76's pre-copy check (_common.sh
#                       sm_agents_copy_args): an .agents link or file is copied with
#                       --exclude /.agents, a real .agents/skills folder with --exclude
#                       /.agents/skills, and a .agents/skills link of any target with no
#                       exclude at all (Copier skips it).
#                   17. An update that crosses v0.4.2 from a project in the 0.4.1 shape
#                       (.agents -> .claude, an author-edited .claude/mcp_config.json)
#                       succeeds, and the D76 migration converts it: .agents a real folder,
#                       .agents/skills the link ../.claude/skills, .agents/mcp_config.json
#                       the author's bytes, .claude/mcp_config.json gone, every action printed,
#                       and the commit hint names .claude/mcp_config.json because it moved. Run
#                       by hand where _src_path is Copier's gh: shorthand and no
#                       .claude/mcp_config.json exists, its 'run again' line clones a URL git
#                       understands (no gh:) and its commit hint names only .agents.
#                   18. The migration is idempotent: run again it changes no byte and says
#                       nothing changed, and a further update crosses no version and runs
#                       nothing (git status stays empty).
#                   19. The migration leaves every other .agents untouched and says so: a real
#                       folder, a link to another folder in the project, none at all, and a
#                       link checked out as a text file (core.symlinks=false).
#                   20. An update across v0.4.2 where .agents is a link to a folder OUTSIDE the
#                       project (which Copier refuses to render beneath, before _exclude is
#                       read) succeeds through D76's unversioned hold/restore pair: the link
#                       comes back with the same target, no .agents.syntek-held is left,
#                       Git sees no change to either, the restore is printed, and nothing is
#                       written in the folder the link points to (D11's second, transient
#                       exception: the link alone is renamed, aside and back).
#                   21. A stranded hold prints its fix: an update of that project that stops
#                       between the stages (a refused BRAND_KIND, in a clone) leaves the link
#                       held as .agents.syntek-held, and the hold stage itself prints the hand
#                       fix, whose first step is 'ls -ld .agents .agents.syntek-held' and
#                       whose last is 'mv .agents.syntek-held .agents'; that last step, run
#                       once .agents is absent, leaves the clone's work tree clean and the
#                       link's target unchanged. No line the update prints but the hold
#                       stage's own (each carries 'agents-outside-link:') holds that bare mv
#                       (since 0.4.5 _message_before_update points to the fix instead, D85):
#                       run while .agents stands, it moves the held link into the folder
#                       outside the project.
#                   22. _message_before_update ends with the crash pointer (DESIGN.md Sections
#                       3.5 and 10): 'If this update stops with OSError: [Errno 39] Directory
#                       not empty, never commit what it left', which sends the owner to
#                       README.md 'Updating a project' for the recovery; the protected command
#                       itself cannot go in the message, which prints after the command was
#                       typed.
#                   23. A stop after the render (DESIGN.md D76, D85): an update over a
#                       committed outside link that stops after its render (a failing
#                       after-stage entry, declared above restore in a scratch release
#                       v0.4.3, stands in for Copier's clean-up crash) leaves the link held
#                       and .agents absent: /.agents is in _skip_if_exists, and Copier 9.12.0
#                       and later leave every such path out of the diff they apply, so Copier
#                       never puts it back. The hand fix, run step by step as the hold stage
#                       prints it, puts the held link back there, and discarding the stopped
#                       update then leaves the project clean. On a copy where .agents stands
#                       again after git reset --hard (which restores the committed link and
#                       keeps the untracked held link: what an owner meets who runs it before
#                       the fix, and what syntek-author's update leaves beside media), the
#                       hand fix (rm .agents, then the mv) puts the held link back too.
#                       Neither writes anything outside the project. On another such copy the
#                       bare mv, run first, writes the held link into the outside folder (the
#                       control). And a held link committed beside an identical .agents makes
#                       the next update move nothing and ask for 'rm .agents.syntek-held'.
#                   24. An update from the newest earlier release (DESIGN.md D80, Section 7):
#                       the repository's newest release tag older than VERSION (v0.4.6 for
#                       0.5.0), read with git archive into a scratch template repository whose
#                       next commit, tagged v<VERSION>, is the working tree, so the update
#                       crosses the real release boundary. A project copied at that tag, then
#                       updated to v<VERSION> with --defaults, standalone and, where a
#                       syntek-author tree is found (--author, SYNTEK_AUTHOR_DIR or
#                       ../syntek-author), over a syntek-author project copied first: the update
#                       succeeds with no conflict; it records AGENT_CLIENTS and DATA_STORE as
#                       the family questions default them (D80, D81: the project's own record
#                       where the copy at the earlier tag holds them, as every copy since 0.5.0
#                       does; otherwise syntek-author's record where its answers file holds
#                       them; otherwise [] and repo); it creates no copy-only family path but
#                       the thirty-one D81's update script may write where the project never
#                       had them (the working-practice files and the guide's, never a client
#                       file or .mcp.json; D11: Copier never renders one); it delivers
#                       media's own data-root map and two family scripts, every file of its
#                       own user guide under how-to/*/syntek-media/ (D84) and the kind's
#                       MEDIA-<KIND>.md mode files; over syntek-author it changes no file
#                       syntek-author's copy wrote, but for the entries media's update script
#                       adds once to .claude/settings.json (D81: sm_settings_offered_only finds
#                       nothing else); it prints _message_after_update (its line on the records
#                       under refs/syntek-media/, which syntek-author's never holds); and a
#                       second update is a no-op. Where the update crosses v0.6.0 (the
#                       earlier tag below v0.6.0, VERSION 0.6.0 or later; otherwise these are
#                       gated off, and quiet), also: standalone, the thirteen shared how-to
#                       files and the guide guard are written where the project never had
#                       them, the guard executable; .claude/settings.json
#                       gains idleCompaction false, the SessionStart compact entry,
#                       the guide's six Edit(/how-to/…) denies in place of Edit(/how-to/**) (D98) and the guide guard's PreToolUse entry, each once, and
#                       its data-root guard entries keep their count, since no lane offers it;
#                       over syntek-author, the fourteen keep syntek-author's bytes (D81, D84);
#                       and, in both, the crossing update's output holds media's crossing report
#                       ('▸ v0.6.0 migration (syntek-media)', migrations/v0.6.0-how-to.py)
#                       exactly once, naming how-to/src/TEMPLATE-GUIDE/syntek-media/01-overview.md
#                       on a line of its own, then the vendored update script's report
#                       ('▸ syntek-media update report'), and the second update's output holds
#                       no crossing report (D84, D81). The integration runs Copier, and so the
#                       migrations, on Python 3.14 (_common.sh's pin). Without a release tag
#                       older than VERSION (a shallow clone) it SKIPs, named; without a
#                       syntek-author tree, so does its over-author half.
#                   25. Since 0.7.0 (DESIGN.md D86; syntek-author D57), in check 24's two
#                       projects, standalone and over syntek-author: lessons planted after the
#                       copy at the earlier release and committed (a topic at
#                       learning/<topic>/ holding `Template: syntek-media`, one without the
#                       line, and a learning/syntek-media/<topic>/ left from a removed
#                       sibling) keep every byte under learning/, syntek-author's pair
#                       included, through the update and a second update: the update writes,
#                       deletes and reports nothing there (no line of either update's output
#                       names a path under learning/). Invented topics, written at run time.
#                   26. The update from the newest earlier release that crosses 0.7.0 (the
#                       earlier tag below v0.7.0, VERSION 0.7.0 or later; otherwise these are
#                       gated off, and quiet, as check 24's are), standalone and over
#                       syntek-author: its output holds the v0.7.0 report
#                       ('▸ v0.7.0 migration (syntek-media)', migrations/v0.7.0-report.py)
#                       exactly once, with the syntek-author line '`v0.9.1` or later (the
#                       release media 0.7.0 vendors; a later media release names its own)' on
#                       a line of its own, the v0.8.0 lesson floor, and the data-root line that
#                       `status` exits 1 until the footage is filed (read with the report's
#                       lines joined, since it wraps); the second update's output holds no
#                       v0.7.0 report; and production/src/footage/manifest.toml, every file the
#                       footage folder's mirror holds (a clip planted in raw/ before the
#                       update) and the absence of a storage manifest
#                       (production/src/footage/external.toml) are as they were (DESIGN.md
#                       D86).
#                   27. The update from the newest earlier release that crosses 0.9.0 (the
#                       earlier tag below v0.9.0, VERSION 0.9.0 or later; otherwise these are
#                       gated off, and quiet, as check 26's are), standalone and over
#                       syntek-author: its output holds the v0.9.0 report
#                       ('▸ v0.9.0 migration (syntek-media)', migrations/v0.9.0-footage-roles.py)
#                       exactly once, before the vendored update script's report ('▸ syntek-media
#                       update report'), with its refusal line (an add of any other role in the
#                       footage folder, exit 2), its line that syntek-author's commands refuse
#                       only from syntek-author v0.11.0, the line that media's floor for
#                       combined projects is unchanged (read with the report's lines joined,
#                       since they wrap) and the storage-manifest pointer
#                       (git grep … production/src/footage/external.toml) on a line of its own;
#                       the second update's output holds no v0.9.0 report; the delivered
#                       .claude/syntek-media-dataroot.json equals, as JSON, the map of the
#                       working tree the update renders, D89's (the footage folder bound to
#                       footage and approved-take, "pull": "named"; shipped-seeds.sh check 28
#                       holds that file to the literal); and the footage records check 26 reads
#                       are as they were (DESIGN.md D89).
#
#                  Copier prints a MissingFileWarning on a fresh copy and on every update (the
#                  previous answers are read through _external_data, D14). It is expected and
#                  never a finding: only exit statuses, messages and files are judged. Since
#                  0.6.0 every copy runs syntek-author's baseline task and every update ends with
#                  the family update script (D81), on the Python that runs Copier, which
#                  _common.sh pins to 3.14: they write refs/syntek-media/ inside .git and may add
#                  listed entries to a settings or MCP file, never a change git status reports
#                  on a second update.
#
#                  Numbers are stable identifiers. Append, never renumber.
#
#                  What it CANNOT check: an upgrade from any release but the newest earlier
#                  one (check 24), which it renders from the repository's own tag, never from
#                  a published copy. Checks 17–21 and 23 tag the snapshot v0.4.1 and v0.4.2
#                  (and 23 a clone of it v0.4.3) and shape the old project by hand, so they
#                  prove the migration and its version gate, not 0.4.1's own files. Beyond
#                  check 24's over-author half, a project applied over syntek-author is
#                  coexist-test.sh's. Check 22 proves only that the
#                  pointer is printed last. Check 23 stops Copier where its Errno 39
#                  clean-up crash stops it (after the render and the diff, before restore),
#                  but by a failing task, not the crash itself, and it runs the README's
#                  recovery only as far as the hand fix and the discard. It stands .agents up
#                  again with git reset --hard, never with syntek-author's update. It proves
#                  the committed link only: a git-ignored link, which git clean would delete
#                  once held, is the vendored script's own --self-test's case (run-all.sh,
#                  CI), not a real update's. Check 16 keeps every prior byte only because its
#                  existing MCP file already declares the family's servers: a copy over one
#                  that lacks them gains them, by design (D81), which this check does not
#                  exercise. Check 24's crossing assertions read only the release its
#                  scratch repository crosses, so they say nothing until VERSION reads 0.6.0,
#                  check 26's say nothing until it reads 0.7.0, and check 27's say nothing
#                  until it reads 0.9.0. Check 27 reads the report's words, not the refusal it
#                  describes: the resolver's own --self-test and shipped-seeds.sh check 28
#                  prove that. Check 25 proves that an
#                  update leaves lessons alone, not that media-teach places them right:
#                  skill-conformance.sh check 22 holds its words, and a reviewer its steps.
#
# SELF-TEST. --self-test runs the whole flow against the fixture media template of _common.sh,
#            as an author-nonfiction project, so the platform taken away is podcast and the
#            fixture show register and saved feed are written; proves the result clean, then
#            mutates the result once per check and asserts exactly one finding each — the
#            register deleted by the removal among them. The fixture has no release history,
#            so the state of checks 24–27 is seeded clean, then mutated the same way.
#
# Requirements: bash 4.3+, git, rsync, uvx (or COPIER_CMD), python3 3.14 or later (_common.sh's
#               pin: the family scripts every copy and update run need it). Network on the first
#               uvx run only.
#
# Usage: update-test.sh [--root DIR] [--author DIR] [--brand-kind K[,K…]] [--quiet] [--self-test]
#                       [--help]
#        --brand-kind defaults to business,author-fiction,author-nonfiction.
#
# Exit codes:  0 = every promise held, for every brand kind tested
#              1 = finding(s), or the self-test no longer separates
#              2 = script error (bad arguments, missing tools, a template with nothing to update)

set -euo pipefail
SCRIPT_NAME="update-test.sh"
# shellcheck source=_common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_common.sh"

KINDS="$SM_KINDS"
SELF_TEST=false
AUTHOR_ARG=""

usage() {
  cat <<'EOF'
update-test.sh — Prove `copier update` keeps the author's work and delivers the template's

Usage: update-test.sh [--root DIR] [--author DIR] [--brand-kind K[,K…]] [--quiet] [--self-test] [--help]

  --root DIR         The template repository (default: this repository)
  --author DIR       The syntek-author repository, for check 24's over-author half
                     (default: $SYNTEK_AUTHOR_DIR, else ../syntek-author; none: a named SKIP)
  --brand-kind LIST  Which kinds to test (default: business,author-fiction,author-nonfiction)
  --quiet            Print findings only
  --self-test        Prove the checks still fire against the fixture template
  --help             Show this message

Exit codes: 0 = every promise held  1 = finding(s), or the self-test no longer separates
            2 = script error
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)       [[ $# -gt 1 ]] || die "--root needs a value"; SM_ROOT="$(cd "$2" && pwd)" || die "no such directory: $2"; shift 2 ;;
    --brand-kind) [[ $# -gt 1 ]] || die "--brand-kind needs a value"; KINDS="${2//,/ }"; shift 2 ;;
    --author)     [[ $# -gt 1 ]] || die "--author needs a value"; AUTHOR_ARG="$2"; shift 2 ;;
    --quiet|-q)   QUIET=true; shift ;;
    --self-test)  SELF_TEST=true; shift ;;
    --help|-h)    usage; exit 0 ;;
    *)            die "unknown argument: $1" ;;
  esac
done

MEMORY_MARK="Update-test entry"
TOKENS_MARK="/* update-test: the author's own token edit */"
SHARED_MARK="<!-- update-test: the author's own line in a shared file -->"
TEMPLATE_MARK="<!-- update-test: a template change -->"
TOKENS=brand/src/design-system/tokens.css
PUBLISH_LOG=publishing/src/publish-log.md
OWN_PIECE=scripts/src/pieces/101-update-test-piece/brief.md
DELETED_SHARED=.claude/skills/CLAUDE.md
EDITED_SHARED=CONTEXT.md

# State the checks read. --self-test mutates it.
KIND=""; PROJ=""; W=""; COPY_STATUS=0; UPDATE_STATUS=0; OWN_SUM=""; TARGET_REL=""
UPDATE_LOG=""; SWITCH_STATUS=0; SWITCH_LOG=""; SWITCH_DIRTY=""; SWITCH_RECORDED=""
AGAIN_STATUS=0; AGAIN_DIRTY=""; REMOVE_STATUS=0; REMOVE_PLATFORM=""; REMOVED=""; REMOVE_CONFLICTS=""
REMOVE_WANT=""
DELETED=()
declare -A FIXTURE_SUMS=() AGENT_EXPECTED=() AGENT_COPY_ROOT=() AGENT_COPY_STATUS=() AGENT_COPY_SUMS=() AGENT_COPY_ARGS=()
# D76's migration flow (checks 17–19).
MIG_PROJ=""; MIG_STATUS=0; MIG_LOG=""; MIG_MCP_SUM=""; MIG_AGAIN_OUT=""; MIG_AGAIN_DIFF=""
MIG_UPD_AGAIN_STATUS=0; MIG_UPD_AGAIN_DIRTY=""; MIG_UPD_AGAIN_RAN=false
MIG_GH_OUT=""   # the script run by hand over a gh: _src_path with no .claude/mcp_config.json (R1, R2)
declare -A MIG_SHAPE_STATUS=() MIG_SHAPE_DIFF=() MIG_SHAPE_SAID=()
MIG_SHAPES="realdir otherlink missing textfile"
# D76's outside-link pair (checks 20–21).
OUT_PROJ=""; OUT_DIR=""; OUT_LOG=""; OUT_STATUS=0; OUT_TARGET=""; OUT_AFTER_TARGET=""
OUT_SUMS_BEFORE=""; OUT_SUMS_AFTER=""; OUT_HELD_LEFT=false; OUT_DIRTY=""
STRAND_LOG=""; STRAND_STATUS=0; STRAND_HELD=false; STRAND_FIXED_DIRTY=""; STRAND_FIXED_TARGET=""
# A stop after the render, the hand fix run step by step, its control, and a held link committed
# beside .agents (check 23).
CRASH_LOG=""; CRASH_STATUS=0; CRASH_HELD=false; CRASH_LEFT=""; CRASH_FIXED=""; CRASH_STANDING=""; CRASH_STANDING_FIXED=""
CRASH_FIXED_DIRTY=""; CRASH_FIXED_TARGET=""; CRASH_SUMS_BEFORE=""; CRASH_SUMS_AFTER=""
CRASH_CONTROL_WROTE=false; CRASH_FOUND_HELD=false; CRASH_FOUND_MOVED=""
# An update from the newest earlier release (check 24): the scratch template repository, its two
# tags, why it could not be built, the syntek-author snapshot, and per variant (standalone,
# over-author) what the copy and the updates did.
REL_REPO=""; REL_TAG=""; REL_TO=""; REL_WHY=""; REL_AUTHOR=""; REL_VARIANTS=""
declare -A REL_COPY=() REL_UPD=() REL_LOG=() REL_CONF=() REL_CLIENTS=() REL_STORE=() REL_WANT=()
declare -A REL_NEW=() REL_MISS=() REL_TOUCHED=() REL_AGAIN=() REL_DIRTY=() REL_WANT_CLIENTS=()
# Since 0.6.0 (D81, D84), where the update crosses v0.6.0: what the update script left undone
# under how-to/ and in the settings file, one problem per line.
declare -A REL_HOWTO=() REL_SETTINGS=()
# Since 0.6.0 (D84), where the update crosses v0.6.0: what the two updates' output got wrong about
# the crossing report and the update report, one problem per line.
declare -A REL_REPORT=()
REL_CROSS=false
# Since 0.7.0 (D86): what the two updates did under learning/ (check 25) and, where the update
# crosses v0.7.0, what they got wrong about the v0.7.0 report and the footage folder (check 26),
# one problem per line.
declare -A REL_LEARN=() REL_REPORT7=()
REL_CROSS7=false
# Since 0.9.0 (D89), where the update crosses v0.9.0: what the two updates got wrong about the
# v0.9.0 report, the delivered data-root map and the footage folder (check 27), one problem per line.
declare -A REL_REPORT9=()
REL_CROSS9=false
# Invented topics, written at run time (check 25): one marked as media's, one unmarked with a
# progress file only beside its mission, and one in media's folder left from a removed sibling.
REL_LESSONS="learning/tide-tables/MISSION.md learning/tide-tables/PROGRESS.md learning/knots/MISSION.md learning/knots/PROGRESS.md learning/syntek-media/ferry-sound/MISSION.md"
# The clip check 26 plants in the footage folder's mirror (text bytes, never a real clip).
REL_CLIP="production/src/footage/raw/F0001-harbour-wall.mov"
REL_STORAGE="production/src/footage/external.toml"
# A line only media's _message_after_update holds (D81): syntek-author's own names
# refs/syntek-author/, so an over-author log cannot stand in for it.
REL_MSG_MARK="Its records live in .git under refs/syntek-media/"
REL_GUARD=".claude/hooks/how-to-read-only.sh"

# The author's own files in the folder the podcast platform gates (DESIGN.md D59, Section 6.17):
# a show register and the feed as last published. Invented (Harbour Lane Studio, example.com),
# written at run time, never in the repository.
FEED_DIR=publishing/src/podcast
FEED_FIXTURES="$FEED_DIR/harbour-lane-talks.toml $FEED_DIR/harbour-lane-talks.feed.xml"

write_feed_fixtures() { # $1 = project — writes both fixtures and records their hashes
  local f
  mkdir -p "$1/$FEED_DIR"
  cat > "$1/$FEED_DIR/harbour-lane-talks.toml" <<'TOML'
# Show register: harbour-lane-talks (update-test fixture; the author's own file).
[show]
show = "harbour-lane-talks"
title = "Harbour Lane Talks"
author = "Harbour Lane Studio"
feed_url = "https://example.com/podcast/harbour-lane-talks.xml"
podcast_guid = "00000000-0000-5000-8000-000000000000"

[[episode]]
piece = "101-update-test-piece"
guid = "00000000-0000-5000-8000-000000000001"
title = "The tide decides"
status = "published"
TOML
  cat > "$1/$FEED_DIR/harbour-lane-talks.feed.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd" xmlns:podcast="https://podcastindex.org/namespace/1.0">
  <channel>
    <title>Harbour Lane Talks</title>
    <podcast:guid>00000000-0000-5000-8000-000000000000</podcast:guid>
    <item>
      <title>The tide decides</title>
      <guid isPermaLink="false">00000000-0000-5000-8000-000000000001</guid>
    </item>
  </channel>
</rss>
XML
  FIXTURE_SUMS=()
  for f in $FEED_FIXTURES; do FIXTURE_SUMS["$f"]="$(sha1sum < "$1/$f")"; done
}

# The files a tree list holds under one value's catalogue paths, the feed fixtures excepted, in
# the list's (sorted) order.
files_under_catalogue() { # $1 = tree list file, $2 = gate atom
  local kind path
  local -a pats=()
  while read -r kind path; do
    [[ -n "$path" ]] || continue
    if [[ "$kind" == d ]]; then pats+=("$path/"); else pats+=("$path"); fi
  done < <(catalogue_paths "$2")
  awk -v fx=" $FEED_FIXTURES " -v pats="${pats[*]}" '
    BEGIN { n = split(pats, p, " ") }
    index(fx, " " $0 " ") { next }
    { for (i = 1; i <= n; i++) if ((substr(p[i], length(p[i])) == "/" && index($0, p[i]) == 1) || $0 == p[i]) { print; next } }
  ' "$1"
}

other_kind() { # the kind a BRAND_KIND change is attempted to
  case "$1" in business) echo author-fiction ;; author-fiction) echo author-nonfiction ;; *) echo business ;; esac
}

run_flow() { # $1 = template repo, $2 = BRAND_KIND, $3 = work dir — fills the state
  local src="$1" tpl="$3/tpl" e log="$3/flow.log" clone="$3/proj-switch" before
  KIND="$2"; W="$3"; PROJ="$3/proj"; COPY_STATUS=0; UPDATE_STATUS=0; DELETED=()
  UPDATE_LOG="$3/update.log"; SWITCH_STATUS=0; SWITCH_LOG="$3/switch.log"; SWITCH_DIRTY=""; SWITCH_RECORDED=""
  AGAIN_STATUS=0; AGAIN_DIRTY=""; REMOVE_STATUS=0; REMOVE_PLATFORM=""; REMOVED=""; REMOVE_CONFLICTS=""
  REMOVE_WANT=""; FIXTURE_SUMS=(); AGENT_EXPECTED=(); AGENT_COPY_ROOT=(); AGENT_COPY_STATUS=(); AGENT_COPY_SUMS=(); AGENT_COPY_ARGS=()
  MIG_PROJ=""; MIG_STATUS=0; MIG_LOG=""; MIG_MCP_SUM=""; MIG_AGAIN_OUT=""; MIG_AGAIN_DIFF=""
  MIG_UPD_AGAIN_STATUS=0; MIG_UPD_AGAIN_DIRTY=""; MIG_UPD_AGAIN_RAN=false; MIG_GH_OUT=""
  MIG_SHAPE_STATUS=(); MIG_SHAPE_DIFF=(); MIG_SHAPE_SAID=()
  OUT_PROJ=""; OUT_DIR=""; OUT_LOG=""; OUT_STATUS=0; OUT_TARGET=""; OUT_AFTER_TARGET=""
  OUT_SUMS_BEFORE=""; OUT_SUMS_AFTER=""; OUT_HELD_LEFT=false; OUT_DIRTY=""
  STRAND_LOG=""; STRAND_STATUS=0; STRAND_HELD=false; STRAND_FIXED_DIRTY=""; STRAND_FIXED_TARGET=""
  CRASH_LOG=""; CRASH_STATUS=0; CRASH_HELD=false; CRASH_LEFT=""; CRASH_FIXED=""; CRASH_STANDING=""; CRASH_STANDING_FIXED=""
  CRASH_FIXED_DIRTY=""; CRASH_FIXED_TARGET=""; CRASH_SUMS_BEFORE=""; CRASH_SUMS_AFTER=""
  CRASH_CONTROL_WROTE=false; CRASH_FOUND_HELD=false; CRASH_FOUND_MOVED=""
  : > "$UPDATE_LOG"; : > "$SWITCH_LOG"
  sm_snapshot "$src" "$tpl" >>"$log" 2>&1 || die "could not snapshot $src"

  sm_render "$tpl" "$PROJ" "$KIND" >>"$log" 2>&1 || COPY_STATUS=$?
  [[ "$COPY_STATUS" -eq 0 ]] || return 0
  [[ -d "$PROJ/.git" ]] || sm_git "$PROJ" init -q
  sm_commit_all "$PROJ" 'generated'

  # D73, D76: fresh copies preserve a real .agents folder, a real .agents/skills folder, a link
  # to another folder in the project, and the 0.4.1 link to .claude.
  local shape target path digest
  local -a copy_args
  for shape in directory skills-dir skills-link link legacy; do
    target="$W/agent-copy-$shape"; AGENT_COPY_ROOT["$shape"]="$target"
    mkdir -p "$target/.claude" "$target/.codex"
    for path in AGENTS.md GEMINI.md .codex/config.toml .codex/CONTEXT.md .codex/CLAUDE.md .claude/mcp_config.json; do
      # The 0.4.1 shape has no .claude/mcp_config.json of its own here, so a write through the
      # link (.agents/mcp_config.json landing in .claude/) is visible as a new file.
      [[ "$shape" == legacy && "$path" == .claude/mcp_config.json ]] && continue
      printf '# Existing author configuration: preserve it.\n' > "$target/$path"
      # D81: the copy's baseline task offers the family's servers to an existing MCP file of a
      # recorded client; this one declares both already, so the offer changes no byte.
      if [[ "$path" == .codex/config.toml ]]; then
        for e in $SM_REFRESH_MCP_SERVERS; do printf '\n[mcp_servers.%s]\ncommand = "owner-own"\n' "$e" >> "$target/$path"; done
      fi
    done
    case "$shape" in
      directory) mkdir "$target/.agents"; printf 'Owner skill tree.\n' > "$target/.agents/keep.md" ;;
      skills-dir) mkdir -p "$target/.agents/skills/own"; printf 'Owner skill.\n' > "$target/.agents/skills/own/SKILL.md" ;;
      skills-link) mkdir -p "$target/.owner-skills/own" "$target/.agents"
                   printf 'Owner skill.\n' > "$target/.owner-skills/own/SKILL.md"
                   ln -s ../.owner-skills "$target/.agents/skills" ;;
      link) mkdir "$target/.owner-agents"; printf 'Owner skill tree.\n' > "$target/.owner-agents/keep.md"
            ln -s .owner-agents "$target/.agents" ;;
      legacy) mkdir -p "$target/.claude/skills"; ln -s .claude "$target/.agents" ;;
    esac
    while IFS=$'\t' read -r path digest; do
      AGENT_COPY_SUMS["$shape:$path"]="$digest"
    done < <(hash_tree "$target")
    AGENT_COPY_STATUS["$shape"]=0
    # D76's documented pre-copy check: Copier writes through an .agents link and cannot skip
    # a link landing on a real folder.
    mapfile -t copy_args < <(sm_agents_copy_args "$target")
    AGENT_COPY_ARGS["$shape"]="${copy_args[*]}"
    sm_render "$tpl" "$target" "$KIND" "${copy_args[@]}" >"$W/agent-copy-$shape.log" 2>&1 || AGENT_COPY_STATUS["$shape"]=$?
    [[ -d "$target/.git" ]] || sm_git "$target" init -q
    sm_commit_all "$target" 'existing agent configuration'
  done

  # The author at work.
  printf -- '- **01/01/2027** — **%s.** An author decision that must survive every update.\n' "$MEMORY_MARK" >> "$PROJ/.claude/MEMORY.md"
  printf '\n%s\n' "$TOKENS_MARK" >> "$PROJ/$TOKENS"
  for e in $SM_EXAMPLES; do
    [[ -e "$PROJ/$e" ]] && { rm -rf "${PROJ:?}/$e"; DELETED+=("$e"); }
  done
  rm -f "$PROJ/$PUBLISH_LOG"
  mkdir -p "$(dirname "$PROJ/$OWN_PIECE")"
  printf -- '---\npiece: 101-update-test-piece\nstatus: briefed\n---\n\n# Written by the author\n\nA brief no update may touch.\n' > "$PROJ/$OWN_PIECE"
  OWN_SUM="$(sha1sum < "$PROJ/$OWN_PIECE")"
  rm -f "$PROJ/$DELETED_SHARED"
  printf '\n%s\n' "$SHARED_MARK" >> "$PROJ/$EDITED_SHARED"
  # D73: every new shared path keeps an edit or stays deleted, including a dangling alias.
  for e in AGENTS.md GEMINI.md .agents/skills .agents/mcp_config.json .codex/config.toml .codex/CONTEXT.md .codex/CLAUDE.md .claude/mcp_config.json; do
    case "$e" in
      GEMINI.md|.codex/CONTEXT.md|.agents/mcp_config.json|.claude/mcp_config.json) rm -f "$PROJ/$e" ;;
      .agents/skills) rm -f "$PROJ/$e"; ln -s ../author-agent-tree "$PROJ/$e" ;;
      *) printf '\n# Author setting: preserve this file.\n' >> "$PROJ/$e" ;;
    esac
    AGENT_EXPECTED["$e"]="$(path_fingerprint "$PROJ/$e")"
  done
  sm_commit_all "$PROJ" 'the author at work'

  # The template moves on: a template-owned skill every kind ships, or the layout rule.
  TARGET_REL=".claude/skills/run-media-workflow/SKILL.md"
  [[ -f "$tpl/template/$TARGET_REL" ]] || TARGET_REL=".claude/rules/syntek-media/01-layout-and-routing.md"
  [[ -f "$tpl/template/$TARGET_REL" ]] || die "the template has neither run-media-workflow/SKILL.md nor the layout rule — nothing template-owned to update"
  printf '\n%s\n' "$TEMPLATE_MARK" >> "$tpl/template/$TARGET_REL"
  sm_commit_all "$tpl" 'a template change'
  for shape in "${!AGENT_COPY_ROOT[@]}"; do
    [[ "${AGENT_COPY_STATUS[$shape]}" -eq 0 ]] || continue
    sm_update "${AGENT_COPY_ROOT[$shape]}" >>"$W/agent-copy-$shape.log" 2>&1 || AGENT_COPY_STATUS["$shape"]=$?
  done

  sm_update "$PROJ" >"$UPDATE_LOG" 2>&1 || UPDATE_STATUS=$?
  cat "$UPDATE_LOG" >>"$log"
  sm_commit_all "$PROJ" 'updated'

  # Again, with nothing changed.
  sm_update "$PROJ" >>"$log" 2>&1 || AGAIN_STATUS=$?
  AGAIN_DIRTY="$(git -C "$PROJ" status --porcelain 2>/dev/null)"
  sm_commit_all "$PROJ" 'updated again'

  # A changed BRAND_KIND, tried in a clone so the other checks judge the real update alone. The
  # clone starts clean and committed, so a refusal can only come from the template.
  git clone -q "$PROJ" "$clone" >>"$log" 2>&1 || die "could not clone $PROJ"
  sm_update "$clone" --data "BRAND_KIND=$(other_kind "$KIND")" >"$SWITCH_LOG" 2>&1 || SWITCH_STATUS=$?
  cat "$SWITCH_LOG" >>"$log"
  SWITCH_DIRTY="$(git -C "$clone" status --porcelain 2>/dev/null)"
  SWITCH_RECORDED="$(answer_value BRAND_KIND "$clone/$SM_ANSWERS_FILE")"

  # One platform taken away (D16): the files it generated go, nothing else does — the author's
  # show register and saved feed in the podcast folder included (D59).
  REMOVE_PLATFORM="$(removable_value PLATFORMS "$PROJ/$SM_ANSWERS_FILE" "$tpl/copier.yml")"
  if [[ -n "$REMOVE_PLATFORM" ]]; then
    if [[ "$REMOVE_PLATFORM" == podcast ]]; then
      write_feed_fixtures "$PROJ"
      sm_commit_all "$PROJ" "the author's show register and saved feed"
    fi
    before="$(mktemp)"; tree_files "$PROJ" > "$before"
    REMOVE_WANT="$(files_under_catalogue "$before" "p:$REMOVE_PLATFORM" | paste -sd' ' -)"
    sm_update "$PROJ" --data "PLATFORMS=$(list_without PLATFORMS "$PROJ/$SM_ANSWERS_FILE" "$REMOVE_PLATFORM")" >"$3/remove.log" 2>&1 || REMOVE_STATUS=$?
    cat "$3/remove.log" >>"$log"
    REMOVED="$(tree_files "$PROJ" | LC_ALL=C comm -23 "$before" - | awk -v fx=" $FEED_FIXTURES " '!index(fx, " " $0 " ")' | paste -sd' ' -)"
    REMOVE_CONFLICTS="$(conflicts_in "$PROJ" | paste -sd' ' -)"
    rm -f "$before"
    sm_commit_all "$PROJ" 'a platform taken away'
  fi
  run_migration_flow "$tpl" "$3"
  return 0
}

# D76: the first migration, across a real version gate. The snapshot is tagged v0.4.1, then an
# empty commit v0.4.2, so the update crosses the migration's version and nothing else changes;
# each old project is copied at v0.4.1 and shaped by hand as 0.4.1 left it (or as the author
# changed it), committed, and updated to v0.4.2.
mig_project() { # $1 = template, $2 = dest, $3 = shape — copy at v0.4.1, reshape, commit
  local d="$2"
  SM_VCS_REF=v0.4.1 sm_render "$1" "$d" "$KIND" >>"$W/mig.log" 2>&1 || return 1
  [[ -d "$d/.git" ]] || sm_git "$d" init -q
  rm -rf "${d:?}/.agents"
  case "$3" in
    legacy)    ln -s .claude "$d/.agents"
               printf '{"mcpServers": {"author-server": {}}}\n' > "$d/.claude/mcp_config.json" ;;
    realdir)   mkdir "$d/.agents"; printf 'Owner skill tree.\n' > "$d/.agents/keep.md"
               printf '{"mcpServers": {}}\n' > "$d/.claude/mcp_config.json" ;;
    otherlink) mkdir "$d/.owner-agents"; printf 'Owner skill tree.\n' > "$d/.owner-agents/keep.md"
               ln -s .owner-agents "$d/.agents"; printf '{"mcpServers": {}}\n' > "$d/.claude/mcp_config.json" ;;
    missing)   printf '{"mcpServers": {}}\n' > "$d/.claude/mcp_config.json" ;;
    textfile)  printf '.claude' > "$d/.agents"; printf '{"mcpServers": {}}\n' > "$d/.claude/mcp_config.json" ;;
    # A link to the author's own agent tree beside the project, outside it (checks 20–21).
    outside)   ln -s "../${OUT_DIR##*/}" "$d/.agents"; printf '{"mcpServers": {}}\n' > "$d/.claude/mcp_config.json" ;;
  esac
  sm_commit_all "$d" "the 0.4.1 shape: $3"
}

run_migration_flow() { # $1 = template snapshot, $2 = work dir
  local tpl="$1" shape d before after script
  script="$tpl/$SM_D76_MIGRATION"
  sm_git "$tpl" tag -f v0.4.1 >/dev/null
  sm_git "$tpl" commit -q --allow-empty -m 'D76 release' && sm_git "$tpl" tag -f "$SM_D76_VERSION" >/dev/null
  MIG_PROJ="$2/mig-legacy"; MIG_LOG="$2/mig-update.log"; : > "$MIG_LOG"
  if ! mig_project "$tpl" "$MIG_PROJ" legacy; then MIG_STATUS=99; return 0; fi
  MIG_MCP_SUM="$(sha1sum < "$MIG_PROJ/.claude/mcp_config.json")"
  SM_VCS_REF="$SM_D76_VERSION" sm_update "$MIG_PROJ" >"$MIG_LOG" 2>&1 || MIG_STATUS=$?
  sm_commit_all "$MIG_PROJ" 'updated to v0.4.2'
  # 18: the script again, then the update again.
  before="$(hash_tree "$MIG_PROJ")"
  MIG_AGAIN_OUT="$(cd "$MIG_PROJ" && python3 -I "$script" 2>&1 || true)"
  after="$(hash_tree "$MIG_PROJ")"
  MIG_AGAIN_DIFF="$(diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") | grep -c '^[<>]' || true)"
  SM_VCS_REF="$SM_D76_VERSION" sm_update "$MIG_PROJ" >"$2/mig-again.log" 2>&1 || MIG_UPD_AGAIN_STATUS=$?
  grep -qF 'v0.4.2-agents-folder.py' "$2/mig-again.log" && MIG_UPD_AGAIN_RAN=true
  MIG_UPD_AGAIN_DIRTY="$(git -C "$MIG_PROJ" status --porcelain 2>/dev/null)"
  # 17 (R1, R2): the script by hand where _src_path is Copier's gh: shorthand and there is no
  # .claude/mcp_config.json to move.
  d="$2/mig-gh"; rm -rf "$d"; mkdir -p "$d/.claude/skills"
  printf '_src_path: gh:Syntek-Dev/syntek-media\n' > "$d/$SM_ANSWERS_FILE"
  ln -s .claude "$d/.agents"
  sm_git "$d" init -q
  MIG_GH_OUT="$(cd "$d" && python3 -I "$script" 2>&1 || true)"
  # 19: every other shape, through a real update.
  for shape in $MIG_SHAPES; do
    d="$2/mig-$shape"; MIG_SHAPE_STATUS["$shape"]=0
    if ! mig_project "$tpl" "$d" "$shape"; then MIG_SHAPE_STATUS["$shape"]=99; continue; fi
    before="$(hash_tree "$d" | grep -v "^$SM_ANSWERS_FILE"$'\t')"
    SM_VCS_REF="$SM_D76_VERSION" sm_update "$d" >"$2/mig-$shape.log" 2>&1 || MIG_SHAPE_STATUS["$shape"]=$?
    after="$(hash_tree "$d" | grep -v "^$SM_ANSWERS_FILE"$'\t')"
    MIG_SHAPE_DIFF["$shape"]="$(diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") | { grep '^[<>]' || true; } | cut -c3- | cut -f1 | LC_ALL=C sort -u | paste -sd' ' -)"
    MIG_SHAPE_SAID["$shape"]="$(grep -cF 'nothing changed' "$2/mig-$shape.log" || true)"
  done
  run_outside_flow "$tpl" "$2"
  run_crash_flow "$tpl" "$2"
}

# D76, D11's second exception: an .agents link to a folder outside the project. The outside
# folder sits beside the project in the work dir, holds an author's file, and is hashed before
# and after every run, so a write through the link is seen.
run_outside_flow() { # $1 = template snapshot (tagged v0.4.1 and v0.4.2), $2 = work dir
  local tpl="$1" clone="$2/mig-outside-stranded"
  OUT_PROJ="$2/mig-outside"; OUT_DIR="$2/outside-agents"; OUT_LOG="$2/mig-outside.log"; : > "$OUT_LOG"
  STRAND_LOG="$2/mig-outside-stranded.log"; : > "$STRAND_LOG"
  rm -rf "$OUT_DIR"; mkdir -p "$OUT_DIR"
  printf "The author's own agent tree, outside the project.\n" > "$OUT_DIR/note.md"
  OUT_SUMS_BEFORE="$(hash_tree "$OUT_DIR")"
  if ! mig_project "$tpl" "$OUT_PROJ" outside; then OUT_STATUS=99; return 0; fi
  OUT_TARGET="$(readlink "$OUT_PROJ/.agents")"
  # 20: the update across v0.4.2.
  SM_VCS_REF="$SM_D76_VERSION" sm_update "$OUT_PROJ" >"$OUT_LOG" 2>&1 || OUT_STATUS=$?
  OUT_AFTER_TARGET="$(readlink "$OUT_PROJ/.agents" 2>/dev/null || printf 'not a link')"
  [[ -L "$OUT_PROJ/$SM_OUTSIDE_HELD" || -e "$OUT_PROJ/$SM_OUTSIDE_HELD" ]] && OUT_HELD_LEFT=true
  OUT_DIRTY="$(git -C "$OUT_PROJ" status --porcelain -- .agents "$SM_OUTSIDE_HELD" 2>/dev/null | paste -sd' ' -)"
  sm_commit_all "$OUT_PROJ" 'updated to v0.4.2'
  # 21: an update that stops between the stages, in a clone, then the printed fix.
  git clone -q "$OUT_PROJ" "$clone" >>"$W/mig.log" 2>&1 || { STRAND_STATUS=99; return 0; }
  SM_VCS_REF="$SM_D76_VERSION" sm_update "$clone" --data "BRAND_KIND=$(other_kind "$KIND")" >"$STRAND_LOG" 2>&1 || STRAND_STATUS=$?
  [[ -L "$clone/$SM_OUTSIDE_HELD" && ! -L "$clone/.agents" && ! -e "$clone/.agents" ]] && STRAND_HELD=true
  if $STRAND_HELD; then (cd "$clone" && $SM_OUTSIDE_FIX) >>"$STRAND_LOG" 2>&1 || true; fi
  STRAND_FIXED_DIRTY="$(git -C "$clone" status --porcelain 2>/dev/null | paste -sd' ' -)"
  STRAND_FIXED_TARGET="$(readlink "$clone/.agents" 2>/dev/null || printf 'not a link')"
  OUT_SUMS_AFTER="$(hash_tree "$OUT_DIR")"
}

# 23: a stop AFTER the render. A failing after-stage entry, declared above restore, stands in for
# Copier's clean-up crash (Errno 39): Copier has rendered and applied its diff, and stops before
# restore runs (a task that exits non-zero ends the update; after-stage entries run in declared
# order). The entry is committed only in a clone of the snapshot, tagged SM_CRASH_VERSION, so no
# other flow sees it; the real copier.yml never carries it, and shipped-seeds.sh reads the real
# one. Copier never puts media's .agents back: /.agents is in _skip_if_exists (D11), and Copier
# 9.12.0 and later leave every file the diff touches that matches _skip_if_exists out of the
# diff they apply (git apply --exclude; 9.19.1 _main.py:1552-1586). So the stop leaves .agents
# absent, and the hand fix runs there. .agents stands again after a discard (git reset --hard
# restores the committed link and keeps the untracked held link) or beside syntek-author, whose
# update puts it back; that state is made with git reset --hard on two copies of the stopped
# project: the hand fix runs on one, and the control, the bare mv run first, on the other. Each
# project is a clone of OUT_PROJ (its outside link committed, at v0.4.2) in a folder of its own
# beside its own copy of the outside folder, so its relative .agents link leaves the project to
# that copy and check 20's folder is never touched.
run_crash_flow() { # $1 = template snapshot (tagged v0.4.1 and v0.4.2), $2 = work dir
  local tpl="$1" ctpl="$2/tpl-crash" o="${OUT_DIR##*/}" d="$2/crash" s="$2/crash-standing"
  local c="$2/crash-control" f="$2/crash-found" q="'" moved="" sums copy
  CRASH_LOG="$2/crash.log"; : > "$CRASH_LOG"
  if [[ "$OUT_STATUS" -ne 0 || ! -d "$OUT_PROJ/.git" ]]; then CRASH_STATUS=99; return 0; fi
  git clone -q "$tpl" "$ctpl" >>"$W/mig.log" 2>&1 || { CRASH_STATUS=99; return 0; }
  awk -v q="$q" '/agents-outside-link\.py" restore/ && !done {
      print "  - command: \"false\""; print "    when: \"<% _stage == " q "after" q " %>\""; done = 1 }
    { print }' "$ctpl/copier.yml" > "$2/copier.yml.crash" && mv "$2/copier.yml.crash" "$ctpl/copier.yml"
  grep -qxF '  - command: "false"' "$ctpl/copier.yml" || { CRASH_STATUS=99; return 0; }
  sm_commit_all "$ctpl" 'a stop after the render (update-test.sh check 23 only)'
  sm_git "$ctpl" tag -f "$SM_CRASH_VERSION" >/dev/null
  # The stopped update. Copier takes an update's source only from the answers file, so the
  # clone's _src_path is pointed at the scratch release (a harness device; nothing else moves).
  mkdir -p "$d"; cp -a "$OUT_DIR" "$d/$o"
  git clone -q "$OUT_PROJ" "$d/proj" >>"$W/mig.log" 2>&1 || { CRASH_STATUS=99; return 0; }
  awk -v src="$ctpl" '/^_src_path:/ { print "_src_path: " src; next } { print }' "$d/proj/$SM_ANSWERS_FILE" > "$d/answers" \
    && mv "$d/answers" "$d/proj/$SM_ANSWERS_FILE"
  sm_commit_all "$d/proj" 'the scratch release as the source'
  CRASH_SUMS_BEFORE="$(hash_tree "$d/$o")"
  SM_VCS_REF="$SM_CRASH_VERSION" sm_update "$d/proj" >"$CRASH_LOG" 2>&1 || CRASH_STATUS=$?
  [[ -L "$d/proj/$SM_OUTSIDE_HELD" && "$(readlink "$d/proj/$SM_OUTSIDE_HELD")" == "$OUT_TARGET" ]] && CRASH_HELD=true
  CRASH_LEFT="$(stands_at "$d/proj/.agents")"
  if $CRASH_HELD && [[ "$CRASH_LEFT" == absent ]]; then
    # The same stop with .agents standing again, as git reset --hard leaves it, twice: once for
    # the hand fix, once for the control, the bare mv run first.
    for copy in "$s" "$c"; do
      mkdir -p "$copy"; cp -a "$OUT_DIR" "$copy/$o"; cp -a "$d/proj" "$copy/proj"
      git -C "$copy/proj" reset -q --hard >>"$CRASH_LOG" 2>&1 || true
    done
    CRASH_STANDING="$(stands_at "$s/proj/.agents")"
    (cd "$c/proj" && $SM_OUTSIDE_FIX) >>"$CRASH_LOG" 2>&1 || true
    [[ -L "$c/$o/$SM_OUTSIDE_HELD" ]] && CRASH_CONTROL_WROTE=true
    CRASH_STANDING_FIXED="$(hand_fix "$s/proj")"
    [[ "$(hash_tree "$s/$o")" == "$CRASH_SUMS_BEFORE" ]] || CRASH_STANDING_FIXED+=" (wrote outside)"
    # The stopped project as Copier left it: the hand fix, then the discard (the dry run first).
    CRASH_FIXED="$(hand_fix "$d/proj")"
    (cd "$d/proj" && git clean -n -d && git reset --hard && git clean -fd) >>"$CRASH_LOG" 2>&1 || true
  fi
  CRASH_FIXED_DIRTY="$(git -C "$d/proj" status --porcelain 2>/dev/null | paste -sd' ' -)"
  CRASH_FIXED_TARGET="$(readlink "$d/proj/.agents" 2>/dev/null || printf 'not a link')"
  CRASH_SUMS_AFTER="$(hash_tree "$d/$o")"
  # found_held(): a held link committed beside an identical .agents. The next update must move
  # nothing, say so, and ask for the held link's removal; Copier then refuses the outside link.
  mkdir -p "$f"; cp -a "$OUT_DIR" "$f/$o"
  git clone -q "$OUT_PROJ" "$f/proj" >>"$W/mig.log" 2>&1 || return 0
  ln -s "$OUT_TARGET" "$f/proj/$SM_OUTSIDE_HELD"
  sm_commit_all "$f/proj" 'a held link committed beside .agents'
  sums="$(hash_tree "$f/$o")"
  SM_VCS_REF="$SM_D76_VERSION" sm_update "$f/proj" >"$2/crash-found.log" 2>&1 || true
  grep -F 'agents-outside-link: found' "$2/crash-found.log" 2>/dev/null | grep -qF "rm $SM_OUTSIDE_HELD" && CRASH_FOUND_HELD=true
  [[ "$(readlink "$f/proj/.agents" 2>/dev/null)" == "$OUT_TARGET" ]] || moved+=" .agents"
  [[ "$(readlink "$f/proj/$SM_OUTSIDE_HELD" 2>/dev/null)" == "$OUT_TARGET" ]] || moved+=" $SM_OUTSIDE_HELD"
  [[ "$(hash_tree "$f/$o")" == "$sums" ]] || moved+=" the outside folder"
  CRASH_FOUND_MOVED="${moved# }"
}

# What stands at a path, as the vendored script words it: absent, a link to <target>, a folder
# or a file.
stands_at() { # $1 = path
  if [[ -L "$1" ]]; then printf 'a link to %s' "$(readlink "$1")"
  elif [[ -d "$1" ]]; then printf 'a folder'
  elif [[ -e "$1" ]]; then printf 'a file'
  else printf 'absent'; fi
}

# The hand fix, step by step, as the hold stage prints it and README.md 'Migrations' gives it:
# 1. ls -ld .agents .agents.syntek-held, and where it shows no held link, stop and change
# nothing; 2. a link at .agents removed alone (rm .agents), a folder or a file moved aside
# (mv .agents .agents.from-update); 3. once ls -ld .agents finds nothing,
# mv .agents.syntek-held .agents. Prints what then stands at .agents, and whether a held link
# is left.
hand_fix() { # $1 = project
  local out
  out="$(cd "$1" && $SM_OUTSIDE_CHECK 2>&1)" || true
  printf '%s\n' "$out" >>"$CRASH_LOG"
  if grep -qE '[[:space:]]\.agents\.syntek-held( -> |$)' <<< "$out"; then
    if grep -qE '[[:space:]]\.agents -> ' <<< "$out"; then
      (cd "$1" && rm .agents) >>"$CRASH_LOG" 2>&1 || true
    elif [[ -e "$1/.agents" ]]; then
      (cd "$1" && mv .agents .agents.from-update) >>"$CRASH_LOG" 2>&1 || true
    fi
    if ! (cd "$1" && ls -ld .agents) >/dev/null 2>&1; then
      (cd "$1" && $SM_OUTSIDE_FIX) >>"$CRASH_LOG" 2>&1 || true
    fi
  fi
  printf '%s; held link %s' "$(stands_at "$1/.agents")" "$([[ -L "$1/$SM_OUTSIDE_HELD" ]] && printf left || printf gone)"
}

# Check 24 (DESIGN.md D80, Section 7). The newest release tag older than VERSION, read from the
# repository with git archive, committed and tagged in a scratch repository, then the working
# tree committed on top and tagged v<VERSION> (as sm_snapshot takes it: uncommitted work
# included, .gitignore honoured). Sets REL_REPO, REL_TAG and REL_TO, or REL_WHY.
prepare_release_repo() { # $1 = dest
  local d="$1" v
  REL_REPO=""; REL_TAG=""; REL_TO=""; REL_WHY=""
  if ! git -C "$SM_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    REL_WHY="$SM_ROOT is not a Git repository, so it has no release tags"; return 0
  fi
  v="$(tr -d '[:space:]' < "$SM_ROOT/VERSION" 2>/dev/null || true)"
  [[ "$v" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { REL_WHY="VERSION does not hold a release number"; return 0; }
  REL_TO="v$v"
  REL_TAG="$( { git -C "$SM_ROOT" tag -l 'v*' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' || true; printf '%s\n' "$REL_TO"; } \
    | sort -uV | awk -v to="$REL_TO" '$0 == to { print prev; exit } { prev = $0 }')"
  if [[ -z "$REL_TAG" ]]; then
    REL_WHY="no release tag older than $REL_TO in $SM_ROOT (a shallow clone? fetch its tags)"; return 0
  fi
  rm -rf "$d"; mkdir -p "$d"
  if ! git -C "$SM_ROOT" archive --format=tar "$REL_TAG" | tar -x -C "$d"; then
    REL_WHY="git archive $REL_TAG failed in $SM_ROOT"; return 0
  fi
  sm_git "$d" init -q && sm_git "$d" add -A && sm_git "$d" commit -q -m "release $REL_TAG" \
    && sm_git "$d" tag "$REL_TAG" || { REL_WHY="could not commit $REL_TAG in $d"; return 0; }
  find "$d" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
  rsync -a --exclude '.git' "$SM_ROOT/" "$d/" || { REL_WHY="could not copy the working tree into $d"; return 0; }
  sm_git "$d" add -A && sm_git "$d" commit -q --allow-empty -m 'the working tree' \
    && sm_git "$d" tag "$REL_TO" || { REL_WHY="could not commit the working tree in $d"; return 0; }
  REL_REPO="$d"
}

# The files media's own update must deliver to a project made before 0.5.0: the data-root map and
# the two family scripts (template-owned, D80), media's own user guide under how-to/*/syntek-media/
# (D84) and, for the kind, each moded family skill's MEDIA-<KIND>.md (D7).
# AGENT_CLIENTS as an answers file records it: 'absent' where the key is not there, otherwise the
# list, sorted, as [a, b] ([] for none), so two records compare whatever order each was written in.
rel_clients_of() { # $1 = answers file
  grep -q '^AGENT_CLIENTS:' "$1" 2>/dev/null || { printf 'absent'; return 0; }
  printf '[%s]' "$(answer_list AGENT_CLIENTS "$1" | LC_ALL=C sort | paste -sd',' - | sed 's/,/, /g')"
}

# The copy-only family paths D81's update script may write where the project never had them:
# its refresh set, the working-practice files and the guide's (never a client file or .mcp.json).
rel_refresh_path() { # $1 = path
  case "$1" in .claude/skills/*/SKILL.md|.claude/hooks/*|handoffs/*|how-to/*) return 0 ;; esac
  return 1
}

# Check 24, where the update crosses v0.6.0: the guide's family files (D84). Standalone, each
# absent before the update must stand after it, the guard executable; over syntek-author, each
# must keep the fingerprint it had before. Prints one problem per line.
rel_howto_problems() { # $1 = project, $2 = file list before the update, $3 = standalone | over-author, $4 = fingerprints before
  local f was
  for f in $SM_REFRESH_PATHS; do
    [[ "$f" == how-to/* || "$f" == "$REL_GUARD" ]] || continue
    if [[ "$3" == over-author ]]; then
      was="$(awk -F'\t' -v f="$f" '$1 == f { print $2; exit }' "$4" 2>/dev/null)"
      if [[ -n "$was" && "$(path_fingerprint "$1/$f")" != "$was" ]]; then printf '%s lost syntek-author%ss bytes\n' "$f" "'"; fi
    elif ! grep -qxF -- "$f" "$2"; then
      if [[ ! -f "$1/$f" ]]; then printf '%s was not written, though the project never had it\n' "$f"
      elif [[ "$f" == "$REL_GUARD" && ! -x "$1/$f" ]]; then printf '%s is not executable (mode 755)\n' "$f"; fi
    fi
  done
}

# Check 24, where the update crosses v0.6.0: the settings file's offers (D81, D84). Prints one
# problem per line: idleCompaction not false; the SessionStart compact entry, each of the guide's six denies (D98)
# or the guide guard's PreToolUse entry not there exactly once; the data-root guard's entries
# changed in number.
rel_settings_problems() { # $1 = settings.json before the update, $2 = after
  python3 -I - "$1" "$2" <<'PYSET'
import json, sys
def load(p):
    try:
        return json.load(open(p, encoding="utf-8"))
    except (OSError, ValueError):
        return {}
b, a = load(sys.argv[1]), load(sys.argv[2])
def entries(d, event, needle):
    hooks = d.get("hooks") if isinstance(d.get("hooks"), dict) else {}
    return sum(1 for e in hooks.get(event) or [] if needle in json.dumps(e))
out = []
if a.get("idleCompaction", "absent") is not False:
    out.append(f"idleCompaction is {json.dumps(a.get('idleCompaction', 'absent'))}, not false")
n = sum(1 for e in (a.get("hooks") or {}).get("SessionStart") or [] if e.get("matcher") == "compact" and "pre-compact-handoff.sh" in json.dumps(e))
if n != 1:
    out.append(f"the SessionStart compact entry stands {n} times, not once")
# D98 (syntek-author D62): the guide's old single deny is swapped for six, each once.
deny = (a.get("permissions") or {}).get("deny") or []
if "Edit(/how-to/**)" in deny:
    out.append(f"Edit(/how-to/**) is still denied {deny.count('Edit(/how-to/**)')} times: the update swaps it for the six")
for rule in ("Edit(/how-to/*.md)", "Edit(/how-to/docs/**)", "Edit(/how-to/src/*.md)", "Edit(/how-to/src/TEMPLATE-GUIDE/**)",
             "Edit(/how-to/workflows/*.md)", "Edit(/how-to/workflows/syntek-*/**)"):
    if deny.count(rule) != 1:
        out.append(f"{rule} is denied {deny.count(rule)} times, not once")
n = entries(a, "PreToolUse", "how-to-read-only.sh")
if n != 1:
    out.append(f"the guide guard's PreToolUse entry stands {n} times, not once")
nb, na = entries(b, "PreToolUse", "dataroot.py"), entries(a, "PreToolUse", "dataroot.py")
if nb != na:
    out.append(f"the data-root guard's PreToolUse entries went from {nb} to {na}: no lane offers it")
print("\n".join(out))
PYSET
}

# Check 24, where the update crosses v0.6.0: the crossing report and the update report (D81, D84).
# The first update's output must hold media's crossing report exactly once, naming where the
# guide starts, and after it the vendored update script's report (a line that opens with its
# head, never _message_after_update's quotation of it); the second update's output
# must hold no crossing report. ANSI colour is removed first. Prints one problem per line.
rel_report_problems() { # $1 = the crossing update's output, $2 = the second update's output
  python3 -I - "$1" "$2" "$SM_HOWTO_MARK" "$SM_GUIDE_START" "$SM_UPDATE_REPORT_HEAD" <<'PYREP'
import re, sys
def lines(p):
    try:
        text = open(p, encoding="utf-8", errors="replace").read()
    except OSError:
        text = ""
    return re.sub(r"\x1b\[[0-9;]*m", "", text).splitlines()
first, again, mark, start, head = lines(sys.argv[1]), lines(sys.argv[2]), *sys.argv[3:6]
out = []
at = [i for i, l in enumerate(first) if mark in l]
if len(at) != 1:
    out.append(f"the crossing update printed the crossing report ('{mark}') {len(at)} time(s), not once")
else:
    end = next((i for i in range(at[0] + 1, len(first)) if "This script changed nothing" in first[i]), len(first))
    if not any(l.strip() == start for l in first[at[0]:end]):
        out.append(f"the crossing report does not name where the guide starts, {start}, on a line of its own")
# A line that opens with the head: _message_after_update quotes it mid-line, which never counts.
heads = [i for i, l in enumerate(first) if l.lstrip().startswith(head)]
if not heads:
    out.append(f"the crossing update printed no update report ('{head}'): family-update.py did not run after the crossing report")
elif len(at) == 1 and heads[-1] < at[0]:
    out.append(f"the update report ('{head}') came before the crossing report: the 'update' block must run last")
n = sum(1 for l in again if mark in l)
if n:
    out.append(f"the second update printed the crossing report again ({n} time(s)): it runs only on the update that crosses 0.6.0")
print("\n".join(out))
PYREP
}

# Check 25: plant the lessons (invented), and fingerprint everything under learning/.
rel_plant_lessons() { # $1 = project
  local f
  for f in $REL_LESSONS; do
    mkdir -p "$(dirname "$1/$f")"
    case "$f" in
      learning/tide-tables/MISSION.md) printf '# Tide tables\n\nTemplate: syntek-media\n\nRead a tide table for a shoot at the harbour wall.\n' > "$1/$f" ;;
      */MISSION.md) printf '# %s\n\nA practice topic, invented for the update test.\n' "$(basename "$(dirname "$f")")" > "$1/$f" ;;
      *) printf '# Progress\n\n| Lesson | Reviewed |\n|---|---|\n| 1 | 01/11/2026 |\n' > "$1/$f" ;;
    esac
  done
}
rel_learning_sums() { # $1 = project → path<TAB>fingerprint for everything under learning/
  [[ -d "$1/learning" ]] || return 0
  (cd "$1" && find learning \( -type f -o -type l \) -print | LC_ALL=C sort) | while IFS= read -r f; do
    printf '%s\t%s\n' "$f" "$(path_fingerprint "$1/$f")"
  done
}
# Check 25's problems for one update: changed bytes, and output lines naming learning/.
rel_learning_problems() { # $1 = sums before, $2 = sums after, $3 = the update's output, $4 = which update
  local d
  d="$(diff <(printf '%s\n' "$1") <(printf '%s\n' "$2") | grep -E '^[<>]' | sed -E 's/^< ([^\t]*)\t.*/\1 (before)/; s/^> ([^\t]*)\t.*/\1 (after)/' | paste -sd' ' - || true)"
  [[ -z "$d" ]] || printf 'the %s update changed what stands under learning/: %s\n' "$4" "$d"
  d="$(sed -e 's/\x1b\[[0-9;]*m//g' "$3" 2>/dev/null | grep -E -- "$SM_LEARNING_PATH_RE" | head -2 | sed 's/^[[:space:]]*//' | paste -sd'|' - || true)"
  [[ -z "$d" ]] || printf 'the %s update reported a path under learning/: %s\n' "$4" "${d:0:160}"
}

# Check 26, where the update crosses v0.7.0: the v0.7.0 report (D86). The crossing update's
# output must hold it exactly once, its syntek-author line on a line of its own, the lesson floor
# and the status line (the report's lines joined, since they wrap); the second update's output
# none. ANSI colour is removed first. Prints one problem per line.
rel_report7_problems() { # $1 = the crossing update's output, $2 = the second update's output
  python3 -I - "$1" "$2" "$SM_REPORT_MARK" "$SM_REPORT_AUTHOR_LINE" "$SM_REPORT_LESSON_FLOOR" "$SM_REPORT_STATUS_LINE" <<'PYREP7'
import re, sys
def lines(p):
    try:
        text = open(p, encoding="utf-8", errors="replace").read()
    except OSError:
        text = ""
    return re.sub(r"\x1b\[[0-9;]*m", "", text).splitlines()
first, again, mark, author, floor, status = lines(sys.argv[1]), lines(sys.argv[2]), *sys.argv[3:7]
out = []
at = [i for i, l in enumerate(first) if mark in l]
if len(at) != 1:
    out.append(f"the crossing update printed the v0.7.0 report ('{mark}') {len(at)} time(s), not once")
else:
    end = next((i for i in range(at[0] + 1, len(first)) if "This script changed nothing" in first[i]), len(first))
    body = first[at[0]:end]
    joined = " ".join(" ".join(body).split())
    if not any(l.strip() == author for l in body):
        out.append(f"the v0.7.0 report does not give syntek-author's floor, '{author}', on a line of its own")
    if floor not in joined:
        out.append(f"the v0.7.0 report does not say that syntek-author must '{floor}' (syntek-author D57)")
    if status not in joined:
        out.append(f"the v0.7.0 report does not say that the resolver's status '{status}'")
n = sum(1 for l in again if mark in l)
if n:
    out.append(f"the second update printed the v0.7.0 report again ({n} time(s)): it runs only on the update that crosses 0.7.0")
print("\n".join(out))
PYREP7
}

# Check 26: the footage folder's records before and after (D86): the manifest seed, the planted
# clip and every other file in the mirror but its README.md, which is the template's own (D42)
# and which a release may rewrite, and whether the storage manifest stands.
rel_footage_sums() { # $1 = project
  local f
  for f in production/src/footage/manifest.toml $(cd "$1" && find production/src/footage/raw -type f ! -path production/src/footage/raw/README.md 2>/dev/null | LC_ALL=C sort); do
    printf '%s\t%s\n' "$f" "$(path_fingerprint "$1/$f")"
  done
  printf '%s\t%s\n' "$REL_STORAGE" "$(path_fingerprint "$1/$REL_STORAGE")"
}

# Check 27, where the update crosses v0.9.0: the v0.9.0 report (D89). The crossing update's
# output must hold it exactly once, before the vendored update script's report (a line that
# opens with its head), with the refusal line, the syntek-author line and the floor line (the
# report's lines joined, since they wrap) and the storage-manifest pointer on a line of its own;
# the second update's output none. ANSI colour is removed first. Prints one problem per line.
rel_report9_problems() { # $1 = the crossing update's output, $2 = the second update's output
  python3 -I - "$1" "$2" "$SM_ROLES_MARK" "$SM_ROLES_REFUSAL_LINE" "$SM_ROLES_AUTHOR_LINE" "$SM_ROLES_FLOOR_LINE" "$SM_ROLES_POINTER_LINE" "$SM_UPDATE_REPORT_HEAD" <<'PYREP9'
import re, sys
def lines(p):
    try:
        text = open(p, encoding="utf-8", errors="replace").read()
    except OSError:
        text = ""
    return re.sub(r"\x1b\[[0-9;]*m", "", text).splitlines()
first, again, mark, refusal, author, floor, pointer, head = lines(sys.argv[1]), lines(sys.argv[2]), *sys.argv[3:9]
out = []
at = [i for i, l in enumerate(first) if mark in l]
if len(at) != 1:
    out.append(f"the crossing update printed the v0.9.0 report ('{mark}') {len(at)} time(s), not once")
else:
    end = next((i for i in range(at[0] + 1, len(first)) if "This script changed nothing" in first[i]), len(first))
    body = first[at[0]:end]
    joined = " ".join(" ".join(body).split())
    if refusal not in joined:
        out.append(f"the v0.9.0 report does not say that media's copy '{refusal}' in the footage folder")
    if author not in joined:
        out.append(f"the v0.9.0 report does not say that syntek-author's commands refuse '{author}' later")
    if floor not in joined:
        out.append(f"the v0.9.0 report does not say '{floor}'")
    if not any(l.strip() == pointer for l in body):
        out.append(f"the v0.9.0 report does not give the storage-manifest pointer, '{pointer}', on a line of its own")
    # A line that opens with the head: _message_after_update quotes it mid-line, which never counts.
    if not any(i > at[0] for i, l in enumerate(first) if l.lstrip().startswith(head)):
        out.append(f"no update report ('{head}') follows the v0.9.0 report: the 'update' block must run last")
n = sum(1 for l in again if mark in l)
if n:
    out.append(f"the second update printed the v0.9.0 report again ({n} time(s)): it runs only on the update that crosses 0.9.0")
print("\n".join(out))
PYREP9
}

# Check 27: the delivered data-root map against the map of the working tree the update renders
# (D89), compared as JSON. Prints one problem, or nothing.
rel_map9_problems() { # $1 = the project's .claude/syntek-media-dataroot.json, $2 = the template's
  python3 -I - "$1" "$2" <<'PYMAP9'
import json, sys
def load(p):
    try:
        return json.load(open(p, encoding="utf-8"))
    except (OSError, ValueError) as error:
        return f"unreadable ({type(error).__name__})"
got, want = load(sys.argv[1]), load(sys.argv[2])
if got != want:
    print(f"the delivered .claude/syntek-media-dataroot.json is not D89's map: {json.dumps(got)[:200]}")
PYMAP9
}

release_own_files() {
  local s g m
  printf '%s\n' .claude/syntek-media-dataroot.json .claude/syntek-media-dataroot.py .claude/syntek-media-permissions.py
  # Since 0.6.0, media's own user guide (D84): every file of the catalogue under its three
  # syntek-media/ folders, which ship in every render, and every file in each procedure folder
  # the catalogue lists only as a directory (the folder itself where the source lacks it).
  local d
  {
    awk '$1 == "always" && $2 == "f" && $3 ~ /^how-to\/(docs|src\/TEMPLATE-GUIDE|workflows)\/syntek-media\// { print $3 }' <<< "$SM_PATHS"
    while read -r d; do
      if [[ -d "$SM_ROOT/template/$d" ]]; then
        (cd "$SM_ROOT/template" && find "$d" -type f)
      else
        printf '%s\n' "$d"
      fi
    done < <(awk '$1 == "always" && $2 == "d" && $3 ~ /^how-to\/workflows\/syntek-media\/[0-9]/ { print $3 }' <<< "$SM_PATHS")
  } | LC_ALL=C sort -u
  while read -r s g m; do
    [[ -n "$s" && "$m" != - ]] && printf '.claude/skills/%s/%s\n' "$s" "$(mode_for_kind "$KIND" MEDIA-)"
  done <<< "$SM_FAMILY_SKILLS_CAT"
}

# One variant: copy at REL_TAG (over syntek-author first where $3 = over-author), commit, update
# to REL_TO, record, commit, update again.
release_variant() { # $1 = work dir, $2 = project dir, $3 = standalone | over-author
  local w="$1" p="$2" v="$3" log="$1/rel-$3.log" before author_files f
  local -a args=()
  REL_LOG["$v"]="$log"; REL_COPY["$v"]=0; REL_UPD["$v"]=0; REL_CONF["$v"]=""; REL_CLIENTS["$v"]=""
  REL_STORE["$v"]=""; REL_WANT["$v"]=repo; REL_NEW["$v"]=""; REL_MISS["$v"]=""; REL_TOUCHED["$v"]=""
  REL_AGAIN["$v"]=0; REL_DIRTY["$v"]=""; REL_WANT_CLIENTS["$v"]="[]"; REL_HOWTO["$v"]=""; REL_SETTINGS["$v"]=""
  REL_REPORT["$v"]=""; REL_LEARN["$v"]=""; REL_REPORT7["$v"]=""; REL_REPORT9["$v"]=""
  : > "$log"
  REL_VARIANTS+="$v "
  author_files="$w/rel-$v.author"; : > "$author_files"
  if [[ "$v" == over-author ]]; then
    sm_render_author "$REL_AUTHOR" "$p" "$(author_doc_for_kind "$KIND")" >>"$log" 2>&1 || { REL_COPY["$v"]=$?; return 0; }
    [[ -d "$p/.git" ]] || sm_git "$p" init -q
    sm_commit_all "$p" 'syntek-author'
    tree_files "$p" > "$author_files"
    mapfile -t args < <(sm_agents_copy_args "$p")
  fi
  SM_VCS_REF="$REL_TAG" sm_render "$REL_REPO" "$p" "$KIND" "${args[@]}" >>"$log" 2>&1 || { REL_COPY["$v"]=$?; return 0; }
  [[ -d "$p/.git" ]] || sm_git "$p" init -q
  sm_commit_all "$p" "syntek-media $REL_TAG"
  # Checks 25 and 26 (D86): the author's lessons, and a clip in the footage folder's mirror.
  rel_plant_lessons "$p"
  mkdir -p "$(dirname "$p/$REL_CLIP")"; printf 'fixture clip bytes, never a real clip\n' > "$p/$REL_CLIP"
  sm_commit_all "$p" 'the author: lessons and a clip'
  local learn_before learn_mid footage_before
  learn_before="$(rel_learning_sums "$p")"; footage_before="$(rel_footage_sums "$p")"
  # What the family questions default to (D80, D81): the record the copy at the earlier tag
  # wrote, where it holds the answer; then syntek-author's; then [] and repo.
  f="$(rel_clients_of "$p/$SM_ANSWERS_FILE")"
  if [[ "$f" != absent ]]; then REL_WANT_CLIENTS["$v"]="$f"
  elif [[ "$v" == over-author && "$(rel_clients_of "$p/$SM_AUTHOR_ANSWERS")" != absent ]]; then
    REL_WANT_CLIENTS["$v"]="$(rel_clients_of "$p/$SM_AUTHOR_ANSWERS")"
  fi
  local prior_store
  prior_store="$(answer_value DATA_STORE "$p/$SM_ANSWERS_FILE")"
  before="$w/rel-$v.before"; tree_files "$p" > "$before"
  rm -f "$w/rel-$v.settings"; [[ -f "$p/.claude/settings.json" ]] && cp "$p/.claude/settings.json" "$w/rel-$v.settings"
  for f in $SM_REFRESH_PATHS; do
    if [[ -e "$p/$f" ]]; then printf '%s\t%s\n' "$f" "$(path_fingerprint "$p/$f")"; fi
  done > "$w/rel-$v.howto"
  SM_VCS_REF="$REL_TO" sm_update "$p" >"$w/rel-$v.update.log" 2>&1 || REL_UPD["$v"]=$?
  cat "$w/rel-$v.update.log" >>"$log"
  REL_CONF["$v"]="$(conflicts_in "$p" | paste -sd' ' -)"
  REL_CLIENTS["$v"]="$(rel_clients_of "$p/$SM_ANSWERS_FILE")"
  REL_STORE["$v"]="$(answer_value DATA_STORE "$p/$SM_ANSWERS_FILE")"
  if [[ -n "$prior_store" ]]; then
    REL_WANT["$v"]="$prior_store"
  elif [[ "$v" == over-author ]]; then
    f="$(answer_value DATA_STORE "$p/$SM_AUTHOR_ANSWERS")"
    [[ -n "$f" ]] && REL_WANT["$v"]="$f"
  fi
  if [[ "$v" == over-author ]]; then
    REL_TOUCHED["$v"]="$(git -C "$p" status --porcelain 2>/dev/null | cut -c4- | sed 's/^"\(.*\)"$/\1/' \
      | LC_ALL=C sort -u | LC_ALL=C comm -12 - "$author_files" | paste -sd' ' -)"
    # D81: syntek-author's settings file may gain the entries media's refresh data lists, once
    # each; that alone is not a touch.
    REL_TOUCHED["$v"]="$(rel_untouch_settings "$p" "$w/rel-$v.settings" "${REL_TOUCHED[$v]}")"
  else
    for f in $SM_FAMILY_PATHS; do
      case "$f" in .claude/syntek-media-dataroot.py|.claude/syntek-media-permissions.py) continue ;; esac
      rel_refresh_path "$f" && continue
      if [[ -e "$p/$f" || -L "$p/$f" ]] && ! grep -qxF -- "$f" "$before"; then
        REL_NEW["$v"]+="$f "
      fi
    done
    REL_NEW["$v"]="${REL_NEW[$v]% }"
  fi
  if $REL_CROSS; then
    REL_HOWTO["$v"]="$(rel_howto_problems "$p" "$before" "$v" "$w/rel-$v.howto")"
    [[ "$v" == standalone ]] && REL_SETTINGS["$v"]="$(rel_settings_problems "$w/rel-$v.settings" "$p/.claude/settings.json")"
  fi
  while IFS= read -r f; do
    [[ -e "$p/$f" ]] || REL_MISS["$v"]+="$f "
  done < <(release_own_files)
  REL_MISS["$v"]="${REL_MISS[$v]% }"
  learn_mid="$(rel_learning_sums "$p")"
  REL_LEARN["$v"]="$(rel_learning_problems "$learn_before" "$learn_mid" "$w/rel-$v.update.log" first)"
  if $REL_CROSS7; then
    f="$(diff <(printf '%s\n' "$footage_before") <(rel_footage_sums "$p") | grep -E '^>' | cut -f1 | sed 's/^> //' | paste -sd' ' - || true)"
    [[ -z "$f" ]] || REL_REPORT7["$v"]="the update changed the footage folder's records: $f (D86: the claim moves and files nothing)"
  fi
  if $REL_CROSS9; then
    f="$(diff <(printf '%s\n' "$footage_before") <(rel_footage_sums "$p") | grep -E '^>' | cut -f1 | sed 's/^> //' | paste -sd' ' - || true)"
    [[ -z "$f" ]] || REL_REPORT9["$v"]="the update changed the footage folder's records: $f (D89: the binding moves and files nothing)"
    f="$(rel_map9_problems "$p/.claude/syntek-media-dataroot.json" "$REL_REPO/template/.claude/syntek-media-dataroot.json")"
    [[ -z "$f" ]] || REL_REPORT9["$v"]="${REL_REPORT9[$v]:+${REL_REPORT9[$v]}$'\n'}$f"
  fi
  sm_commit_all "$p" "syntek-media $REL_TO"
  SM_VCS_REF="$REL_TO" sm_update "$p" >"$w/rel-$v.again.log" 2>&1 || REL_AGAIN["$v"]=$?
  cat "$w/rel-$v.again.log" >>"$log"
  REL_DIRTY["$v"]="$(git -C "$p" status --porcelain 2>/dev/null)"
  f="$(rel_learning_problems "$learn_mid" "$(rel_learning_sums "$p")" "$w/rel-$v.again.log" second)"
  [[ -z "$f" ]] || REL_LEARN["$v"]="${REL_LEARN[$v]:+${REL_LEARN[$v]}$'\n'}$f"
  if $REL_CROSS; then
    REL_REPORT["$v"]="$(rel_report_problems "$w/rel-$v.update.log" "$w/rel-$v.again.log")"
  fi
  if $REL_CROSS7; then
    f="$(rel_report7_problems "$w/rel-$v.update.log" "$w/rel-$v.again.log")"
    [[ -z "$f" ]] || REL_REPORT7["$v"]="${REL_REPORT7[$v]:+${REL_REPORT7[$v]}$'\n'}$f"
  fi
  if $REL_CROSS9; then
    f="$(rel_report9_problems "$w/rel-$v.update.log" "$w/rel-$v.again.log")"
    [[ -z "$f" ]] || REL_REPORT9["$v"]="${REL_REPORT9[$v]:+${REL_REPORT9[$v]}$'\n'}$f"
  fi
}

# The touched list without .claude/settings.json where it differs from before only by the
# entries media's refresh data lists (D81).
rel_untouch_settings() { # $1 = project, $2 = settings.json before the update, $3 = touched paths
  local t out=""
  for t in $3; do
    if [[ "$t" == .claude/settings.json && -f "$2" ]] \
        && [[ -z "$(sm_settings_offered_only "$2" "$1/$t" "$REL_REPO/$SM_REFRESH_DATA")" ]]; then
      continue
    fi
    out+="$t "
  done
  printf '%s' "${out% }"
}

run_release_flow() { # $1 = work dir — needs REL_REPO (and REL_AUTHOR for the over-author half)
  REL_VARIANTS=""
  REL_COPY=(); REL_UPD=(); REL_LOG=(); REL_CONF=(); REL_CLIENTS=(); REL_STORE=(); REL_WANT=()
  REL_NEW=(); REL_MISS=(); REL_TOUCHED=(); REL_AGAIN=(); REL_DIRTY=(); REL_WANT_CLIENTS=()
  REL_HOWTO=(); REL_SETTINGS=(); REL_REPORT=(); REL_LEARN=(); REL_REPORT7=(); REL_REPORT9=()
  [[ -n "$REL_REPO" ]] || return 0
  # The crossing assertions (D81, D84) hold only on the update that crosses v0.6.0 (conflict
  # C7): the earlier tag below it and the target at or past it. From v0.6.0 or later Copier runs
  # no 'version: v0.6.0' entry, and the guide is already in place.
  REL_CROSS=false
  if [[ "$(printf '%s\n' "${REL_TO#v}" 0.6.0 | sort -V | head -1)" == 0.6.0 \
        && "$(printf '%s\n' "${REL_TAG#v}" 0.6.0 | sort -V | head -1)" != 0.6.0 ]]; then
    REL_CROSS=true
  fi
  # Check 26's crossing assertions (D86): the earlier tag below v0.7.0, the target at or past it.
  REL_CROSS7=false
  if [[ "$(printf '%s\n' "${REL_TO#v}" 0.7.0 | sort -V | head -1)" == 0.7.0 \
        && "$(printf '%s\n' "${REL_TAG#v}" 0.7.0 | sort -V | head -1)" != 0.7.0 ]]; then
    REL_CROSS7=true
  fi
  # Check 27's crossing assertions (D89): the earlier tag below v0.9.0, the target at or past it.
  REL_CROSS9=false
  if [[ "$(printf '%s\n' "${REL_TO#v}" 0.9.0 | sort -V | head -1)" == 0.9.0 \
        && "$(printf '%s\n' "${REL_TAG#v}" 0.9.0 | sort -V | head -1)" != 0.9.0 ]]; then
    REL_CROSS9=true
  fi
  release_variant "$1" "$1/rel-standalone" standalone
  [[ -n "$REL_AUTHOR" ]] && release_variant "$1" "$1/rel-over-author" over-author
  return 0
}

run_checks() {
  FINDINGS=()
  local e f text want
  local L="[$KIND]"
  if [[ "$COPY_STATUS" -ne 0 ]]; then
    finding "check 1 — $L the project did not render (exit $COPY_STATUS) — see $W/flow.log"
    return 0
  fi
  [[ "$UPDATE_STATUS" -eq 0 ]] || finding "check 2 — $L copier update failed (exit $UPDATE_STATUS) — see $UPDATE_LOG"
  grep -qF "$MEMORY_MARK" "$PROJ/.claude/MEMORY.md" 2>/dev/null \
    || finding "check 3 — $L the author's MEMORY.md entry did not survive the update"
  grep -qF "$TOKENS_MARK" "$PROJ/$TOKENS" 2>/dev/null \
    || finding "check 4 — $L the author's edit to $TOKENS did not survive the update"
  [[ ${#DELETED[@]} -gt 0 ]] \
    || finding "check 5 — $L the render shipped no seed-once example to delete, so 'stays deleted' was never tested"
  for e in "${DELETED[@]}"; do
    [[ -e "$PROJ/$e" ]] && finding "check 5 — $L the deleted example $e came back on update"
  done
  [[ -f "$PROJ/$PUBLISH_LOG" ]] \
    || finding "check 6 — $L the deleted $PUBLISH_LOG was not recreated — skills cite it"
  [[ -f "$PROJ/$OWN_PIECE" && "$(sha1sum < "$PROJ/$OWN_PIECE")" == "$OWN_SUM" ]] \
    || finding "check 7 — $L the author's own $OWN_PIECE changed or vanished"
  grep -qF "$TEMPLATE_MARK" "$PROJ/$TARGET_REL" 2>/dev/null \
    || finding "check 8 — $L $TARGET_REL did not take the template's change"
  while IFS= read -r f; do
    [[ -n "$f" ]] && finding "check 9 — $L conflict left behind: $f"
  done < <(conflicts_in "$PROJ")
  if [[ "$SWITCH_STATUS" -eq 0 ]]; then
    finding "check 10 — $L an update changing BRAND_KIND to $(other_kind "$KIND") was accepted — it must be refused (DESIGN.md D14)"
  elif ! grep -qF "$SM_KIND_REFUSAL" "$SWITCH_LOG" 2>/dev/null; then
    finding "check 10 — $L the BRAND_KIND change failed (exit $SWITCH_STATUS), but not with BRAND_KIND's validator message — see $SWITCH_LOG"
  fi
  if [[ -n "$SWITCH_DIRTY" || "$SWITCH_RECORDED" != "$KIND" ]]; then
    finding "check 11 — $L the refused BRAND_KIND change touched the project ($(printf '%s\n' "$SWITCH_DIRTY" | grep -c . || true) path(s) changed; the answers record '$SWITCH_RECORDED')"
  fi
  text="$(copier_message_text "$UPDATE_LOG")"
  if [[ "$text" != *"$SM_BEFORE_UPDATE_MARK"* ]]; then
    finding "check 12 — $L copier update printed no removal warning (_message_before_update)"
  else
    text="${text#*"$SM_BEFORE_UPDATE_MARK"}"
    for e in $SM_PLATFORMS $SM_MEDIA_KINDS; do
      [[ "$text" == *"$e"* ]] || finding "check 12 — $L the removal warning does not name $e"
    done
  fi
  text="$(copier_message_text "$UPDATE_LOG")"
  if [[ "$text" != *"$SM_BEFORE_UPDATE_CRASH"* ]]; then
    finding "check 22 — $L _message_before_update does not end with the crash pointer (none is printed)"
  else
    text="${text##*"$SM_BEFORE_UPDATE_CRASH"}"
    [[ "$text" == *"$SM_BEFORE_UPDATE_CRASH_END Updating to template version"* \
      || "$text" == *"$SM_BEFORE_UPDATE_CRASH_END Keeping template version"* ]] \
      || finding "check 22 — $L _message_before_update does not end with the crash pointer"
  fi
  if [[ -z "$REMOVE_PLATFORM" ]]; then
    finding "check 13 — $L the project's PLATFORMS name no gated platform that could be taken away"
  elif [[ "$REMOVE_STATUS" -ne 0 ]]; then
    finding "check 13 — $L the update taking $REMOVE_PLATFORM away failed (exit $REMOVE_STATUS) — see $W/remove.log"
  else
    want="$REMOVE_WANT"
    if [[ -z "$want" ]]; then
      finding "check 13 — $L the project held no file under $REMOVE_PLATFORM's catalogue paths, so taking it away proved nothing"
    elif [[ "$REMOVED" != "$want" ]]; then
      finding "check 13 — $L taking $REMOVE_PLATFORM away deleted '${REMOVED:-nothing}', not exactly the files it generated ($want)"
    fi
    [[ -z "$REMOVE_CONFLICTS" ]] \
      || finding "check 13 — $L taking $REMOVE_PLATFORM away left a conflict: $REMOVE_CONFLICTS"
    for f in "${!FIXTURE_SUMS[@]}"; do
      if [[ ! -f "$PROJ/$f" ]]; then
        finding "check 13 — $L taking $REMOVE_PLATFORM away deleted the author's $f (DESIGN.md D59: show registers and saved feeds stay)"
      elif [[ "$(sha1sum < "$PROJ/$f")" != "${FIXTURE_SUMS[$f]}" ]]; then
        finding "check 13 — $L taking $REMOVE_PLATFORM away changed the author's $f"
      fi
    done
  fi
  [[ -e "$PROJ/$DELETED_SHARED" ]] \
    && finding "check 14 — $L the shared $DELETED_SHARED, deleted by the author, came back on update (D11: copy only)"
  grep -qF "$SHARED_MARK" "$PROJ/$EDITED_SHARED" 2>/dev/null \
    || finding "check 14 — $L the author's edit to the shared $EDITED_SHARED did not survive the update"
  for f in "${!AGENT_EXPECTED[@]}"; do
    [[ "$(path_fingerprint "$PROJ/$f")" == "${AGENT_EXPECTED[$f]}" ]] \
      || finding "check 14 — $L the author's shared agent path $f changed or was recreated on update"
  done
  local shape key path
  for shape in "${!AGENT_COPY_ROOT[@]}"; do
    if [[ "${AGENT_COPY_STATUS[$shape]}" -ne 0 ]]; then
      finding "check 16 — $L a copy over an existing agent $shape failed (exit ${AGENT_COPY_STATUS[$shape]})"
      continue
    fi
    for key in "${!AGENT_COPY_SUMS[@]}"; do
      [[ "$key" == "$shape:"* ]] || continue
      path="${key#*:}"
      [[ "$(path_fingerprint "${AGENT_COPY_ROOT[$shape]}/$path")" == "${AGENT_COPY_SUMS[$key]}" ]] \
        || finding "check 16 — $L copy changed the author's agent $shape path $path"
    done
    grep -qF 'manual' "$W/agent-copy-$shape.log" \
      || finding "check 16 — $L copy did not explain manual agent setup for the existing $shape"
    # D76's pre-copy check (R5): only an .agents link or file excludes the folder, only a real
    # .agents/skills folder excludes the skills path, and a skills link of any target needs none.
    case "$shape" in
      link|legacy) want='--exclude /.agents' ;;
      skills-dir)  want='--exclude /.agents/skills' ;;
      *)           want='' ;;
    esac
    [[ "${AGENT_COPY_ARGS[$shape]-}" == "$want" ]] \
      || finding "check 16 — $L the pre-copy check gave '${AGENT_COPY_ARGS[$shape]-}' for the existing agent $shape, not '$want'"
    # D76: nothing new through an existing link, or inside an existing skills folder.
    while IFS=$'\t' read -r path _; do
      [[ -n "${AGENT_COPY_SUMS[$shape:$path]:-}" ]] && continue
      case "$shape:$path" in
        link:.owner-agents/*|skills-dir:.agents/skills/*|skills-link:.owner-skills/*|legacy:.claude/mcp_config.json)
          finding "check 16 — $L copy wrote $path into the author's existing agent $shape" ;;
      esac
    done < <(hash_tree "${AGENT_COPY_ROOT[$shape]}")
  done
  # ── 17–19. The D76 migration ─────────────────────────────────────────────────
  local p_ag="$MIG_PROJ/.agents"
  if [[ "$MIG_STATUS" -ne 0 ]]; then
    finding "check 17 — $L the update across $SM_D76_VERSION from the 0.4.1 shape failed (exit $MIG_STATUS) — see $MIG_LOG"
  else
    if [[ -L "$p_ag" || ! -d "$p_ag" ]]; then
      finding "check 17 — $L the migration left .agents as a link or absent: it was the 0.4.1 link to .claude"
    elif [[ ! -L "$p_ag/skills" || "$(readlink "$p_ag/skills")" != "$SM_AGENTS_SKILLS_LINK" ]]; then
      finding "check 17 — $L the migrated .agents/skills is not the link $SM_AGENTS_SKILLS_LINK"
    elif [[ ! -f "$p_ag/mcp_config.json" || "$(sha1sum < "$p_ag/mcp_config.json")" != "$MIG_MCP_SUM" ]]; then
      finding "check 17 — $L .agents/mcp_config.json is missing or is not the author's .claude/mcp_config.json, moved"
    elif [[ -e "$MIG_PROJ/.claude/mcp_config.json" ]]; then
      finding "check 17 — $L .claude/mcp_config.json is still there: the migration moves it"
    fi
    grep -qE 'moved +\.claude/mcp_config\.json -> \.agents/mcp_config\.json' "$MIG_LOG" 2>/dev/null \
      || finding "check 17 — $L the update did not print what the migration did — see $MIG_LOG"
    grep -qE 'Review and commit: git add -A \.agents \.claude/mcp_config\.json ' "$MIG_LOG" 2>/dev/null \
      || finding "check 17 — $L the commit hint does not name the moved .claude/mcp_config.json — see $MIG_LOG"
  fi
  # R1 and R2: the hand run over a gh: _src_path, with no .claude/mcp_config.json to move.
  local gh_rerun gh_hint
  gh_rerun="$(printf '%s\n' "$MIG_GH_OUT" | grep -F 'v0.4.2-agents-folder.py' | grep -F 'git clone' || true)"
  gh_hint="$(printf '%s\n' "$MIG_GH_OUT" | grep -F 'Review and commit:' || true)"
  if [[ -z "$gh_rerun" ]]; then
    finding "check 17 — $L the migration run by hand printed no 'run again' line with a clone"
  elif [[ "$gh_rerun" == *'gh:'* || "$gh_rerun" != *'https://github.com/'* ]]; then
    finding "check 17 — $L the 'run again' line passes Copier's gh: shorthand to git clone: $gh_rerun"
  fi
  if [[ -z "$gh_hint" ]]; then
    finding "check 17 — $L the migration run by hand converted the link but printed no commit hint"
  elif [[ "$gh_hint" == *'.claude/mcp_config.json'* ]]; then
    finding "check 17 — $L the commit hint names .claude/mcp_config.json, which never existed (git add would stop on the pathspec): $gh_hint"
  fi
  if [[ "${MIG_AGAIN_DIFF:-0}" -ne 0 || "$MIG_AGAIN_OUT" != *'nothing changed'* ]]; then
    finding "check 18 — $L the migration run again changed $MIG_AGAIN_DIFF path(s) or did not say nothing changed: it must be idempotent"
  fi
  if [[ "$MIG_UPD_AGAIN_STATUS" -ne 0 || -n "$MIG_UPD_AGAIN_DIRTY" ]] || $MIG_UPD_AGAIN_RAN; then
    finding "check 18 — $L a second update at $SM_D76_VERSION was not a no-op (exit $MIG_UPD_AGAIN_STATUS; ran the migration: $MIG_UPD_AGAIN_RAN)"
  fi
  for shape in $MIG_SHAPES; do
    if [[ "${MIG_SHAPE_STATUS[$shape]:-1}" -ne 0 ]]; then
      finding "check 19 — $L the update across $SM_D76_VERSION with a $shape .agents failed (exit ${MIG_SHAPE_STATUS[$shape]:-none})"
    elif [[ -n "${MIG_SHAPE_DIFF[$shape]}" ]]; then
      finding "check 19 — $L the migration changed a $shape .agents project: ${MIG_SHAPE_DIFF[$shape]}"
    elif [[ "${MIG_SHAPE_SAID[$shape]:-0}" -eq 0 ]]; then
      finding "check 19 — $L the migration left a $shape .agents alone but did not report it"
    fi
  done
  # ── 20–21. D76's outside-link pair ─────────────────────────────────────────────
  if [[ "$OUT_STATUS" -ne 0 ]]; then
    finding "check 20 — $L the update across $SM_D76_VERSION with .agents linked outside the project failed (exit $OUT_STATUS) — see $OUT_LOG"
  else
    [[ "$OUT_AFTER_TARGET" == "$OUT_TARGET" ]] \
      || finding "check 20 — $L the outside .agents link was not restored unchanged: it is '$OUT_AFTER_TARGET', it was '$OUT_TARGET'"
    $OUT_HELD_LEFT && finding "check 20 — $L the update left $SM_OUTSIDE_HELD behind"
    [[ -z "$OUT_DIRTY" ]] || finding "check 20 — $L Git sees the outside link changed after the update: $OUT_DIRTY"
    grep -qF "restored .agents -> $OUT_TARGET" "$OUT_LOG" 2>/dev/null \
      || finding "check 20 — $L the update did not print the outside link's restore — see $OUT_LOG"
  fi
  [[ "$OUT_SUMS_AFTER" == "$OUT_SUMS_BEFORE" ]] \
    || finding "check 20 — $L an update wrote into the folder outside the project that .agents links to"
  if [[ "$OUT_STATUS" -eq 0 ]]; then
    if [[ "$STRAND_STATUS" -eq 0 ]]; then
      finding "check 21 — $L the update meant to stop between the stages (a changed BRAND_KIND) was accepted, so no stranded hold was tested"
    elif ! $STRAND_HELD; then
      finding "check 21 — $L the update that stopped did not leave the link held as $SM_OUTSIDE_HELD (exit $STRAND_STATUS) — see $STRAND_LOG"
    elif ! grep -qF "$SM_OUTSIDE_FIX" "$STRAND_LOG" 2>/dev/null; then
      finding "check 21 — $L the update that stopped with the link held did not print the hand fix '$SM_OUTSIDE_FIX'"
    elif ! grep -F 'agents-outside-link:' "$STRAND_LOG" 2>/dev/null | grep -qF "$SM_OUTSIDE_CHECK"; then
      finding "check 21 — $L the hold stage did not print the hand fix's first step '$SM_OUTSIDE_CHECK'"
    elif grep -vF 'agents-outside-link:' "$STRAND_LOG" 2>/dev/null | grep -qF "$SM_OUTSIDE_FIX"; then
      finding "check 21 — $L the update printed the bare '$SM_OUTSIDE_FIX' outside the hold stage's fix (_message_before_update?): run while .agents stands, it moves the held link into the folder outside the project"
    elif [[ -n "$STRAND_FIXED_DIRTY" || "$STRAND_FIXED_TARGET" != "$OUT_TARGET" ]]; then
      finding "check 21 — $L the printed hand fix did not restore the project (status '$STRAND_FIXED_DIRTY'; .agents -> '$STRAND_FIXED_TARGET')"
    fi
  fi
  # ── 23. A stop after the render: the hand fix, its control, and a held link found ──
  local fixed="a link to $OUT_TARGET; held link gone"
  if [[ "$OUT_STATUS" -eq 0 && "$CRASH_STATUS" -eq 99 ]]; then
    finding "check 23 — $L the stop after the render could not be set up (a clone, or the scratch $SM_CRASH_VERSION) — see $W/mig.log"
  elif [[ "$OUT_STATUS" -eq 0 ]]; then
    if [[ "$CRASH_STATUS" -eq 0 ]]; then
      finding "check 23 — $L the update meant to stop after its render (a failing after-stage entry in $SM_CRASH_VERSION) succeeded, so no stop after the render was tested — see $CRASH_LOG"
    elif ! $CRASH_HELD; then
      finding "check 23 — $L the update that stopped after its render did not leave the link held as $SM_OUTSIDE_HELD — see $CRASH_LOG"
    elif [[ "$CRASH_LEFT" != absent ]]; then
      finding "check 23 — $L the update that stopped after its render left .agents as $CRASH_LEFT, not absent: /.agents is in _skip_if_exists, so Copier must leave it out of the diff it applies and never put it back (DESIGN.md D76, D85) — see $CRASH_LOG"
    elif [[ "$CRASH_FIXED" != "$fixed" ]]; then
      finding "check 23 — $L the hand fix, run step by step where the stop left .agents absent, did not put the held link back: $CRASH_FIXED — see $CRASH_LOG"
    elif [[ "$CRASH_STANDING" != "a link to $OUT_TARGET" ]]; then
      finding "check 23 — $L git reset --hard on the stopped project left .agents as ${CRASH_STANDING:-nothing}, not the committed link, so the hand fix with .agents standing was not tested — see $CRASH_LOG"
    elif [[ "$CRASH_STANDING_FIXED" != "$fixed" ]]; then
      finding "check 23 — $L the hand fix, run step by step with .agents standing again after git reset --hard, did not put the held link back: $CRASH_STANDING_FIXED — see $CRASH_LOG"
    elif [[ -n "$CRASH_FIXED_DIRTY" || "$CRASH_FIXED_TARGET" != "$OUT_TARGET" ]]; then
      finding "check 23 — $L discarding the stopped update after the hand fix did not leave the project clean (status '$CRASH_FIXED_DIRTY'; .agents -> '$CRASH_FIXED_TARGET')"
    elif ! $CRASH_CONTROL_WROTE; then
      finding "check 23 — $L the control no longer shows the hazard: the bare '$SM_OUTSIDE_FIX', run while .agents stands again after git reset --hard, did not write the held link into the folder outside the project"
    fi
    [[ "$CRASH_SUMS_AFTER" == "$CRASH_SUMS_BEFORE" ]] \
      || finding "check 23 — $L the stop after the render, or the hand fix, wrote into the folder outside the project that .agents links to"
    if ! $CRASH_FOUND_HELD; then
      finding "check 23 — $L with a held link committed beside an identical .agents, the next update's hold stage did not say so and ask for 'rm $SM_OUTSIDE_HELD' — see $W/crash-found.log"
    elif [[ -n "$CRASH_FOUND_MOVED" ]]; then
      finding "check 23 — $L with a held link committed beside an identical .agents, the next update moved something: $CRASH_FOUND_MOVED"
    fi
  fi
  # ── 24. An update from the newest earlier release ──
  local v R
  for v in $REL_VARIANTS; do
    R="$L ($v, $REL_TAG to $REL_TO)"
    if [[ "${REL_COPY[$v]}" -ne 0 ]]; then
      finding "check 24 — $R the copy at $REL_TAG failed (exit ${REL_COPY[$v]}) — see ${REL_LOG[$v]}"
      continue
    fi
    if [[ "${REL_UPD[$v]}" -ne 0 ]]; then
      finding "check 24 — $R the update failed (exit ${REL_UPD[$v]}) — see ${REL_LOG[$v]}"
      continue
    fi
    [[ -z "${REL_CONF[$v]}" ]] || finding "check 24 — $R conflict left behind: ${REL_CONF[$v]}"
    [[ "${REL_CLIENTS[$v]}" == "${REL_WANT_CLIENTS[$v]:-[]}" ]] \
      || finding "check 24 — $R the update recorded AGENT_CLIENTS '${REL_CLIENTS[$v]}', not '${REL_WANT_CLIENTS[$v]:-[]}' (D80, D81: the project's own record, then syntek-author's, then none)"
    [[ "${REL_STORE[$v]}" == "${REL_WANT[$v]}" ]] \
      || finding "check 24 — $R the update recorded DATA_STORE '${REL_STORE[$v]}', not '${REL_WANT[$v]}' (D80)"
    [[ -z "${REL_NEW[$v]}" ]] \
      || finding "check 24 — $R the update created the copy-only family path(s) ${REL_NEW[$v]} (D11: Copier never renders a copy-only path, and D81's update script writes only its refresh set, never a client file)"
    [[ -z "${REL_MISS[$v]}" ]] \
      || finding "check 24 — $R the update did not deliver media's own ${REL_MISS[$v]}"
    [[ -z "${REL_TOUCHED[$v]}" ]] \
      || finding "check 24 — $R the update changed what syntek-author's copy wrote: ${REL_TOUCHED[$v]}"
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 24 — $R under how-to/: $f (DESIGN.md D81, D84)"
    done <<< "${REL_HOWTO[$v]:-}"
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 24 — $R in .claude/settings.json: $f (DESIGN.md D13, D81, D84)"
    done <<< "${REL_SETTINGS[$v]:-}"
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 24 — $R $f (DESIGN.md D84, D81) — see ${REL_LOG[$v]}"
    done <<< "${REL_REPORT[$v]:-}"
    grep -qF "$REL_MSG_MARK" "${REL_LOG[$v]}" 2>/dev/null \
      || finding "check 24 — $R the update printed no _message_after_update ('$REL_MSG_MARK')"
    if [[ "${REL_AGAIN[$v]}" -ne 0 || -n "${REL_DIRTY[$v]}" ]]; then
      finding "check 24 — $R a second update was not a no-op (exit ${REL_AGAIN[$v]}; $(printf '%s\n' "${REL_DIRTY[$v]}" | grep -c . || true) path(s) changed)"
    fi
    # ── 25. The author's lessons, through both updates (D86) ──
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 25 — $R $f: media ships, refreshes and reports nothing there; a lesson is the author's (DESIGN.md D86; syntek-author D57)"
    done <<< "${REL_LEARN[$v]:-}"
    # ── 26. The v0.7.0 report, where the update crosses it (D86) ──
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 26 — $R $f (DESIGN.md D86) — see ${REL_LOG[$v]}"
    done <<< "${REL_REPORT7[$v]:-}"
    # ── 27. The v0.9.0 report, the map and the footage records, where the update crosses it (D89) ──
    while IFS= read -r f; do
      [[ -n "$f" ]] && finding "check 27 — $R $f (DESIGN.md D89) — see ${REL_LOG[$v]}"
    done <<< "${REL_REPORT9[$v]:-}"
  done
  if [[ "$AGAIN_STATUS" -ne 0 || -n "$AGAIN_DIRTY" ]]; then
    finding "check 15 — $L a second update with no template change was not a no-op (exit $AGAIN_STATUS; $(printf '%s\n' "$AGAIN_DIRTY" | grep -c . || true) path(s) changed)"
  fi
}

self_test() {
  local tmp h
  bold "▸ $SCRIPT_NAME --self-test"; log ""
  copier_init
  tmp="$(sm_mktemp)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" RETURN
  h="$tmp/held"
  sm_fixture_template "$tmp/fixture" >/dev/null
  mkdir -p "$tmp/w"
  run_flow "$tmp/fixture" author-nonfiction "$tmp/w"
  st_baseline "real updates of the fixture template"

  COPY_STATUS=1;   probe "check 1 fires when the render fails" "check 1"; COPY_STATUS=0
  UPDATE_STATUS=1; probe "check 2 fires when the update fails" "check 2"; UPDATE_STATUS=0
  cp "$PROJ/.claude/MEMORY.md" "$h"; grep -vF "$MEMORY_MARK" "$h" > "$PROJ/.claude/MEMORY.md"
  probe "check 3 fires when the MEMORY entry is lost" "check 3"; cp "$h" "$PROJ/.claude/MEMORY.md"
  cp "$PROJ/$TOKENS" "$h"; grep -vF "$TOKENS_MARK" "$h" > "$PROJ/$TOKENS"
  probe "check 4 fires when the tokens.css edit is lost" "check 4"; cp "$h" "$PROJ/$TOKENS"
  mkdir -p "$PROJ/${DELETED[0]}"; probe "check 5 fires when an example comes back" "check 5"; rm -rf "${PROJ:?}/${DELETED[0]}"
  mv "$PROJ/$PUBLISH_LOG" "$h"; probe "check 6 fires when publish-log.md is not recreated" "check 6"; mv "$h" "$PROJ/$PUBLISH_LOG"
  cp "$PROJ/$OWN_PIECE" "$h"; printf 'tidied\n' >> "$PROJ/$OWN_PIECE"; probe "check 7 fires when the author's piece changes" "check 7"; cp "$h" "$PROJ/$OWN_PIECE"
  cp "$PROJ/$TARGET_REL" "$h"; grep -vF "$TEMPLATE_MARK" "$h" > "$PROJ/$TARGET_REL"
  probe "check 8 fires when the template change does not arrive" "check 8"; cp "$h" "$PROJ/$TARGET_REL"
  printf 'x\n' > "$PROJ/README.md.rej"; probe "check 9 fires on a rejected hunk" "check 9"; rm -f "$PROJ/README.md.rej"
  SWITCH_STATUS=0; probe "check 10 fires when a BRAND_KIND change is accepted" "check 10"; SWITCH_STATUS=1
  cp "$SWITCH_LOG" "$h"; grep -vF "$SM_KIND_REFUSAL" "$h" > "$SWITCH_LOG" || true
  probe "check 10 fires when the update failed for another reason" "check 10 — [author-nonfiction] the BRAND_KIND change failed"; cp "$h" "$SWITCH_LOG"
  SWITCH_DIRTY=" M README.md"; probe "check 11 fires when the refused update touched a file" "check 11"; SWITCH_DIRTY=""
  SWITCH_RECORDED=business; probe "check 11 fires when the answers record the new BRAND_KIND" "check 11"; SWITCH_RECORDED=author-nonfiction
  cp "$UPDATE_LOG" "$h"; grep -vF "Before you answer" "$h" > "$UPDATE_LOG" || true
  probe "check 12 fires when the removal warning is not printed" "check 12 — [author-nonfiction] copier update printed no removal warning"; cp "$h" "$UPDATE_LOG"
  sed -i 's/facebook/f-book/g' "$UPDATE_LOG"
  probe "check 12 fires when the warning leaves a platform out" "check 12 — [author-nonfiction] the removal warning does not name facebook"; cp "$h" "$UPDATE_LOG"
  grep -vF "If this update stops" "$h" > "$UPDATE_LOG" || true
  probe "check 22 fires when the crash pointer is not printed" "check 22 — [author-nonfiction] _message_before_update does not end with the crash pointer (none"; cp "$h" "$UPDATE_LOG"
  sed -i "/command to use\.\$/a\\A line after the pointer." "$UPDATE_LOG"
  probe "check 22 fires when the message does not end with the pointer" "check 22 — [author-nonfiction] _message_before_update does not end with the crash pointer"; cp "$h" "$UPDATE_LOG"
  REMOVE_STATUS=1; probe "check 13 fires when taking a platform away fails" "check 13 — [author-nonfiction] the update taking"; REMOVE_STATUS=0
  REMOVED="$REMOVED production/src/audiobook/CONTEXT.md"
  probe "check 13 fires when taking a platform away deletes something else" "check 13 — [author-nonfiction] taking podcast away deleted"; REMOVED="${REMOVED% *}"
  REMOVE_CONFLICTS="README.md.rej"; probe "check 13 fires when taking a platform away leaves a conflict" "check 13"; REMOVE_CONFLICTS=""
  mv "$PROJ/$FEED_DIR/harbour-lane-talks.toml" "$h"
  probe "check 13 fires when taking podcast away also deletes the author's show register" "check 13 — [author-nonfiction] taking podcast away deleted the author's $FEED_DIR/harbour-lane-talks.toml"
  mv "$h" "$PROJ/$FEED_DIR/harbour-lane-talks.toml"
  cp "$PROJ/$FEED_DIR/harbour-lane-talks.feed.xml" "$h"; printf '<!-- rewritten -->\n' >> "$PROJ/$FEED_DIR/harbour-lane-talks.feed.xml"
  probe "check 13 fires when taking podcast away changes the author's saved feed" "check 13 — [author-nonfiction] taking podcast away changed the author's $FEED_DIR/harbour-lane-talks.feed.xml"
  cp "$h" "$PROJ/$FEED_DIR/harbour-lane-talks.feed.xml"
  printf 'x\n' > "$PROJ/$DELETED_SHARED"; probe "check 14 fires when a deleted shared file comes back" "check 14 — [author-nonfiction] the shared $DELETED_SHARED"; rm -f "$PROJ/$DELETED_SHARED"
  cp "$PROJ/$EDITED_SHARED" "$h"; grep -vF "$SHARED_MARK" "$h" > "$PROJ/$EDITED_SHARED"
  probe "check 14 fires when the edit to a shared file is lost" "check 14 — [author-nonfiction] the author's edit"; cp "$h" "$PROJ/$EDITED_SHARED"
  rm "$PROJ/.agents/skills"; ln -s "$SM_AGENTS_SKILLS_LINK" "$PROJ/.agents/skills"
  probe "check 14 fires when an author's skills link target is replaced" "check 14 — [author-nonfiction] the author's shared agent path .agents/skills"
  rm "$PROJ/.agents/skills"; ln -s ../author-agent-tree "$PROJ/.agents/skills"
  printf '{"mcpServers": {}}\n' > "$PROJ/.claude/mcp_config.json"
  probe "check 14 fires when the retired .claude/mcp_config.json reappears" "check 14 — [author-nonfiction] the author's shared agent path .claude/mcp_config.json"
  rm -f "$PROJ/.claude/mcp_config.json"
  printf '# Recreated entrypoint\n' > "$PROJ/GEMINI.md"
  probe "check 14 fires when a deleted agent entrypoint is recreated" "check 14 — [author-nonfiction] the author's shared agent path GEMINI.md"
  rm "$PROJ/GEMINI.md"
  cp "$PROJ/.codex/config.toml" "$h"; printf '# Replaced settings\n' > "$PROJ/.codex/config.toml"
  probe "check 14 fires when authored Codex settings are replaced" "check 14 — [author-nonfiction] the author's shared agent path .codex/config.toml"
  cp "$h" "$PROJ/.codex/config.toml"
  local agent_root="${AGENT_COPY_ROOT[directory]}"
  cp "$agent_root/AGENTS.md" "$h"; printf '# Overwritten instructions\n' > "$agent_root/AGENTS.md"
  probe "check 16 fires when copy overwrites an existing agent entrypoint" "check 16 — [author-nonfiction] copy changed the author's agent directory path AGENTS.md"
  cp "$h" "$agent_root/AGENTS.md"
  agent_root="${AGENT_COPY_ROOT[link]}"
  rm "$agent_root/.agents"; ln -s .claude "$agent_root/.agents"
  probe "check 16 fires when copy replaces an existing alias" "check 16 — [author-nonfiction] copy changed the author's agent link path .agents"
  rm "$agent_root/.agents"; ln -s .owner-agents "$agent_root/.agents"
  ln -s ../.claude/skills "$agent_root/.owner-agents/skills"
  probe "check 16 fires when copy writes through an existing .agents link" "check 16 — [author-nonfiction] copy wrote .owner-agents/skills into the author's existing agent link"
  rm "$agent_root/.owner-agents/skills"
  agent_root="${AGENT_COPY_ROOT[legacy]}"
  printf '{"mcpServers": {}}\n' > "$agent_root/.claude/mcp_config.json"
  probe "check 16 fires when copy writes .claude/mcp_config.json through the 0.4.1 link" "check 16 — [author-nonfiction] copy wrote .claude/mcp_config.json into the author's existing agent legacy"
  rm -f "$agent_root/.claude/mcp_config.json"
  agent_root="${AGENT_COPY_ROOT[skills-link]}"
  ln -s ../.claude/skills/run-media-workflow "$agent_root/.owner-skills/media"
  probe "check 16 fires when copy writes through an existing .agents/skills link" "check 16 — [author-nonfiction] copy wrote .owner-skills/media into the author's existing agent skills-link"
  rm "$agent_root/.owner-skills/media"
  AGENT_COPY_ARGS[skills-link]='--exclude /.agents'
  probe "check 16 fires when a skills link elsewhere is given an exclude" "check 16 — [author-nonfiction] the pre-copy check gave '--exclude /.agents' for the existing agent skills-link"
  AGENT_COPY_ARGS[skills-link]=''
  AGENT_COPY_ARGS[skills-dir]='--exclude /.agents'
  probe "check 16 fires when a real skills folder excludes the whole .agents" "check 16 — [author-nonfiction] the pre-copy check gave '--exclude /.agents' for the existing agent skills-dir"
  AGENT_COPY_ARGS[skills-dir]='--exclude /.agents/skills'
  MIG_STATUS=1; probe "check 17 fires when the update across v0.4.2 fails" "check 17 — [author-nonfiction] the update across"; MIG_STATUS=0
  mv "$MIG_PROJ/.agents" "$tmp/mig-held"; ln -s .claude "$MIG_PROJ/.agents"
  probe "check 17 fires when the 0.4.1 link survives the update" "check 17 — [author-nonfiction] the migration left .agents as a link"
  rm "$MIG_PROJ/.agents"; mv "$tmp/mig-held" "$MIG_PROJ/.agents"
  cp "$MIG_PROJ/.agents/mcp_config.json" "$h"; printf '{"mcpServers": {}}\n' > "$MIG_PROJ/.agents/mcp_config.json"
  probe "check 17 fires when the author's MCP file is not the one moved" "check 17 — [author-nonfiction] .agents/mcp_config.json is missing or is not"
  cp "$h" "$MIG_PROJ/.agents/mcp_config.json"
  cp "$MIG_LOG" "$h"; sed -i 's/Review and commit: git add -A \.agents .*/Review and commit: git add -A .agents \&\& git status/' "$MIG_LOG"
  probe "check 17 fires when the commit hint leaves out the moved file" "check 17 — [author-nonfiction] the commit hint does not name the moved"
  cp "$h" "$MIG_LOG"
  local gh_held="$MIG_GH_OUT"
  MIG_GH_OUT="${gh_held//https:\/\/github.com\//gh:}"
  probe "check 17 fires when the 'run again' line keeps the gh: shorthand" "check 17 — [author-nonfiction] the 'run again' line passes Copier's gh: shorthand"
  MIG_GH_OUT="${gh_held//git add -A .agents /git add -A .agents .claude/mcp_config.json }"
  probe "check 17 fires when the commit hint names a file that never existed" "check 17 — [author-nonfiction] the commit hint names .claude/mcp_config.json"
  MIG_GH_OUT="$gh_held"
  MIG_AGAIN_DIFF=2; probe "check 18 fires when a second run changes the project" "check 18 — [author-nonfiction] the migration run again changed 2"; MIG_AGAIN_DIFF=0
  MIG_UPD_AGAIN_RAN=true; probe "check 18 fires when a second update reruns the migration" "check 18 — [author-nonfiction] a second update"; MIG_UPD_AGAIN_RAN=false
  MIG_SHAPE_DIFF[otherlink]=".agents"; probe "check 19 fires when the migration touches a link elsewhere" "check 19 — [author-nonfiction] the migration changed a otherlink"; MIG_SHAPE_DIFF[otherlink]=""
  MIG_SHAPE_SAID[textfile]=0; probe "check 19 fires when a skipped shape is not reported" "check 19 — [author-nonfiction] the migration left a textfile .agents alone but did not report it"; MIG_SHAPE_SAID[textfile]=1
  OUT_STATUS=1; probe "check 20 fires when the update over an outside link fails" "check 20 — [author-nonfiction] the update across"; OUT_STATUS=0
  local out_target="$OUT_AFTER_TARGET"
  OUT_AFTER_TARGET="not a link"; probe "check 20 fires when the outside link is not restored" "check 20 — [author-nonfiction] the outside .agents link was not restored"; OUT_AFTER_TARGET="$out_target"
  OUT_HELD_LEFT=true; probe "check 20 fires when the held link is left behind" "check 20 — [author-nonfiction] the update left $SM_OUTSIDE_HELD"; OUT_HELD_LEFT=false
  OUT_DIRTY="D .agents"; probe "check 20 fires when Git sees the link changed" "check 20 — [author-nonfiction] Git sees the outside link changed"; OUT_DIRTY=""
  cp "$OUT_LOG" "$h"; grep -vF 'restored .agents' "$h" > "$OUT_LOG" || true
  probe "check 20 fires when the restore is not printed" "check 20 — [author-nonfiction] the update did not print"; cp "$h" "$OUT_LOG"
  local out_sums="$OUT_SUMS_AFTER"
  OUT_SUMS_AFTER="$OUT_SUMS_AFTER"$'\n''mcp_config.json\tx'; probe "check 20 fires on a write into the outside folder" "check 20 — [author-nonfiction] an update wrote into the folder outside"; OUT_SUMS_AFTER="$out_sums"
  STRAND_HELD=false; probe "check 21 fires when a stopped update does not leave the link held" "check 21 — [author-nonfiction] the update that stopped did not leave"; STRAND_HELD=true
  cp "$STRAND_LOG" "$h"; grep -vF "$SM_OUTSIDE_FIX" "$h" > "$STRAND_LOG" || true
  probe "check 21 fires when a stranded hold does not print its fix" "check 21 — [author-nonfiction] the update that stopped with the link held did not print"; cp "$h" "$STRAND_LOG"
  STRAND_FIXED_DIRTY="?? $SM_OUTSIDE_HELD"; probe "check 21 fires when the printed fix leaves the project dirty" "check 21 — [author-nonfiction] the printed hand fix"; STRAND_FIXED_DIRTY=""
  sed -i 's/agents-outside-link: //' "$STRAND_LOG"
  probe "check 21 fires when the fix's first step does not come from the hold stage" "check 21 — [author-nonfiction] the hold stage did not print the hand fix's first step"; cp "$h" "$STRAND_LOG"
  printf '  If the update stops before it ends, run: %s\n' "$SM_OUTSIDE_FIX" >> "$STRAND_LOG"
  probe "check 21 fires when the message prints the bare mv again" "check 21 — [author-nonfiction] the update printed the bare"; cp "$h" "$STRAND_LOG"
  local crash_status="$CRASH_STATUS" crash_fixed="$CRASH_FIXED" crash_sums="$CRASH_SUMS_AFTER"
  local crash_left="$CRASH_LEFT" crash_standing="$CRASH_STANDING" crash_standing_fixed="$CRASH_STANDING_FIXED"
  CRASH_STATUS=0; probe "check 23 fires when the update meant to stop after its render succeeds" "check 23 — [author-nonfiction] the update meant to stop after its render"; CRASH_STATUS="$crash_status"
  CRASH_HELD=false; probe "check 23 fires when the stop after the render leaves no held link" "check 23 — [author-nonfiction] the update that stopped after its render did not leave"; CRASH_HELD=true
  CRASH_LEFT="a link to $OUT_TARGET"; probe "check 23 fires when the stop puts .agents back" "check 23 — [author-nonfiction] the update that stopped after its render left .agents as a link to"; CRASH_LEFT="$crash_left"
  CRASH_FIXED="a link to $OUT_TARGET; held link left"; probe "check 23 fires when the hand fix leaves the held link" "check 23 — [author-nonfiction] the hand fix, run step by step where the stop left"; CRASH_FIXED="$crash_fixed"
  CRASH_STANDING="absent"; probe "check 23 fires when .agents does not stand again for the second state" "check 23 — [author-nonfiction] git reset --hard on the stopped project left .agents as absent"; CRASH_STANDING="$crash_standing"
  CRASH_STANDING_FIXED="a link to $OUT_TARGET; held link gone (wrote outside)"; probe "check 23 fires when the hand fix writes outside with .agents standing" "check 23 — [author-nonfiction] the hand fix, run step by step with .agents standing"; CRASH_STANDING_FIXED="$crash_standing_fixed"
  CRASH_FIXED_DIRTY="?? $SM_OUTSIDE_HELD"; probe "check 23 fires when the discard leaves the project dirty" "check 23 — [author-nonfiction] discarding the stopped update"; CRASH_FIXED_DIRTY=""
  CRASH_CONTROL_WROTE=false; probe "check 23 fires when the control no longer shows the hazard" "check 23 — [author-nonfiction] the control no longer shows"; CRASH_CONTROL_WROTE=true
  CRASH_SUMS_AFTER="$CRASH_SUMS_AFTER"$'\n'"$SM_OUTSIDE_HELD"$'\t''x'; probe "check 23 fires on a write into the outside folder" "check 23 — [author-nonfiction] the stop after the render, or the hand fix, wrote"; CRASH_SUMS_AFTER="$crash_sums"
  CRASH_FOUND_HELD=false; probe "check 23 fires when a held link beside .agents is not reported" "check 23 — [author-nonfiction] with a held link committed beside an identical .agents, the next update's hold stage"; CRASH_FOUND_HELD=true
  CRASH_FOUND_MOVED=".agents"; probe "check 23 fires when a held link beside .agents makes the update move something" "check 23 — [author-nonfiction] with a held link committed beside an identical .agents, the next update moved"; CRASH_FOUND_MOVED=""
  AGAIN_DIRTY=" M README.md"; probe "check 15 fires when a second update changes a file" "check 15"; AGAIN_DIRTY=""
  # Check 24: the fixture has no release history, so its state is seeded clean, then mutated.
  local v
  REL_TAG=v0.4.6; REL_TO=v0.5.0; REL_VARIANTS="standalone over-author "
  for v in standalone over-author; do
    printf '  %s: git push leaves them behind, but\n' "$REL_MSG_MARK" > "$tmp/rel-$v.log"
    REL_COPY[$v]=0; REL_UPD[$v]=0; REL_LOG[$v]="$tmp/rel-$v.log"; REL_CONF[$v]=""; REL_CLIENTS[$v]="[]"; REL_WANT_CLIENTS[$v]="[]"
    REL_STORE[$v]=repo; REL_WANT[$v]=repo; REL_NEW[$v]=""; REL_MISS[$v]=""; REL_TOUCHED[$v]=""
    REL_AGAIN[$v]=0; REL_DIRTY[$v]=""; REL_HOWTO[$v]=""; REL_SETTINGS[$v]=""; REL_REPORT[$v]=""
    REL_LEARN[$v]=""; REL_REPORT7[$v]=""; REL_REPORT9[$v]=""
  done
  probe_clean "check 24 is quiet on a seeded clean update from the newest earlier release"
  REL_COPY[standalone]=1; probe "check 24 fires when the copy at the earlier release fails" "check 24 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) the copy at v0.4.6 failed"; REL_COPY[standalone]=0
  REL_UPD[over-author]=1; probe "check 24 fires when the update from the earlier release fails" "check 24 — [author-nonfiction] (over-author, v0.4.6 to v0.5.0) the update failed"; REL_UPD[over-author]=0
  REL_CONF[standalone]="README.md.rej"; probe "check 24 fires on a conflict left by that update" "check 24 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) conflict left behind"; REL_CONF[standalone]=""
  REL_CLIENTS[standalone]="[antigravity, codex, gemini-cli, opencode]"; probe "check 24 fires when the update records clients neither record holds" "recorded AGENT_CLIENTS '[antigravity, codex, gemini-cli, opencode]', not '[]'"; REL_CLIENTS[standalone]="[]"
  REL_WANT_CLIENTS[over-author]="[antigravity, codex, gemini-cli, opencode]"; probe "check 24 fires when the update ignores syntek-author's recorded clients (D81)" "check 24 — [author-nonfiction] (over-author, v0.4.6 to v0.5.0) the update recorded AGENT_CLIENTS '[]', not '[antigravity"; REL_WANT_CLIENTS[over-author]="[]"
  REL_STORE[over-author]=repo; REL_WANT[over-author]=external; probe "check 24 fires when the store differs from syntek-author's record" "check 24 — [author-nonfiction] (over-author, v0.4.6 to v0.5.0) the update recorded DATA_STORE 'repo', not 'external'"; REL_WANT[over-author]=repo
  REL_NEW[standalone]="handoffs/CONTEXT.md"; probe "check 24 fires when the update creates a copy-only family path" "created the copy-only family path(s) handoffs/CONTEXT.md"; REL_NEW[standalone]=""
  REL_MISS[standalone]=".claude/syntek-media-dataroot.py"; probe "check 24 fires when media's own file is not delivered" "did not deliver media's own .claude/syntek-media-dataroot.py"; REL_MISS[standalone]=""
  REL_MISS[standalone]="$(KIND=author-nonfiction release_own_files | grep -xF "$SM_GUIDE_START" || true)"
  probe "check 24 fires when media's own guide is not delivered (D84)" "did not deliver media's own $SM_GUIDE_START"; REL_MISS[standalone]=""
  REL_TOUCHED[over-author]=".claude/settings.json"; probe "check 24 fires when the update changes syntek-author's file" "changed what syntek-author's copy wrote: .claude/settings.json"; REL_TOUCHED[over-author]=""
  : > "$tmp/rel-standalone.log"; probe "check 24 fires when _message_after_update is not printed" "check 24 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) the update printed no _message_after_update"
  printf '  %s\n' "$REL_MSG_MARK" > "$tmp/rel-standalone.log"
  REL_DIRTY[standalone]=" M README.md"; probe "check 24 fires when a second update is not a no-op" "check 24 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) a second update was not a no-op"; REL_DIRTY[standalone]=""
  # The crossing assertions (D81, D84), each on its own helper run against inputs written here.
  local rp="$tmp/rel-howto" rb="$tmp/rel-before" rf="$tmp/rel-fp" sb="$tmp/rel-set-before.json" sa="$tmp/rel-set-after.json" g
  mkdir -p "$rp"; : > "$rb"
  for g in $SM_REFRESH_PATHS; do
    [[ "$g" == how-to/* || "$g" == "$REL_GUARD" ]] || continue
    mkdir -p "$(dirname "$rp/$g")"; printf '# %s\n' "$g" > "$rp/$g"
  done
  chmod 755 "$rp/$REL_GUARD"
  for g in $SM_REFRESH_PATHS; do [[ -e "$rp/$g" ]] && printf '%s\t%s\n' "$g" "$(path_fingerprint "$rp/$g")"; done > "$rf"
  REL_HOWTO[standalone]="$(rel_howto_problems "$rp" "$rb" standalone "$rf")"; REL_HOWTO[over-author]="$(rel_howto_problems "$rp" "$rb" over-author "$rf")"
  probe_clean "check 24's how-to assertions are quiet where the update wrote the guide's files, and kept syntek-author's"
  rm "$rp/how-to/src/TEMPLATE-GUIDE/the-data-root.md"; REL_HOWTO[standalone]="$(rel_howto_problems "$rp" "$rb" standalone "$rf")"
  probe "check 24 fires when the update does not write a shared how-to file the project never had (D84)" "check 24 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) under how-to/: how-to/src/TEMPLATE-GUIDE/the-data-root.md was not written"
  REL_HOWTO[standalone]=""; printf '# %s\n' how-to/src/TEMPLATE-GUIDE/the-data-root.md > "$rp/how-to/src/TEMPLATE-GUIDE/the-data-root.md"
  chmod 644 "$rp/$REL_GUARD"; REL_HOWTO[standalone]="$(rel_howto_problems "$rp" "$rb" standalone "$rf")"
  probe "check 24 fires when the guide guard is written without its executable bit (D84)" "check 24 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) under how-to/: $REL_GUARD is not executable"
  REL_HOWTO[standalone]=""; chmod 755 "$rp/$REL_GUARD"
  printf 'x\n' >> "$rp/how-to/CONTEXT.md"; REL_HOWTO[over-author]="$(rel_howto_problems "$rp" "$rb" over-author "$rf")"
  probe "check 24 fires when media's update changes syntek-author's how-to bytes (D84)" "check 24 — [author-nonfiction] (over-author, v0.4.6 to v0.5.0) under how-to/: how-to/CONTEXT.md lost syntek-author's bytes"
  REL_HOWTO[over-author]=""
  printf '{"permissions": {"deny": []}, "hooks": {"PreToolUse": [{"matcher": "Edit", "hooks": [{"type": "command", "command": "x/.claude/syntek-media-dataroot.py guard"}]}]}}\n' > "$sb"
  local good='{"idleCompaction": false, "permissions": {"deny": ["Edit(/how-to/*.md)", "Edit(/how-to/docs/**)", "Edit(/how-to/src/*.md)", "Edit(/how-to/src/TEMPLATE-GUIDE/**)", "Edit(/how-to/workflows/*.md)", "Edit(/how-to/workflows/syntek-*/**)"]}, "hooks": {"SessionStart": [{"matcher": "compact", "hooks": [{"type": "command", "command": "x/.claude/hooks/pre-compact-handoff.sh compacted"}]}], "PreToolUse": [{"matcher": "Edit", "hooks": [{"type": "command", "command": "x/.claude/syntek-media-dataroot.py guard"}]}, {"matcher": "Edit", "hooks": [{"type": "command", "command": "x/.claude/hooks/how-to-read-only.sh"}]}]}}'
  printf '%s\n' "$good" > "$sa"; REL_SETTINGS[standalone]="$(rel_settings_problems "$sb" "$sa")"
  probe_clean "check 24's settings assertions are quiet where the update offered each entry once"
  rset() { python3 -I -c "import json,sys; d=json.loads(sys.argv[1]); $1; open(sys.argv[2], 'w').write(json.dumps(d))" "$good" "$sa"; REL_SETTINGS[standalone]="$(rel_settings_problems "$sb" "$sa")"; }
  rset 'd["idleCompaction"] = True'
  probe "check 24 fires when the update leaves idleCompaction on (D81)" "in .claude/settings.json: idleCompaction is true, not false"
  rset 'd["hooks"]["SessionStart"] = []'
  probe "check 24 fires when the update does not add the SessionStart compact entry (D81)" "in .claude/settings.json: the SessionStart compact entry stands 0 times"
  rset 'd["permissions"]["deny"].append(d["permissions"]["deny"][0])'
  probe "check 24 fires when the guide's denies stand twice (D84, D98)" "in .claude/settings.json: Edit(/how-to/*.md) is denied 2 times"
  rset 'd["permissions"]["deny"].append("Edit(/how-to/**)")'
  probe "check 24 fires when the update leaves the guide's old single deny (D98)" "in .claude/settings.json: Edit(/how-to/**) is still denied 1 times"
  rset 'd["hooks"]["PreToolUse"].pop()'
  probe "check 24 fires when the update does not add the guide guard's entry (D84)" "in .claude/settings.json: the guide guard's PreToolUse entry stands 0 times"
  rset 'd["hooks"]["PreToolUse"].append(d["hooks"]["PreToolUse"][0])'
  probe "check 24 fires when the update adds a data-root guard, which no lane offers (D81)" "in .claude/settings.json: the data-root guard's PreToolUse entries went from 1 to 2"
  unset -f rset; REL_SETTINGS[standalone]=""
  # Over syntek-author, a settings change that is not an offered entry is still a touch.
  local rr="$REL_REPO" rprj="$tmp/rel-touch"; REL_REPO="$tmp/rel-repo"; mkdir -p "$REL_REPO/migrations" "$rprj/.claude"
  printf '{"format": 1, "template": "syntek-media", "settings": {"permissions": {"deny": ["Edit(/how-to/**)"]}}}\n' > "$REL_REPO/$SM_REFRESH_DATA"
  printf '{"model": "opus", "permissions": {"deny": []}}\n' > "$sb"
  printf '{"model": "opus", "permissions": {"deny": ["Edit(/how-to/**)"]}}\n' > "$rprj/.claude/settings.json"
  REL_TOUCHED[over-author]="$(rel_untouch_settings "$rprj" "$sb" ".claude/settings.json")"
  probe_clean "over syntek-author, a settings file that gained only an offered entry is not touched (D81)"
  printf '{"model": "sonnet", "permissions": {"deny": ["Edit(/how-to/**)"]}}\n' > "$rprj/.claude/settings.json"
  REL_TOUCHED[over-author]="$(rel_untouch_settings "$rprj" "$sb" ".claude/settings.json")"
  probe "check 24 fires when media's update changes syntek-author's settings beyond an offered entry (D81)" "changed what syntek-author's copy wrote: .claude/settings.json"
  # D98 (syntek-author D62): the refresh data's supersedes swap of the guide's old deny is an offer too.
  printf '{"format": 1, "template": "syntek-media", "settings": {"permissions": {"deny": []}, "supersedes": %s}}\n' "$SM_REFRESH_SUPERSEDES" > "$REL_REPO/$SM_REFRESH_DATA"
  printf '{"model": "opus", "permissions": {"deny": ["AskUserQuestion", "Edit(/how-to/**)", "Edit(build/**)"]}}\n' > "$sb"
  printf '{"model": "opus", "permissions": {"deny": ["AskUserQuestion", %s, "Edit(build/**)"]}}\n' "$(python3 -I -c 'import json,sys; print(", ".join(json.dumps(r) for r in json.loads(sys.argv[1])[0]["new"]))' "$SM_REFRESH_SUPERSEDES")" > "$rprj/.claude/settings.json"
  REL_TOUCHED[over-author]="$(rel_untouch_settings "$rprj" "$sb" ".claude/settings.json")"
  probe_clean "over syntek-author, the guide deny's swap in place for the six is not a touch (D98)"
  printf '{"model": "opus", "permissions": {"deny": ["AskUserQuestion", "Edit(build/**)", "Edit(/how-to/*.md)"]}}\n' > "$rprj/.claude/settings.json"
  REL_TOUCHED[over-author]="$(rel_untouch_settings "$rprj" "$sb" ".claude/settings.json")"
  probe "check 24 fires when the guide's old deny goes but its six are not put where it stood (D98)" "changed what syntek-author's copy wrote: .claude/settings.json"
  REL_TOUCHED[over-author]=""; REL_REPO="$rr"
  # The crossing report and the update report (D84, D81), on update logs written here.
  local ru="$tmp/rel-update.log" ra="$tmp/rel-again.log" rgood
  rgood="$(printf '\n%s — the user guide\n  This release adds the user guide. Start at\n    %s\n  This script changed nothing. To run it again from the project root:\n%s, 0.5.0 → 0.6.0\n' \
    "$SM_HOWTO_MARK" "$SM_GUIDE_START" "$SM_UPDATE_REPORT_HEAD")"
  rrep() { printf '%s\n' "$1" > "$ru"; printf '%s\n' "${2:-}" > "$ra"; REL_REPORT[standalone]="$(rel_report_problems "$ru" "$ra")"; }
  rrep "$rgood"
  probe_clean "check 24's report assertions are quiet on one crossing report naming the guide, then the update report"
  rrep "$(printf '%s\n' "$rgood" | grep -vF "$SM_HOWTO_MARK")"
  probe "check 24 fires when the crossing update prints no crossing report (D84)" "check 24 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) the crossing update printed the crossing report ('$SM_HOWTO_MARK') 0 time(s), not once"
  rrep "$rgood"$'\n'"$SM_HOWTO_MARK"
  probe "check 24 fires when the crossing report is printed twice (D84)" "printed the crossing report ('$SM_HOWTO_MARK') 2 time(s), not once"
  rrep "$(printf '%s\n' "$rgood" | grep -vxF "    $SM_GUIDE_START")"
  probe "check 24 fires when the crossing report does not name where the guide starts (D84)" "the crossing report does not name where the guide starts, $SM_GUIDE_START"
  rrep "$(printf '%s\n' "$rgood" | grep -vF "$SM_UPDATE_REPORT_HEAD")"
  probe "check 24 fires when no update report follows the crossing report (D81)" "the crossing update printed no update report ('$SM_UPDATE_REPORT_HEAD')"
  rrep "$(printf '%s\n' "$rgood" | grep -vF "$SM_UPDATE_REPORT_HEAD")"$'\n'"If no '$SM_UPDATE_REPORT_HEAD' line appears above, Copier ran no migration"
  probe "check 24 fires when only _message_after_update's quotation of the report head stands (D81)" "the crossing update printed no update report ('$SM_UPDATE_REPORT_HEAD')"
  rrep "$SM_UPDATE_REPORT_HEAD, 0.5.0 → 0.6.0"$'\n'"$(printf '%s\n' "$rgood" | grep -vF "$SM_UPDATE_REPORT_HEAD")"
  probe "check 24 fires when the update report comes before the crossing report (D81)" "came before the crossing report"
  rrep "$rgood" "$SM_HOWTO_MARK — again"
  probe "check 24 fires when the second update prints the crossing report again (D84)" "the second update printed the crossing report again (1 time(s))"
  REL_REPORT[standalone]=""; unset -f rrep
  # Check 25 (D86): the lessons, planted and fingerprinted here, then changed one way each.
  local lp="$tmp/rel-learn" lb lu="$tmp/rel-learn-update.log"
  mkdir -p "$lp/learning"; printf '# CONTEXT.md\n' > "$lp/learning/CONTEXT.md"; printf '@./CONTEXT.md\n' > "$lp/learning/CLAUDE.md"
  rel_plant_lessons "$lp"; lb="$(rel_learning_sums "$lp")"
  printf '  identical  production/src/footage/manifest.toml\n%s update report\n' "$SM_UPDATE_REPORT_HEAD" > "$lu"
  REL_LEARN[over-author]="$(rel_learning_problems "$lb" "$(rel_learning_sums "$lp")" "$lu" first)"
  probe_clean "check 25 is quiet where both updates leave learning/ byte for byte and name nothing there"
  printf 'x\n' >> "$lp/learning/knots/MISSION.md"; REL_LEARN[over-author]="$(rel_learning_problems "$lb" "$(rel_learning_sums "$lp")" "$lu" first)"
  probe "check 25 fires when the update changes a lesson's bytes" "check 25 — [author-nonfiction] (over-author, v0.4.6 to v0.5.0) the first update changed what stands under learning/: learning/knots/MISSION.md (before) learning/knots/MISSION.md (after)"
  rel_plant_lessons "$lp"; rm "$lp/learning/syntek-media/ferry-sound/MISSION.md"; REL_LEARN[over-author]=""
  REL_LEARN[standalone]="$(rel_learning_problems "$lb" "$(rel_learning_sums "$lp")" "$lu" second)"
  probe "check 25 fires when the second update deletes a lesson left from a removed sibling" "check 25 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) the second update changed what stands under learning/: learning/syntek-media/ferry-sound/MISSION.md (before)"
  rel_plant_lessons "$lp"; rm "$lp/learning/CLAUDE.md"
  REL_LEARN[standalone]="$(rel_learning_problems "$lb" "$(rel_learning_sums "$lp")" "$lu" first)"
  probe "check 25 fires when the update deletes syntek-author's learning/ pair" "the first update changed what stands under learning/: learning/CLAUDE.md (before)"
  printf '@./CONTEXT.md\n' > "$lp/learning/CLAUDE.md"
  printf '    refreshed  learning/tide-tables/MISSION.md\n' >> "$lu"
  REL_LEARN[standalone]="$(rel_learning_problems "$lb" "$(rel_learning_sums "$lp")" "$lu" first)"
  probe "check 25 fires when the update reports a path under learning/" "the first update reported a path under learning/: refreshed  learning/tide-tables/MISSION.md"
  REL_LEARN[standalone]=""
  # Check 26 (D86): the v0.7.0 report, on update logs written here, and the footage records.
  local r7="$tmp/rel7-update.log" a7="$tmp/rel7-again.log" g7
  g7="$(printf '%s — syntek-author, the data root and three new skills\n  Where this project holds syntek-author, update it to\n    %s\n  now. It must\n  %s (syntek-author D57).\n  The resolver'"'"'s status lists every mirror file and exits 1 until the\n  footage is filed, so its steps report it.\n  This script changed nothing. To run it again from the project root:\n' \
    "$SM_REPORT_MARK" "$SM_REPORT_AUTHOR_LINE" "$SM_REPORT_LESSON_FLOOR")"
  r7rep() { printf '%s\n' "$1" > "$r7"; printf '%s\n' "${2:-}" > "$a7"; REL_REPORT7[over-author]="$(rel_report7_problems "$r7" "$a7")"; }
  r7rep "$g7"
  probe_clean "check 26 is quiet on one v0.7.0 report, its lines wrapped, and none on the second update"
  r7rep "$(printf '%s\n' "$g7" | grep -vF "$SM_REPORT_MARK")"
  probe "check 26 fires when the crossing update prints no v0.7.0 report" "check 26 — [author-nonfiction] (over-author, v0.4.6 to v0.5.0) the crossing update printed the v0.7.0 report ('$SM_REPORT_MARK') 0 time(s), not once"
  r7rep "$(printf '%s\n' "$g7" | sed "s/^    v0\.9\.1 or later/    v0.9.0 or later/")"
  probe "check 26 fires when the report names another syntek-author floor" "the v0.7.0 report does not give syntek-author's floor"
  r7rep "$(printf '%s\n' "$g7" | sed 's/v0\.8\.0 or later/v0.6.0 or later/')"
  probe "check 26 fires when the report drops the v0.8.0 lesson floor" "the v0.7.0 report does not say that syntek-author must"
  r7rep "$(printf '%s\n' "$g7" | sed 's/exits 1 until the/exits 0 until the/')"
  probe "check 26 fires when the report drops the status line" "the v0.7.0 report does not say that the resolver's status '$SM_REPORT_STATUS_LINE'"
  r7rep "$g7" "$SM_REPORT_MARK — again"
  probe "check 26 fires when the second update prints the v0.7.0 report again" "the second update printed the v0.7.0 report again (1 time(s))"
  unset -f r7rep; REL_REPORT7[over-author]=""
  local fp7="$tmp/rel7-proj" fb7
  mkdir -p "$fp7/production/src/footage/raw"; printf '# manifest\n' > "$fp7/production/src/footage/manifest.toml"
  printf 'clip\n' > "$fp7/$REL_CLIP"; fb7="$(rel_footage_sums "$fp7")"
  printf '[[file]]\n' > "$fp7/$REL_STORAGE"
  f="$(diff <(printf '%s\n' "$fb7") <(rel_footage_sums "$fp7") | grep -E '^>' | cut -f1 | sed 's/^> //' | paste -sd' ' - || true)"
  REL_REPORT7[standalone]="the update changed the footage folder's records: $f (D86: the claim moves and files nothing)"
  probe "check 26 fires when the update writes a storage manifest in the footage folder" "check 26 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) the update changed the footage folder's records: $REL_STORAGE"
  REL_REPORT7[standalone]=""; REL_REPORT7[over-author]=""
  # Check 27 (D89): the v0.9.0 report, on update logs written here, the delivered map and the
  # footage records.
  local r9="$tmp/rel9-update.log" a9="$tmp/rel9-again.log" g9
  g9="$(printf '%s — the footage folder'"'"'s roles (DESIGN.md D89); report only\n\n  Media'"'"'s copy of the data-root tool\n  refuses add of any other role\n  there (exit 2), naming the two.\n\n  Where this project holds syntek-author, its own copy refuses\n  %s later.\n  %s: v0.6.0, and v0.8.0\n  where lessons come from both templates.\n\n  To find any, look in the storage manifest:\n    %s\n\n  This script changed nothing. To run it again, from the project root:\n\n%s, 0.8.0 → 0.9.0\n' \
    "$SM_ROLES_MARK" "$SM_ROLES_AUTHOR_LINE" "$SM_ROLES_FLOOR_LINE" "$SM_ROLES_POINTER_LINE" "$SM_UPDATE_REPORT_HEAD")"
  r9rep() { printf '%s\n' "$1" > "$r9"; printf '%s\n' "${2:-}" > "$a9"; REL_REPORT9[over-author]="$(rel_report9_problems "$r9" "$a9")"; }
  r9rep "$g9"
  probe_clean "check 27 is quiet on one v0.9.0 report, its lines wrapped, before the update report, and none on the second update"
  r9rep "$(printf '%s\n' "$g9" | grep -vF "$SM_ROLES_MARK")"
  probe "check 27 fires when the crossing update prints no v0.9.0 report" "check 27 — [author-nonfiction] (over-author, v0.4.6 to v0.5.0) the crossing update printed the v0.9.0 report ('$SM_ROLES_MARK') 0 time(s), not once"
  r9rep "$(printf '%s\n' "$g9" | sed 's/^  there (exit 2)/  there (exit 1)/')"
  probe "check 27 fires when the report drops the refusal line" "the v0.9.0 report does not say that media's copy '$SM_ROLES_REFUSAL_LINE'"
  r9rep "$(printf '%s\n' "$g9" | sed 's/syntek-author v0\.11\.0 or/syntek-author v0.9.1 or/')"
  probe "check 27 fires when the report names another syntek-author release" "the v0.9.0 report does not say that syntek-author's commands refuse '$SM_ROLES_AUTHOR_LINE'"
  r9rep "$(printf '%s\n' "$g9" | sed 's/combined projects is unchanged/combined projects is now v0.11.0/')"
  probe "check 27 fires when the report drops the unchanged floor" "the v0.9.0 report does not say '$SM_ROLES_FLOOR_LINE'"
  r9rep "$(printf '%s\n' "$g9" | grep -vxF "    $SM_ROLES_POINTER_LINE")"
  probe "check 27 fires when the report drops the storage-manifest pointer" "the v0.9.0 report does not give the storage-manifest pointer"
  r9rep "$SM_UPDATE_REPORT_HEAD, 0.8.0 → 0.9.0"$'\n'"$(printf '%s\n' "$g9" | grep -vF "$SM_UPDATE_REPORT_HEAD")"
  probe "check 27 fires when the update report comes before the v0.9.0 report" "no update report ('$SM_UPDATE_REPORT_HEAD') follows the v0.9.0 report"
  r9rep "$g9" "$SM_ROLES_MARK — again"
  probe "check 27 fires when the second update prints the v0.9.0 report again" "the second update printed the v0.9.0 report again (1 time(s))"
  unset -f r9rep; REL_REPORT9[over-author]=""
  local mp9="$tmp/rel9-map.json" mt9="$SM_ROOT/template/.claude/syntek-media-dataroot.json"
  cp "$mt9" "$mp9"; REL_REPORT9[standalone]="$(rel_map9_problems "$mp9" "$mt9")"
  probe_clean "check 27 is quiet where the delivered map is the template's, D89's"
  python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); d["folders"][0].pop("pull"); json.dump(d, open(sys.argv[1], "w"))' "$mp9"
  REL_REPORT9[standalone]="$(rel_map9_problems "$mp9" "$mt9")"
  probe "check 27 fires when the delivered map leaves the footage folder in a whole pull" "check 27 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) the delivered .claude/syntek-media-dataroot.json is not D89's map"
  REL_REPORT9[standalone]=""
  local fp9="$tmp/rel9-proj" fb9
  mkdir -p "$fp9/production/src/footage/raw"; printf '# manifest\n' > "$fp9/production/src/footage/manifest.toml"
  printf 'clip\n' > "$fp9/$REL_CLIP"; fb9="$(rel_footage_sums "$fp9")"
  printf 'changed\n' > "$fp9/$REL_CLIP"
  f="$(diff <(printf '%s\n' "$fb9") <(rel_footage_sums "$fp9") | grep -E '^>' | cut -f1 | sed 's/^> //' | paste -sd' ' - || true)"
  REL_REPORT9[standalone]="the update changed the footage folder's records: $f (D89: the binding moves and files nothing)"
  probe "check 27 fires when the update changes a clip in the footage folder's mirror" "check 27 — [author-nonfiction] (standalone, v0.4.6 to v0.5.0) the update changed the footage folder's records: $REL_CLIP"
  REL_REPORT9[standalone]=""; REL_REPORT9[over-author]=""
  probe_clean "the fixture's updates keep every promise again once every mutation is undone"
  st_finish "an update that keeps its promises from one that breaks them"
}

if $SELF_TEST; then
  self_test
  exit $?
fi

[[ -f "$SM_ROOT/copier.yml" ]] || die "no copier.yml at $SM_ROOT"
for k in $KINDS; do [[ " $SM_KINDS " == *" $k "* ]] || die "unknown BRAND_KIND: $k"; done
copier_init
bold "▸ $SCRIPT_NAME"
STATUS=0
# Check 24's scratch template repository and syntek-author snapshot, built once for every kind.
REL_BASE="$(sm_mktemp)"
prepare_release_repo "$REL_BASE/rel"
[[ -n "$REL_WHY" ]] && skip_named "update-test check 24 (an update from the newest earlier release)" "$REL_WHY"
resolve_author_dir "$AUTHOR_ARG"
if [[ -n "$REL_REPO" && -n "$SM_AUTHOR_DIR" ]]; then
  sm_snapshot "$SM_AUTHOR_DIR" "$REL_BASE/author" >/dev/null 2>&1 && REL_AUTHOR="$REL_BASE/author" \
    || die "could not snapshot syntek-author at $SM_AUTHOR_DIR"
elif [[ -n "$REL_REPO" ]]; then
  skip_named "update-test check 24 over syntek-author" "no syntek-author tree (pass --author DIR, or set SYNTEK_AUTHOR_DIR)"
fi
for kind in $KINDS; do
  work="$(sm_mktemp)"
  run_flow "$SM_ROOT" "$kind" "$work"
  run_release_flow "$work"
  run_checks
  if [[ ${#FINDINGS[@]} -eq 0 ]]; then
    log "  ✓ $kind — edits kept, examples still gone, publish-log.md recreated, own piece untouched, $TARGET_REL updated; shared files left alone; BRAND_KIND change refused untouched; warning printed; $REMOVE_PLATFORM taken away with exactly its $(wc -w <<< "$REMOVE_WANT") file(s)${FIXTURE_SUMS[*]:+, the show register and saved feed kept}; a second update a no-op; a stop after the render undone by the hand fix, with .agents absent and standing again${REL_VARIANTS:+; updated from $REL_TAG to $REL_TO (${REL_VARIANTS% }) with AGENT_CLIENTS and DATA_STORE recorded as the family defaults give them, no copy-only family path created but the refresh set, and the data-root map, the two scripts and the MEDIA- mode files delivered}"
    sm_rmtree "$work"
  else
    bold "✗ $kind — ${#FINDINGS[@]} finding(s) (work kept in $work; Copier's output in $work/flow.log):"
    print_findings
    # On a CI runner the work directory is gone once the job ends, so show Copier's output here.
    if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
      echo "::group::Copier output for $kind (last 80 lines of flow.log)"
      tail -n 80 "$work/flow.log" 2>/dev/null || true
      echo "::endgroup::"
    fi
    STATUS=1
  fi
done
log ""
[[ "$STATUS" -eq 0 ]] && sm_rmtree "$REL_BASE"
[[ "$STATUS" -eq 0 ]] && { bold "✓ copier update keeps every ownership promise."; exit 0; }
log "  Each promise rests on one copier.yml line: _skip_if_exists for seeds, the copy-only"
log "  _exclude gates for examples and the shared files (DESIGN.md Sections 3.1–3.6), BRAND_KIND's"
log "  validator with _external_data (D14), the gated _exclude lines and _message_before_update (D16)."
exit 1
