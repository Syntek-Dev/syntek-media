# <%BRAND_NAME%>

> <%BRAND_DESCRIPTION%>

<: if BRAND_KIND == 'business' :>The video and audio of <%BRAND_NAME%>, a business: social video, recorded talks and explainers,
made by <%OWNER_NAME%> from plain files under Git, with a coding agent as a production partner.
<: endif :><: if BRAND_KIND == 'author-fiction' :>The video and audio of <%BRAND_NAME%>, a novelist's brand: book trailers, audiobooks and author
socials, made by <%OWNER_NAME%> from plain files under Git, with a coding agent as a production partner.
<: endif :><: if BRAND_KIND == 'author-nonfiction' :>The video and audio of <%BRAND_NAME%>, a non-fiction author's brand: talks, a podcast, audiobooks
and author socials, made by <%OWNER_NAME%> from plain files under Git, with a coding agent as a
production partner.
<: endif :>Generated from the syntek-media template on <%DATE%>.

---

## Overview

- **Brand:** <%BRAND_NAME%>
- **Brand kind:** <%BRAND_KIND%>
- **Platforms:** <% PLATFORMS | join(', ') %>
- **Media kinds:** <% MEDIA_KINDS | join(', ') %>
- **Owner:** <%OWNER_NAME%>
- **Audience test:** <%AUDIENCE_TEST%>

The brief above is a starting point. The working version, kept current by every update, is the
brand section of `.claude/rules/syntek-media/01-layout-and-routing.md`, and the running state
(release cadence, the next publish date, where each piece stands) is in `.claude/MEMORY.md`.

---

## How the repository is laid out

| Folder | Kind | Holds |
|---|---|---|
| `brand/` | production | The brand kit: design tokens, preview cards and the thumbnail and card layouts, design exports, the spoken voice, and one profile per platform |
| `scripts/` | production | The pieces: one folder per piece with its brief, script or transcript, storyboard and shot list |
| `production/` | production | Source media and its manifest, voiceover, edit decision lists, cards, timing and scene files<: if 'audiobook' in MEDIA_KINDS :>, audiobook chapters<: endif :>, the rights register and the credits log |
| `publishing/` | production | Cut-down plans, captions, thumbnails, post packages, the schedule and the publish log |
| `toolkit/` | supporting | The command line every render runs through, the platform data and the fallback layouts |
| `.claude/` | config | Claude Code's manual, rules, memory, settings and skills |
| `how-to/` | reference | The user guide: chapters, guides and step-by-step procedures (updating, recovering a stopped update, adding a coding-agent client); read-only and put back by every update, but for `how-to/src/project/` and `how-to/workflows/local/`, your own chapters and procedures |

The guide starts at `how-to/src/TEMPLATE-GUIDE/syntek-media/01-overview.md`.
Each production layer has `docs/` (guides), `src/` (the work) and `workflows/` (step-by-step
procedures). Every folder carries a `CONTEXT.md` (what is here) and a `CLAUDE.md` (how to work
here). The full map is `CONTEXT.md`.

---

## The production loop

Each piece (a short, an explainer, a talk, a trailer, an episode, an audiobook) climbs one
ladder, and you decide every step:

1. **Brief.** You and Claude settle what the piece is for, who it is for, its hook, its call to action, what it must disclose and what it needs to clear.
2. **Script, or recording.** Claude drafts a script written for the ear, or brings in a recording you made and transcribes it<: if 'audiobook' in MEDIA_KINDS :>, or, for an audiobook, plans its chapters and credits instead<: endif :>; you approve it.
3. **Storyboard.** Every spoken line gets a picture, and every shot a source.
4. **Voice and footage.** Claude makes a voiceover only when you ask, after telling you what it will cost; your footage is logged, never moved.
5. **Master.** The toolkit assembles the master from tracked files; you watch or hear it through.
6. **Cut-downs and captions.** One cut per platform, each verified against that platform's specification, with captions burned in or alongside.
7. **Thumbnail and post.** Claude prepares the post package and the schedule row; you post, then tell Claude the link for the publish log.

A piece moves up only when its gate passes and you say so. The gates are in
`scripts/docs/reference/the-piece-ladder.md`, and the rules behind them in
`.claude/rules/syntek-media/03-production-ethics.md`.

