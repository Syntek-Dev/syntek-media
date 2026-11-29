@./CONTEXT.md

# CLAUDE.md — toolkit/

Read order: `.claude/CLAUDE.md` → `.claude/MEMORY.md` → this folder's `CONTEXT.md` (imported
above) → this file → `python3 toolkit/media.py <command> --help` for the command you will run.

## Purpose (one line)

Keep the production machinery small, dependable and run through one command, so a master or a
deliverable is one line and a failed render says exactly what failed.

## How to work here

- **Routing:** `cut-for-platform` runs scene stills/render, or `assemble`, `cut`, `encode`, `still-video` and `loudness`,
  web video and silent loops among them, and `feed tag` (it changes a render); `captions` runs
  `extract-audio` and every `captions` action, `captions transcript` included;
  `voiceover` runs `take add` and `footage add --kind generated`; `thumbnail-brief` runs
  `uv run toolkit/card.py render`, then `media.py image` for every still in its deliverable's
  format and `media.py cut … --overlay` for a newsletter's preview GIF; `write-script` runs
  `script time`; `storyboard` runs `boards` before M3, and opens each still by its printed path; `prepare-post` reads `presets`, runs `flags --piece`, and for a self-hosted
  podcast `feed new`, `feed add`, `feed chapters`, `feed check` and `feed write`. The audiobook
  skill, where the project makes audiobooks, runs `audiobook text`, `audiobook master` and
  `audiobook check`. `brand/workflows/03-record-a-design-export/` runs `image` for a show's cover.
  `brand/workflows/01-set-up-the-brand-kit/` runs `tokens` and `card.py check`;
  `brand/workflows/06-check-the-setup/` runs `check --setup`;
  `production/workflows/01-log-source-media/` runs `footage add` and `footage verify`;
  `publishing/workflows/07-refresh-the-platform-specs/` runs `presets --stale-after 183`. Any
  skill may run `where <piece>` to find a piece's files. Title and thumbnail workflows use `score plan/run`;
  `voiceover` runs `voice remix plan/run` in `production/workflows/11-design-character-voices/`.
- **Model:** the mechanical tier for running a command and reporting what it printed; **Opus** for
  any change to a script, the data or a layout
  (`.claude/rules/syntek-media/05-model-allocation.md`).
- **Concrete steps (running a command):**
  1. Run it from the repository root as `python3 toolkit/media.py …` (or `uv run toolkit/card.py
     …` or `uv run toolkit/scene.py …`); never type the ffmpeg command it wraps, because the command carries the preset, the
     overrides, the naming and the verification.
  2. Read what it printed: the probe line, every `FAIL` and every note on an unconfirmed
     (`verify`) value.
  3. Report the exit code with the probe; the author watches or listens before a render counts.
- **Concrete steps (a platform value has changed):** confirm the platform's own words with the
  author, then add an `[[override]]` to `brand/src/platforms/overrides.toml` with its source and
  the date checked, and run `media.py presets <key>` to see it applied; never edit
  `data/platforms.toml` in a project.
- **Concrete steps (changing the machinery):** describe the change and why to the author first;
  keep helper modules standard-library only; dependencies live in pinned PEP 723 scripts,
  `card.py`, `scene.py` and `transcribe.py`. Run `python3 toolkit/media.py --self-test`,
  `uv run toolkit/card.py --self-test`, `uv run toolkit/scene.py --self-test` and
  `python3 toolkit/transcribe.py --self-test` before and after.
