# CONTEXT.md — toolkit/

The supporting layer that holds the machinery: the one command that turns tracked sources into
masters, deliverables and images (and, where the project self-hosts a podcast, its feed), the one
script that turns a layout into a PNG, the word aligner, the platform data and fallback layouts.
It is minimal: standard-library Python driving ffmpeg and ffprobe, with heavy dependencies in
pinned PEP 723 scripts; no server or web interface. The network is reached deliberately only by
the author's `transcribe fetch`, uv's first package install, and two author-approved paid calls:
`score run` and `voice remix run`. Run it from the repository root;
you do not keep work here (your own tooling goes in `local/`). The rules it serves live in
`.claude/rules/syntek-media/04-toolkit-pipeline.md`; if the two ever disagree, `--help` is right
and the rules file is reported as stale.

## Directory Tree

```text
toolkit/
├── CONTEXT.md          ← this file
├── CLAUDE.md           ← operating rules
├── .gitignore          ← keeps Python's __pycache__/ out of Git
├── media.py            ← the one command: python3 toolkit/media.py <command>; --help lists them all
├── media_common.py     ← shared: TOML, timecodes, presets and the brand's overrides, paths, the ffmpeg runner (thread-capped)
├── media_video.py      ← assemble, cut, encode, frame, still-video
├── media_audio.py      ← extract-audio, loudness, audiobook, take add, voice plans, join, timing
├── media_captions.py   ← captions (check, from-segments, align, retime, rewrap, vtt, transcript, burn) and script time
├── media_repo.py       ← footage, real sources, tokens, flags, check, where
├── media_image.py      ← image, and the GIF pass of cut (a newsletter's preview GIF)
├── media_boards.py     ← boards: the board stills, contact sheet and animatic seen before M3
├── media_score.py      ← offline title/thumbnail requests and approved Jev scoring
├── media_voice.py      ← voice remix: offline plan, one approved ElevenLabs call into a voice trial
├── media_scene.py     ← deterministic frame timing, native mouth sampling and safe zones
├── media_feed.py       ← feed: a self-hosted podcast's register, RSS feed, chapters and file tags
├── card.py             ← HTML and CSS to PNG in headless Chromium (uv run; Playwright 1.64.0, pinned)
├── scene.py            ← deterministic scenes to stills and native masters (pinned Playwright)
├── transcribe.py       ← offline known-word alignment; WhisperX 3.8.6, Python >=3.10,<3.14
├── local/              ← yours: the project's own scripts, data and notes (the pair only ships)
├── data/               ← dated delivery specs and the versioned Jev editorial rubric
└── templates/          ← thumbnail.html and card.html, fallbacks for the brand's two layouts; board.html, boards' page
```

## What's here

- `media.py` — **the only entry point.** Every render, check and register write goes through
  `python3 toolkit/media.py <command>`: probe, presets, script time, assemble, cut, encode, frame,
  boards, image, still-video, extract-audio, captions, loudness, audiobook, take add, speak plan, voice join,
  levels, transcribe, lipsync, cues, real, feed, footage,
  tokens, flags, where, score, voice remix and check. Its `--self-test` writes lavfi clips, a still, screen recordings in the
  shapes Playwright and VHS write (WebM, MP4, animated GIF, none with sound), SRT, TOML, a show
  register and a git repository at run time and exercises every module; a probe that needs
  ffmpeg, or an encoder this ffmpeg lacks, is skipped by name, never passed.
- `media_common.py`, `media_video.py`, `media_audio.py`, `media_captions.py`, `media_repo.py`,
  `media_image.py`, `media_boards.py`, `media_feed.py`, `media_score.py`, `media_voice.py` — the helper modules `media.py` imports. **They have no
  command of their own**; each opens with a docstring saying what it owns.
- **Boards before M3** (`media_boards.py`): `media.py boards <piece>` draws the storyboard at the
  master's size, one still per board through `card.py` on `templates/board.html`, its picture the
  board's first shot (a card's own render, an image framed as `assemble` frames it, a labelled
  frame of logged video, a colour, else a placeholder saying why; a Source outside the assets and
  cards folders is never opened), its On screen cues laid over but on a card; a still per build-up step, the contact sheet `<piece>.boards.html` and, where a board moves or
  builds up, the animatic, through `assemble -o`, all in `production/src/renders/<piece>/boards/`.
  Nothing later reads them; each still is opened by the path it printed.