---

## Producing

```sh
python3 toolkit/media.py --help                 # every command, with its arguments
python3 toolkit/media.py check --setup          # what this machine still needs, before the first spend
python3 toolkit/media.py script time scripts/src/pieces/<piece>/script.md
python3 toolkit/media.py assemble production/src/edits/<piece>.toml
python3 toolkit/media.py cut <master> --deliverable <platform>.<format> --in <start> --out <end>
python3 toolkit/media.py captions check <captions>.srt --script <script or transcript>
python3 toolkit/media.py flags                  # every AUTHOR TO CONFIRM and VERIFY still open
uv run toolkit/card.py render <layout>.html --deliverable <platform>.<format>
python3 toolkit/media.py image <png or render> --deliverable <platform>.<format>   # JPEG, WebP, AVIF, posters
<: if 'podcast' in PLATFORMS :>python3 toolkit/media.py feed check <show>           # a self-hosted show's register and feed, offline
<: endif :>```

Renders are generated: never edit one by hand; change the source and render again. Masters,
deliverables and generated audio are ignored by Git, and source footage lives in external
storage, listed in `production/src/footage/manifest.toml`. An approved voiceover take cannot be
made again, so archive it when you approve it.
Where the project keeps its binary files under a data root (`DATA_STORE` `external`), that
storage is the machine's data root: `python3 toolkit/media.py footage verify` warns of each
logged file not yet filed there, and Claude files it, when you say so, with the `add` of
`.claude/syntek-media-dataroot.py`, as footage or an approved take only. Under `repo` nothing
is filed, and footage still never enters Git.
Each piece's output has its own ignored folder in `production/src/renders/`,
`production/src/voiceover/generated/` (takes in its takes subfolder) and
`publishing/src/renders/`. Tracked timing and scene files stay flat under the piece's name in
`production/src/timing/` and `production/src/scenes/`. `python3 toolkit/media.py where <piece>`
lists its tracked files and names its output folders without listing their contents.

**Audio** comes from ElevenLabs, through an MCP server named `elevenlabs` that you add once at
user scope; the project's `.mcp.json` names no ElevenLabs server, and your API key never enters
the repository. The server's base path must contain this project, or speech-to-text refuses every
file in it. The exact command is in `production/docs/reference/elevenlabs.md`. One call is made
directly: `python3 toolkit/media.py voice remix run`, which designs a character's voice from your
own cloned voice (`production/workflows/11-design-character-voices/`), reads the same key from
your shell and asks before it runs.

**Requirements:** `git` 2.31 or later; Python 3.14 or later (the toolkit, the hooks and every
update need it); `ffmpeg` and `ffprobe` built with libass, x264 and mp3lame; `uv`, for Copier on
3.14 (`uvx --python '>=3.14' copier`) and for `toolkit/card.py`, with Playwright's Chromium
(`uv run --with playwright==1.64.0 playwright install chromium`, or a system browser bundle at
the same revision, as on NixOS); `git-lfs`, if you keep large design exports; and `espeak-ng`
(optional, for a scratch voice track). `check --setup` reports each one. To draw cards and
scenes with another Chromium-based browser, name it with `MEDIA_CHROMIUM` at user scope, as an
absolute path or a command on PATH: `check --setup` says which browser they will use, a run on
it says so, and Playwright's own Chromium stays the reference. Optional lip sync needs Rhubarb Lip Sync 1.14.0, unzipped with its resources at user
scope and linked onto PATH; `lipsync` checks its dictionary beside the real executable.
Optional word alignment uses WhisperX 3.8.6 in `toolkit/transcribe.py`, which needs a Python
from 3.10 to 3.13 kept beside 3.14: name its interpreter's path with `MEDIA_TRANSCRIBE_PYTHON`
at user scope, or let offline uv find one; never activate its environment where Claude Code
runs. Run `python3 toolkit/media.py transcribe
fetch` once yourself for its English weights, tokenizer data and cross-check model; skills never
fetch models. Author-edited data stays TOML; tool-written timing is finite JSON.

---

## Working with Claude Code

- Open Claude Code at the root of this repository. `.claude/CLAUDE.md` and the template's rules
  load automatically.