- **Concrete steps (a self-hosted podcast's feed):** `feed write` takes `--as-of` always (the
  episode's `pub_date`, the time it is uploaded): at M7 its upload copy goes to the top of
  `publishing/src/renders/`, which no piece owns; once the author reports the feed live,
  `publishing/workflows/06-record-a-publication/` writes the tracked copy with the same
  `--as-of`. A refusal (a changed `podcast:guid`, a GUID gone while its row is not withdrawn, a
  length changed under the same URL) is read, never worked around: the register is corrected.
- **Definition of done:** the command exited 0, its probe was read, and nothing in a renders or
  generated folder was edited by hand.

## Guardrails

- **Minimalism is a feature.** No new dependency, server or framework without the author's
  decision; a module that needs a package is a module that breaks on the next machine.
- **Never edit a render.** Masters, deliverables, card and thumbnail PNGs and takes are generated;
  change the source and render again.
- **Never stream-copy a cut.** `-c copy` cuts on the nearest keyframe; `cut` and `assemble` seek
  before the input and re-encode, so every caption stays on its frame. `assemble` copies only what
  it has just encoded: the join of a long master's sections, each rendered to start on its own
  keyframe, and its final pass, which sets the sound under the picture.
- **Never overwrite outside the output folders.** A path `-o` names may be new; an existing
  script, register, caption file, master copy or design export is never written over. The
  exceptions are a show's tracked feed, which only `feed write -o` replaces, after its
  comparison, and a piece's tracked timing and scene files, which only the command that makes
  each replaces through `-o`, while Git holds the old version committed and unchanged.
- **Identity is for life.** A show's `podcast:guid` and each episode's `guid` are written once by
  `feed new` and `feed add`; never type one by hand, and `feed new --rekey` only while nothing is
  published.
- **Voice planning is offline.** `speak plan` prints requests, characters and calls and creates
  only the takes or trial folder. It and `audiobook text` flag, exit 1, a request whose first five
  characters hold '/', a backslash or a NUL: the ElevenLabs server names the take from them and
  fails the save after the credits are spent. `voice join` reads approved takes by their recorded
  paths; `levels` writes only working JSON, never a tracked copy or a credit rate.
- **Never read what Git ignores.** Each scan lists only what Git tracks or would track; an ignored
  media file is opened only by the path a manifest, register or argument names.
- **A piece's output folders are the toolkit's.** It makes a piece's folder in
  `production/src/renders/`, `production/src/voiceover/generated/` and
  `publishing/src/renders/` when it first writes there; never make one by hand, and never put a
  tracked file in one, where it would never be committed.
- **Fail loudly.** A command that cannot do its job exits 2 naming the missing tool and its install
  hint, or the missing file; it never leaves a partial output behind.
- **One ElevenLabs call from here, and only on approval.** `voice remix run` is the one command
  that calls ElevenLabs, because the MCP server has no remix tool; every take is
  generated by a skill through MCP, after the author's yes, and only named and logged here.
- **Argument lists, never shell strings.** Every ffmpeg call is a `subprocess.run([...])` list, run
  with its working folder set where filtergraph quoting would bite, so a path with spaces or quotes
  is safe in any shell.
- **Never take the whole machine.** Every ffmpeg call runs under a thread cap: `MEDIA_THREADS`
  when it is set, else the CPUs the process may use, held to a cgroup CPU quota where one applies
  and otherwise every CPU but two; run one render at a time. `assemble` gives each of its inputs
  its own decoder threads (two for a video, one for a sound), renders a picture with more open
  inputs than `SECTION_INPUTS` in sections, and names its peak memory on a `memory:` line.

- **Scene review:** `uv run toolkit/scene.py stills <piece> [--size WxH]` prints every first/middle
  still path and box finding. Open each named still and agree the mouths and preview with the author.
  `render <piece> [--size WxH] [--memory-max SIZE]` makes a native master using the shared audio mix;
  it refuses clip/overlay rows and verifies frames, sound length and the edit's loudness target,
  rendering the sound again aiming lower where the AAC encode lifts the true peak over the ceiling.
- **Scene sources:** `real <piece>` reads the shot-list Source column, excluding the scene file.
  It hashes named assets, uses footage-image metadata without opening the mirror, and prints
  findings for missing sources, video or sound. Accept a clean index with
  `-o production/src/scenes/<piece>.real.json`; existing tracked copies must be Git-clean.
- **Capture recovery:** cards and scenes retry Chromium's specific capture failure twice on
  the same page, without advancing a scene frame; exhaustion or another browser error exits 2.
- **Another browser:** `MEDIA_CHROMIUM` is the author's, at user scope: never set, export or
  change it from a session, not even to work round an error. A `card.py` or `scene.py` error
  that names it is reported to the author as printed, with its two fixes (correct it, or unset
  it to use Playwright's own Chromium); never answer it with the install line. A run on it
  prints one note naming the browser; `uv run toolkit/card.py --self-test` proves the browser.

- **Jev scoring:** `score plan INPUT` is offline. Show request and current cost basis, wait,
  then `score run INPUT --approve-call` sends one paid request with a user-scope key. Never
  retry automatically. Outputs go to stdout or a new explicit `-o` JSON, never overwrite.
  Follow `publishing/docs/reference/scoring-options.md`; Jev scores concepts, not pixels.
- **Voice remix:** `voice remix plan NAME --from VOICE --describe TEXT [--text TEXT]` is offline
  and writes nothing; show the request, its one call and its characters (never a rate), wait,
  then `voice remix run … --approve-call`, which prompts by its ask entry. `VOICE` is a voice the
  author owns with consent cleared; the key is the shell's user-scope `ELEVENLABS_API_KEY`. It
  writes `<name>.pNN.mp3` and `<name>.remix.json` into the voice trial, all or none, then its
  credits-log row; a remixed trial is refused. After a failure past the call, add the row it
  prints by hand. Never retry; save the chosen preview through MCP
  `create_voice_from_preview` (`production/docs/reference/character-voices.md`).

## Output & naming

- **Template-owned:** every file here but `local/`; `copier update` replaces them. `local/` is
  the author's own tooling and has its own pair. The modules carry a usage docstring and exit
  codes (0 done or clean, 1 a finding, 2 could not run).
- **Generated (never hand-edit):** masters (`<piece>.master.mp4` or `.wav`) and extracts in
  `production/src/renders/<piece>/`, and card PNGs (`<piece>.<card>.<W>x<H>[.transparent].png`)
  in its cards folder; deliverables
  (`<piece>[--cNN].<platform>-<format>[.burned].<ext>`), thumbnail PNGs, encoded images
  (`<stem>.<platform>-<format>.<ext>`), preview GIFs, captions, stills, a feed episode's audio
  (`<piece>.podcast-feed-audio.mp3`, tagged in place by `feed tag`) and JSON chapters
  (`<piece>.chapters.json`) in `publishing/src/renders/<piece>/`, board stills
  (`<piece>.bNN.board[.kK].<W>x<H>.png`), the contact sheet (`<piece>.boards.html`) and the
  animatic (`<piece>.animatic.toml`, `.mp4`) in `production/src/renders/<piece>/boards/`, and a feed's upload copy
  (`<show>.feed.xml`) at that folder's top; takes (`<piece>.sNN.tN.mp3` or `.pcm`) in
  `production/src/voiceover/generated/<piece>/takes/`, as
  `.claude/rules/syntek-media/08-naming-and-memory.md` Section 1 names them. A name with no
  piece key, such as a footage file's extract or a show cover's encode, stays at its folder's
  top. Where the project makes audiobooks, its folder's generated/ holds the
  chapter chunks (`<piece>.chNN.pNN.txt`), their sidecar (`<piece>.chNN.chunks.toml`, the pause
  after each chunk) and the takes; its renders/ holds the mastered chapters (`<piece>.chNN.mp3`),
  the credits being `ch00` (opening) and `ch99` (closing).
- **Captions go where `-o` says:** `captions align`, `retime`, `rewrap`, `vtt` and `transcript`
  write to the path `-o` names, normally in `publishing/src/captions/`, or else to stdout; an
  existing caption or transcript file there is never overwritten, so the author moves the old
  one aside first.
- **Also writes, on request:** a script's `words` and `estimated_seconds` (`script time --write`),
  a segment or chapter register's take and the credits-log row (`take add`), a manifest row
  (`footage add`), a voice trial's remix previews, record and credits-log row (`voice remix
  run`), and, where the project self-hosts a podcast, a show's register (`feed new`,
  `feed add`, `feed tag`) and its tracked feed (`feed write -o`).
- **New modules:** `media_<area>.py`, standard library only, imported by `media.py` and covered by
  its `--self-test`; never a second command line.
- **Lip sync:** `media.py lipsync <piece>` uses the approved joined voice and plain segment
  `text`, never respellings or request tags. Preserve Rhubarb's native cues and centisecond
  timings, with `soundFile` repository-relative even for linked audio. Rhubarb's fatal exit 1
  becomes exit 2; its dictionary belongs beside its real executable through any link. Missing
  Rhubarb is an optional setup note naming `lipsync`, a broken installed copy a finding.
- **Known-word alignment:** `media.py transcribe <piece>` reads approved segments on the joined
  WAV, prints the words check and writes ignored working timing; `-o` accepts words/check into
  `production/src/timing/`, both committed and unchanged before replacement. Cross-check is on
  by default; `--no-cross-check` records its omission. Only the author runs `transcribe fetch`.
  It runs `MEDIA_TRANSCRIBE_PYTHON`'s interpreter by path where it is set, otherwise offline uv,
  never on a `UV_PYTHON` outside `transcribe.py`'s range.
- **Captions from words:** `captions from-words WORDS --deliverable KEY [--offset TC] [-o SRT]`
  preserves first/last word boundaries, reports short gaps and checks the existing house limits.
- **Cue index:** `cues PIECE [-o FILE]` matches tracked words to beats, boards and lines,
  retains delivery/SFX/music events, and prints enclosing MM:SS board ranges plus exact seconds.
  Link each effect/music event ID through one edit audio row's optional `cue`; its footage
  source and mix supply the event timing. Missing matches or links are findings with null times.