- **The brand's own channels** (sites, blogs and newsletters): web video is `cut` or `encode` to a
  `website.*` or `blog.*` key; a silent loop is a cut whose table sets `audio_tracks = 0`, and gets
  no sound track; every still (a poster, a share, featured or preview image, a show's cover) is
  `image`, from a `card.py` render, a design export or a video's frame at `--at`, into the
  table's format (JPEG, PNG, WebP or AVIF); a newsletter's preview GIF is `cut` to its GIF table
  with a `--overlay` rendered by `card.py render --transparent`, and plays only as many times as
  fit its `max_seconds`.
- **A self-hosted podcast** (`feed`, where the project self-hosts one): `feed new` opens a show's
  register in the show registers' folder, with its `podcast:guid` written once; `feed add` gives
  each episode its row and GUID; `feed tag` writes the episode's tags, chapters and cover into
  its feed audio (encoded untagged at M5 with `encode`); `feed chapters` writes its JSON chapters;
  `feed check` proves the register offline; `feed write --as-of` writes the RSS feed the author
  uploads. Nothing is fetched or posted.
- `card.py` — renders a thumbnail or card layout at a deliverable's exact size with the
  safe-zone variables set on `:root`, aborting every outside request, and checks a layout against
  the contract: tokens linked and resolving, brand fonts loading, `@dsCard`, the kit's own index line, on line 1 of a
  preview. **A script with a dependency**, declared inline (PEP 723) and pinned, so
  `uv run toolkit/card.py` fetches Playwright for itself and installs nothing globally.
  **The browser** is Playwright's own Chromium, the reference, unless `MEDIA_CHROMIUM`, set by
  the author at user scope, names another Chromium-based browser by absolute path or command
  name; `card.py` and `scene.py` then print one note naming it, and a value that does not
  resolve, or a browser that will not start, is exit 2 naming the variable, never the install
  line. The audits clear it, and nothing promises another browser's pixels match the reference.
- `transcribe.py` — WhisperX 3.8.6 aligns approved segment words on the joined voice; the heard-word
  cross-check runs by default. `media.py transcribe` runs `MEDIA_TRANSCRIBE_PYTHON`'s interpreter
  by path where it is set, otherwise offline uv, never on a `UV_PYTHON` outside `transcribe.py`'s
  range. Only the author runs `transcribe fetch` once; the worker's self-test
  needs no dependency. Working words/check files land in the piece's ignored timing folder;
  accepted tracked copies are written together through `-o`, both Git-clean for replacement.
- **Lip sync:** `media.py lipsync <piece>` runs CPU Rhubarb on the joined voice with plain
  segment text. It preserves native mouth cues and writes repository-relative `soundFile`,
  first to working timing JSON, then to an accepted tracked mouth file through `-o`. Keep the
  dictionary beside the executable's real path; a version check alone cannot prove readiness.
  Review its centisecond estimates at `M4.stills`.
- **Cue index:** `media.py cues <piece>` connects tracked words to beats, boards, lines and
  delivery/SFX/music events. Effect/music events take their source and mix from audio rows
  linked by `cue`; it prints enclosing MM:SS boards and exact seconds, then accepts JSON through `-o`.
- **Real-source index:** `media.py real <piece>` hashes shot-list assets and text captures and
  uses a footage image's manifest hash without opening the mirror. It prints names, hashes and
  findings, writes working JSON in the piece's timing folder, and accepts the tracked index
  through `-o`; video and sound are findings. Sources are never copied or searched for.
- `scene.py` runs the tracked scene with `runpy.run_path`, writes its page afresh and uses one
  browser for stills or a native master. `media_scene.py` computes frame state in Python, including
  sprite mouths, movement and anchor responses. Still paths and box findings are printed for review.
  Rendering uses the accepted joined voice and assemble's shared audio mix; `--memory-max` or
  `MEDIA_MEMORY_MAX` caps heavy renders where the user service manager is available.
- `data/platforms.toml` — the template's platform data, refreshed by `copier update`; the
  brand's confirmed corrections are `[[override]]` tables in `brand/src/platforms/overrides.toml`,
  which every command applies and prints.
- `templates/` — the layouts a piece copies only where the brand has no
  `brand/src/design-system/previews/thumbnail.html` or
  `brand/src/design-system/previews/card.html` of its own.
- `local/` — **the author's own tooling**, author-owned: the template ships only its pair and
  `copier update` never touches what you put there. Nothing in the toolkit reads it; a script
  there runs without a permission prompt wherever `.claude/settings.json` allows the toolkit's own,
  as the seeded one does.
- **Exit codes, everywhere:** 0 done and verified, or clean; 1 a finding, or an output that failed
  its verification; 2 could not run (bad arguments, a missing input, a missing tool named with its
  install hint, or the tool itself failed).
- **Outputs go to a renders or generated folder** (`production/src/renders/`,
  `publishing/src/renders/`, `production/src/voiceover/generated/` and the audiobook folder's,
  where the project makes audiobooks), a piece's into a folder named for it there
  (`production/src/renders/<piece>/`, `publishing/src/renders/<piece>/` and
  `production/src/voiceover/generated/<piece>/takes/`), picked from the leading piece key of the
  file's name; a name with no piece key stays at the folder's top, and the audiobook folder's
  stay flat. Nothing is written elsewhere unless `-o` names a path, and nothing outside those
  folders is ever overwritten but the tracked files named below. `captions align`, `retime`,
  `rewrap`, `vtt` and `transcript` write to the path `-o` names, or else to stdout, because
  their home, `publishing/src/captions/`, is tracked; so does `feed write`, whose tracked home is
  the show registers' folder. A piece's timing and scene data is written first as a working copy
  in its `production/src/renders/<piece>/timing/`, and in `production/src/timing/` or
  `production/src/scenes/` only where `-o` names the file.
- **The tracked files the toolkit replaces, and only these:** a show's tracked feed,
  `<show>.feed.xml` beside its register, written only by `feed write -o` once the author reports
  the feed live, after its GUID comparison passes, through a temporary file renamed over it; and
  a piece's tracked timing and scene files, which only the command that makes each replaces,
  with `-o` naming it, only while Git reports no uncommitted change to it (an uncommitted change,
  an untracked copy or a project outside a Git work tree is refused, exit 2, changing nothing),
  through a temporary file renamed over it. The registers it writes (`take add`, `footage add`,
  and `feed new`, `feed add` and `feed tag` for a show's register) are edited line by line, and a
  value the author set is never rewritten, except that `take add` resets a re-rolled segment's
  `status` and `archived`.
- **Nothing here reads a file Git ignores.** `flags` and the large-file scan of `check` list only
  what Git tracks or would track; `footage verify`, `take add` and `audiobook` open an ignored
  media file only by the path a manifest, register or argument names, and print its name and hash,
  never its content. `where <piece>` lists a piece's tracked files and names its ignored
  per-piece folders, saying whether each exists, never listing what is inside. Outside a git
  work tree every file is read.
- **Nothing here spends without approval.** `voice remix run` is the one command that calls
  ElevenLabs, and `score run` the one that calls Jev; each sends one request only
  with `--approve-call` and a user-scope key from the shell, never written or printed. `take add`
  names and logs a file a skill has already generated with the author's yes.

`media.py score plan/run` evaluates title–thumbnail text options with the versioned
`data/packaging-score.toml` rubric. Plan is offline; run is one author-approved paid request.
Project rubric copies and dated platform/surface guidance keep later evaluations current;
results retain uncertainty and never approve an image or package.

`media.py voice remix plan/run` remixes a voice the author owns into a voice trial, for a
character's voice. Plan is offline and writes nothing; run is one author-approved request whose
previews, record and credits-log row it writes; saving a preview stays on MCP.

## Cross-references

- `.claude/rules/syntek-media/04-toolkit-pipeline.md` — the pipeline, every command's arguments
  and exits, and what the toolkit needs.
- `.claude/rules/syntek-media/08-naming-and-memory.md` — the names every output takes.
- `brand/workflows/06-check-the-setup/` — `media.py check --setup` before the first spend.
- `production/docs/reference/edit-decision-lists.md` — the edit decision list `assemble` reads.
- `production/docs/reference/sound-and-loudness.md` — the loudness targets `loudness` and
  `assemble` meet.
- `publishing/docs/reference/captions.md` — the caption limits, the four timing routes and the
  published transcript.
- `publishing/docs/reference/platform-specs.md` — how `data/platforms.toml` is read.
- `publishing/docs/reference/thumbnails.md` — the images `card.py` lays out and `image` encodes,
  and the preview GIF.
- The website, blog and newsletter guides, and the podcast-feed guide, where the project publishes
  to those channels or self-hosts a podcast — each in `publishing/docs/reference/`.