- Say what you want in plain words ('brief a 30-second short on the new opening hours', 'cut this
  for every platform', 'caption the talk') and the skill for that job runs; a request no skill
  matches, or 'what's next?', goes to the `run-media-workflow` skill, which finds the procedure.
  Skills can also be called by name, such as `/write-script`.
- Three skills are for the craft around the pieces: `media-research` reads about making and
  publishing media at the primary source, `media-tone` reviews the tone of what a piece says or
  shows and changes only what you accept, and `media-teach` gives lessons in a media craft, tool
  or platform. They run beside the research, tone and teach skills (syntek-author), where
  present. Lessons are text only, kept in a learning folder at the project root (in its
  syntek-media folder where another template stands beside this one); practice clips and
  renders stay outside the repository.
- Claude never spends credits unasked: it states the characters, the calls and the estimated
  credits, and waits for your yes to the batch; the calls then run without a prompt each.
- Claude never posts. It prepares each post and its schedule row; you post.
- Anything Claude cannot settle on its own is left in the text as an `AUTHOR TO CONFIRM` or
  `VERIFY` flag. `python3 toolkit/media.py flags` lists them.
- When a session grows long, Claude writes a handoff and stops, rather than compacting: the
  session hooks in `.claude/hooks/` warn as the window fills and block automatic compaction.
  Run `/clear` and continue from the handoff in `handoffs/`.
- The user guide in `how-to/` is read-only: Claude reads it and never edits it, and every update
  puts it back. Start at `how-to/src/TEMPLATE-GUIDE/syntek-media/01-overview.md`; a procedure
  there, such as updating, is run step by step with its checklist open. Its two folders of
  yours, `how-to/src/project/` and `how-to/workflows/local/`, take your own chapters and
  procedures, and a procedure there with a template procedure's slug replaces it.
- Two MCP servers ship with the project, keyless: `scrapling` fetches web pages, and asks
  before each of its browser tools; `code-review-graph` maps the repository's code. The rules
  say how each is used (`.claude/rules/syntek-media/06-global-rules.md` Section 13).

---

## Conventions

- British English (en_GB); single quotation marks; dates DD/MM/YYYY; 24-hour time; timecodes
  HH:MM:SS.mmm.
- Write 'Section 3.2', never the section sign.
- In `src/` folders, one sentence per line; a script is one spoken sentence per line.
- A piece is named `NNN-kebab-title` (`003-why-the-ferry-runs-late`), and every file about it
  starts with that name.

---

## Updating from the template

The template improves over time. To take its changes, commit or stash your own work first, then:

```sh
GIT_CONFIG_COUNT=2 GIT_CONFIG_KEY_0=gc.auto GIT_CONFIG_VALUE_0=0 GIT_CONFIG_KEY_1=maintenance.auto GIT_CONFIG_VALUE_1=false \
  uvx --python '>=3.14' copier update --trust -a .copier-answers.syntek-media.yml
git diff                  # review every change before committing
```

`--python '>=3.14'` runs Copier on Python 3.14 or later, which the update report needs: left to
itself, `uvx` may run Copier on an older Python it already has. Keep the quotes, or the shell
reads `>` as a redirection. The five `GIT_CONFIG_*` variables (bash, zsh and other POSIX shells)
turn Git's background housekeeping off for that one command, which can otherwise stop an update
with `OSError: [Errno 39] Directory not empty`; give them to every update command below too.
Never commit what such an update left: `how-to/workflows/syntek-media/05-recover-a-stopped-update/`
gives the recovery, as does syntek-media's own `README.md`, 'Updating a project'. The steps,
with every command: `how-to/workflows/syntek-media/04-update-the-template/`.

Copier may print a `MissingFileWarning` about `.copier-answers.syntek-media.yml`. It is expected
and harmless: the template reads your previous answers so it can refuse a changed `BRAND_KIND`.
Where syntek-author has not been applied, it may print a second one, about syntek-author's answers
file: harmless too, because the template reads that file only to keep the two templates'
data-root answers in step.

- **What updates:** the template's own files: the rules in `.claude/rules/syntek-media/`, the
  skills, the reference guides, the template workflows, the toolkit and its platform data, and
  media's part of the user guide, put back where it differs.
- **What never changes:** your work, and the files seeded for you once: the registers and logs,
  the footage manifest, the design tokens and preview cards, the voice file and the platform
  profiles. If you delete one of those seeds, the update brings back an empty one.
- **Some shared files are written once and never again:** this README, `CONTEXT.md`,
  `.gitignore`, `.claude/CLAUDE.md`, `.claude/CONTEXT.md`, `.claude/MEMORY.md`, the
  `.claude/skills/` pair, and each coding client's entrypoint and settings (apart from the two
  MCP servers below). An update never touches them otherwise, and one you delete stays
  deleted. If you delete the worked example, it stays deleted too.
- **The family-shared files** (the seven family-shared skills, the hooks in `.claude/hooks/`,
  the `handoffs/` pair and the shared files of `how-to/`) are replaced by an update while you
  have not changed them, written where the project never had them, and kept and reported where
  you edited them, except under `how-to/`, which every full update puts back, but for your two
  folders there, `how-to/src/project/` and `how-to/workflows/local/`.
  `.claude/settings.json`, `.mcp.json` and the recorded clients' MCP files gain
  the listed entries and the two MCP servers once each, never one you removed.
- **Anything else new in a later release** (another shared file, or a settings entry not in the
  list) does not reach this project on its own: take it by hand from a fresh copy, as
  `.claude/syntek-media-agents.md` ('Enabling an existing project') says.
- **Never edit the rules in `.claude/rules/syntek-media/`**, or any other file the template owns:
  the next update overwrites the edit or turns it into a conflict. Put your own rules under
  'Project-specific rules' in `.claude/CLAUDE.md`, your own guides in a layer's `docs/project/`,
  and your own procedures in its `workflows/local/`.
- **Never edit `.copier-answers.syntek-media.yml` by hand.** To change an answer, give it to the
  update; the brand section of the rules follows it on its own:

  ```sh
  uvx --python '>=3.14' copier update --trust -a .copier-answers.syntek-media.yml --data AUDIENCE_TEST='…'
  ```

- **`BRAND_KIND` never changes.** An update refuses a different brand kind and touches nothing; a
  different brand kind is a new project.

### Removing a platform or a media kind deletes its files

Removing a platform from `PLATFORMS`, or a media kind from `MEDIA_KINDS`, on an update deletes
**every file it generated, including seeds you have filled in**. Git keeps the last committed
copy, but copy out anything you still need and commit before you run the update. Files you
created yourself are never deleted. A list answer replaces the whole list:
`--data 'PLATFORMS=[youtube, podcast]'` removes every platform not named. In this project:

<: if 'youtube' in PLATFORMS :>- Without `youtube`: `brand/src/platforms/youtube.md` (your profile) and
  `publishing/docs/reference/youtube.md` are deleted.
<: endif :><: if 'tiktok' in PLATFORMS :>- Without `tiktok`: `brand/src/platforms/tiktok.md` (your profile) and
  `publishing/docs/reference/tiktok.md` are deleted.
<: endif :><: if 'instagram' in PLATFORMS :>- Without `instagram`: `brand/src/platforms/instagram.md` (your profile) and
  `publishing/docs/reference/instagram.md` are deleted.
<: endif :><: if 'linkedin' in PLATFORMS :>- Without `linkedin`: `brand/src/platforms/linkedin.md` (your profile) and
  `publishing/docs/reference/linkedin.md` are deleted.
<: endif :><: if 'facebook' in PLATFORMS :>- Without `facebook`: `brand/src/platforms/facebook.md` (your profile) and
  `publishing/docs/reference/facebook.md` are deleted.
<: endif :><: if 'podcast' in PLATFORMS :>- Without `podcast` among the platforms: `brand/src/platforms/podcast.md` (your profile),
  `publishing/docs/reference/podcast.md`, `publishing/docs/reference/podcast-feed.md`,
  `publishing/workflows/08-publish-the-podcast-feed/` and the pair of `publishing/src/podcast/`
  are deleted; your show registers and saved feeds stay.
<: endif :><: if 'website' in PLATFORMS :>- Without `website`: `brand/src/platforms/website.md` (your profile, its sites and their
  agreements) and `publishing/docs/reference/website.md` are deleted.
<: endif :><: if 'blog' in PLATFORMS :>- Without `blog`: `brand/src/platforms/blog.md` (your profile) and
  `publishing/docs/reference/blog.md` are deleted.
<: endif :><: if 'newsletter' in PLATFORMS :>- Without `newsletter`: `brand/src/platforms/newsletter.md` (your profile, its lists) and
  `publishing/docs/reference/newsletter.md` are deleted.
<: endif :><: if 'audiobook' in MEDIA_KINDS :>- Without `audiobook`: the `narrate-audiobook` skill, `production/src/audiobook/` (its pair
  and the README files of its generated and renders folders; your chapter registers stay),
  `production/workflows/05-narrate-an-audiobook/`, `production/workflows/06-master-an-audiobook/`
  and `production/docs/reference/audiobook-narration.md` are deleted.
<: endif :><: if 'podcast' in MEDIA_KINDS :>- Without `podcast` among the media kinds: `scripts/docs/reference/podcast-episodes.md` and
  `production/workflows/04-master-a-podcast-episode/` are deleted.
<: endif :><: if 'trailer' in MEDIA_KINDS :>- Without `trailer`: `scripts/docs/reference/trailers.md` is deleted.
<: endif :><: if 'short-video' in MEDIA_KINDS :>- Without `short-video`: `scripts/docs/reference/short-video.md` is deleted.
<: endif :><: if 'long-video' in MEDIA_KINDS :>- Without `long-video`: `scripts/docs/reference/long-video.md` is deleted.
<: endif :><: if 'voiceover' in MEDIA_KINDS :>- Without `voiceover`: `scripts/docs/reference/standalone-voiceovers.md` is deleted; the
  `voiceover` skill and its workflow stay.
<: endif :>
**After any change of platforms or media kinds, edit by hand the files that describe them**,
because Copier never rewrites them: this README, `CONTEXT.md`, Section 1 of `.claude/CLAUDE.md`,
and any rows for a removed platform in `brand/src/platforms/overrides.toml`. The brand section of
the rules updates itself.

Scene pieces use `production/docs/reference/scenes-as-code.md` and
`production/workflows/10-animate-a-scene/`: review first/middle board stills with
`uv run toolkit/scene.py stills`, then render each aspect natively with `scene.py render`.
The kit computes every frame in Python; Playwright draws only local brand art and indexed
captures. `--memory-max SIZE` or user-scope `MEDIA_MEMORY_MAX` optionally caps assemble and
scene renders under systemd with swap disabled; other runs report that they are uncapped.
No scene command calls a generation API.

## Other coding agents

Codex, Gemini CLI, Antigravity and OpenCode read the same rules, skills and memory as Claude
Code, through `.claude/syntek-media-agents.md`, the shared read order and client setup. Each
client's files ship only for the clients chosen when the project was generated, and the model
each uses is in `.claude/rules/syntek-media/05-model-allocation.md`.
<: if 'codex' in AGENT_CLIENTS or 'opencode' in AGENT_CLIENTS :>`AGENTS.md` routes Codex and OpenCode to the bridge.
<: endif :><: if 'gemini-cli' in AGENT_CLIENTS or 'antigravity' in AGENT_CLIENTS :>`GEMINI.md` routes Gemini CLI and Antigravity to the bridge.
<: endif :><: if AGENT_CLIENTS | length > 0 :>`.agents/` is a real folder whose `skills` link exposes the one skill tree in `.claude/skills/`.
<: endif :>
After the first copy, run `python3 .claude/syntek-media-permissions.py --write` once: it passes
the asks and denies of `.claude/settings.json` to the other clients' settings files, which
cannot read Claude Code's, and it is the only way the MCP asks reach Gemini CLI and OpenCode
(and the voice remix asks OpenCode). The same production rules, work tiers and spending approval apply in every client,
and a client's permission is never your approval.

The entrypoints and client settings are copy-only shared paths. Updates preserve edits and
deletions and never add a client file, but they add the two MCP servers once to a recorded
client's existing MCP file (OpenCode's and Gemini CLI's after `--write`). To add a client, follow
`how-to/workflows/syntek-media/06-enable-a-coding-agent-client/` beside the bridge's
temporary-generation setup, and copy only missing files. Preserve existing settings,
entrypoints, real directories and differently targeted links; agree integration with the owner.
