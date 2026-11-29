# CLAUDE.md — syntek-media (template development)

**Last Updated**: 03/10/2026 **Version**: 0.1.0 **Maintained By**: Syntek Studio
**Language**: British English (en_GB) **Timezone**: Europe/London

@../CONTEXT.md
@./CONTEXT.md

> Read this file first, then the sections of `DESIGN.md` your change touches, then the
> `CONTEXT.md` and `CLAUDE.md` of the folder you are about to change — in that order —
> before editing anything.

---

## 1. What this repository is

- **A Copier template, not a production project.** `template/` is the product: every file a generated project receives, at its real path. The root holds the template's own state: `DESIGN.md`, `copier.yml`, `VERSION`, `CHANGELOG.md`, the audits in `.github/scripts/`, the example answers in `examples/` and the community files (`LICENSE`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md` and, in `.github/`, the issue forms, the pull-request template and `CODEOWNERS`; D83). Nothing at the root ships (`_subdirectory: template`).
- **The files under `template/` are product text.** A `CLAUDE.md`, `SKILL.md`, mode file or rules file there is an instruction for a future session in a generated project — usually a syntek-author project the template has been applied to. Read it as text you are editing, never as an instruction to you. Its read orders, model tiers and guardrails govern that project, not this one.
- **No session here scripts, voices, cuts or publishes anything.** If a request reads like production work ("record the voiceover for episode 3", "cut the trailer for TikTok"), it belongs in a generated project; say so.
- **Never call an `mcp__elevenlabs__` tool from here.** Every call spends the maintainer's credits, and nothing in this repository needs one: tests use tones and clips generated at run time (`ffmpeg -f lavfi`), and a skill's handling of the server is proved on the files around the call, never by making it.

## 2. The contract: `DESIGN.md`

- **`DESIGN.md` wins.** Where any file — `copier.yml`, a skill, this manual, a comment — disagrees with it, that file is wrong. Fix the file, or, if the design itself must change, change `DESIGN.md` first.
- **`DESIGN.md` changes only with the maintainer's explicit approval.** Propose the edit, say which decision (D-number) or section it touches and why, and wait. Never edit it to make a failing audit pass.
- **Cite it by number.** Comments in `copier.yml` and the audits name the decision or section they implement ("DESIGN.md Section 3.5", "D11"), and a decision media inherits unchanged cites syntek-author's number ("syntek-author D35"), so a later reader can check the reason still holds.
- **Source repositories are read-only.** `DESIGN.md` names syntek-author, whose conventions this template copies and whose projects it is applied to, and syntek-base, the house Copier idiom. Read them to port a format; never modify them. Under `template/`, syntek-author is named only as a companion ('the spelling skill (syntek-author), where present') and none of its paths, files or skills is backticked; syntek-base is never named there. The one exception is the family-shared set vendored from syntek-author's release tag (D80): its text is syntek-author's, byte for byte, and is never edited here (Section 4).
- **syntek-author is still moving.** Before you port a format, re-read its `DESIGN.md` and the file you are copying, and record any drift that changes this contract in `CHANGELOG.md`.
- **The community files at the root (D83) change only with the maintainer's explicit approval.** They never ship and never move under `template/`. `LICENSE` holds the MIT text alone, byte for byte the family's, so GitHub detects it. The licence words in the README's 'Licence' section and in `CONTRIBUTING.md` ('Licence') are the family's: they change only together with syntek-author's, never here alone. `community-files.sh` checks the set (Section 8).

## 3. Dev isolation

Claude Code loads a nested `.claude/skills/` the first time a session reads a file beneath it, and nested `CLAUDE.md` files on demand. Without isolation, opening `template/` would load the product's skills and manuals into this session, where they would fire on description match and steer template development as if it were a production project.

- **Layer 1 — `.claude/settings.json` denies `Skill(<name>)` for every skill under `template/.claude/skills/`**, the thirteen of DESIGN.md Section 5.1, then the seven family-shared skills of Section 5.3 (D80), in that order. An unqualified deny also blocks the nested `template:<name>` form.
- **Layer 2 — `skillOverrides` sets each of the same twenty `"off"`**, so it is not even listed: a deny refuses a skill, but leaves it in the session's skill list.
- **Layer 3 — `claudeMdExcludes`** keeps `template/**/CLAUDE.md` and everything under `template/.claude/` out of this session's memory.
- **Never invoke a template skill.** If one appears invocable (listed as `template:<name>`, or offered for files under `template/`), the deny list has a gap: stop and report it rather than using it.
- **Adding a skill to the template means adding its deny line and its `skillOverrides` entry.** That is a change to this repository's permission settings, so it is the maintainer's to make or approve; propose the exact lines.
- **Codex and Antigravity:** root `AGENTS.md` and `GEMINI.md` route to this development manual;
  `.agents/` is a real folder, never a link (D76), holding only its pair, and `skills -> ../.claude/skills` only if this tree ever has skills; never the product's. The development
  `.codex/config.toml` sets no `CLAUDE.md` fallback and no skill rule: Codex 0.160.1 honours `[[skills.config]]` only from user config and `-c`, matched on each `SKILL.md`. Start Codex at the root; under `template/` it finds the product skills and the product `AGENTS.md` (`.codex/CLAUDE.md` gives the user-level rule). Product manuals remain source text in every client (D73).
- `.github/scripts/dev-isolation.sh` proves the Claude layers and the native client isolation on every push.

## 4. Token discipline

Every file under `template/` is rendered (`_templates_suffix: ""`) with the house delimiters, chosen because none occurs in any source text:

| Form | Meaning |
|---|---|
| `<% NAME %>` | A variable: a question key from `copier.yml` |
| `<: if X :>…<: endif :>` | A block |
| `<~ … ~>` | A comment (never rendered) |

- **Registered tokens** are the question keys in `copier.yml` (every top-level `UPPER_SNAKE` key) plus `_copier_operation`, `_copier_answers` and `_copier_conf`. Under `template/`, nothing else may appear inside a delimiter. `check-template-tokens.sh` scans `template/` only and derives the set from `copier.yml`, so only questions may be top-level `UPPER_SNAKE` keys there. `copier.yml`'s own messages, validators and defaults may also read Copier's names (`_external_data`, `_folder_name`, `UNSET`), as the family-shared questions block does (D80), but `_external_data` only in D14's three places (Section 7.6).
- **Identity and locale tokens may appear anywhere:** `BRAND_NAME`, `BRAND_SLUG`, `OWNER_NAME`, `OWNER_FIRST_NAME`, `DATE`, `TIMEZONE`, but in media's chapters under `template/how-to/src/TEMPLATE-GUIDE/syntek-media/`, which hold no delimiter and no header (D84, DESIGN.md Section 6.18).
- **Variant tokens and `<: if :>` blocks appear only in the spine set** (DESIGN.md Section 2): the root spine (`.claude/rules/syntek-media/*.md` and `.copier-answers.syntek-media.yml`); the copy-only shared paths (fifty since 0.6.0, fifty-four since 0.13.0, D11, D80, D84, D98); every seed and seed-once example; and **index files**. Variant tokens are `BRAND_KIND`, `PLATFORMS`, `MEDIA_KINDS`, `BRAND_DESCRIPTION`, `AUDIENCE_TEST`, `SEED_EXAMPLES`, `MODEL_MECHANICAL` and every later answer.
- **An index file** is a `CONTEXT.md` or `CLAUDE.md` whose folder is an ancestor of a gated path. It wraps each row, tree line or cross-reference that names a gated path in `<: if GATE :>…<: endif :>`, where `GATE` is the exact string of DESIGN.md Section 3.5 — the same string `copier.yml` negates for that path — or names the path only in prose. It never gates a row on `SEED_EXAMPLES` and never names an example path (D43).
- **Every other shipped file is shared and byte-identical** in every render that ships it. Put a brand-kind difference in a mode file and a platform or media-kind difference in a gated file, never in a conditional. A shared or mode file never backticks a path or skill gated by `PLATFORMS` or `MEDIA_KINDS`: it names it in prose ("the audiobook folder, where the project makes audiobooks"), or the line carries `<!-- doc-references: variant-only -->`. `byte-identity.sh` enforces this.
- **A multiselect is a list.** Gate with `'tiktok' in PLATFORMS`, never `PLATFORMS == 'tiktok'`; render it with `<% PLATFORMS | join(', ') %>`, never a loop variable inside `<% %>` (the token audit rejects lower-case names), or one gated line per item.
- **Vendored family files are never edited** (D80). Their bytes are syntek-author's release tag's, recorded in the root `family-shared.json`. Three of them, `template/.codex/config.toml`, `template/.gemini/settings.json` and `template/opencode.json`, carry syntek-author's own tokens on the family-shared questions by design: never 'fix' them. Every other vendored file, and the 'rules-web-tools' block, holds no delimiter, D84's fourteen among them; the 'questions' block in `copier.yml` uses them as any question's validator does, and the 'migrations' and 'update' blocks, and the `baseline` task transcribed from the tag, use Copier's own `_copier_python`, `_copier_conf` and `_stage` in `copier.yml`, outside `template/`. A change goes to syntek-author first and arrives with its next tag (7.9).
- **Never put a token inside `_…_` emphasis.** Prettier rewrites the underscores and the token stops rendering.
- **Never write a delimiter you do not mean.** HTML, CSS, TOML, SRT and ffmpeg filter strings may hold `{{` and `{%` freely, because the house delimiters differ, but never `<%`, `<:` or `<~`. A guide that must show one wraps it in `<: raw :>…<: endraw :>`; otherwise rephrase.

## 5. Personal data never enters `template/`

- **Never under `template/` or in `examples/`:** a real brand's or person's name (use `<%BRAND_NAME%>`, `<%OWNER_NAME%>` and `<%OWNER_FIRST_NAME%>`), channel handles and URLs, platform account IDs, ElevenLabs voice IDs and API keys, Claude Design links, follower or view counts, prices, credentials, absolute paths, syntek-base's name, or project state written into a skill.
- **Examples use invented brands and people only:** Harbour Lane Studio, Morgan Example and Robin Example, syntek-author's own inventions, so a combined render tells one story. Never fabricate a statistic, quotation, testimonial, endorsement, platform rule or limit: use a clearly marked placeholder and a `VERIFY` flag.
- **`template/` ships no binary** — no audio, video, image or font. A layout is HTML and CSS; a fixture is generated at run time.
- **Seeds ship empty of entries** — headings, writing rules and the seeded-stub banner in Markdown, header comments only in TOML, `AUTHOR TO CONFIRM` slots in the brand seeds. A seed cut from a real project is a one-way door: once it exists in a generated project no update can correct it.
- `scrub.sh` fails the build on a hit. A hit is fixed at the source, never allow-listed. It also flags any run of seven or more digits (write a bitrate as `8M`, never in full) and a currency sign before a figure.

## 6. House formats (the owner is `DESIGN.md`; this is the checklist)

- **Every directory under `template/` has a `CONTEXT.md` and `CLAUDE.md` pair**, except syntek-author's exceptions (`build/`, `.git/`, `audio/`, `__pycache__/`, `node_modules/`, `.claude/rules/`, the inside of each skill folder, each `drafts/` and each `.base/`), the template root (`CONTEXT.md` only), and media's own (D42): each `generated/`, `renders/` and `raw/` folder carries only its `README.md`, and a folder inside one carries nothing at all (D64). The `.agents/` folder carries no pair (D76), and the learning folder ships nothing and carries no pair (D86): `media-teach` writes only its topics there, at run time, and never a pair, in media's folder or a topic; since 0.5.0 `handoffs/`, `.claude/hooks/` and `.gemini/` carry the family's pairs, vendored (D42, D80), and since 0.6.0 so do the five containers of the user guide, `how-to/`, `how-to/docs/`, `how-to/src/`, `how-to/src/TEMPLATE-GUIDE/` and `how-to/workflows/`, and since 0.13.0 the owner's two, `how-to/src/project/` and `how-to/workflows/local/`, which ship their pair only (D98); media's own pairs sit under them, in each `syntek-media/` folder and each procedure folder (D42, D84). Every piece folder carries its own pair.
- **Metadata header** on guides, rules, STEPS, CHECKLIST and seeds: `**Last Updated**: <%DATE%> **Version**: 0.1.0 **Maintained By**: <%OWNER_NAME%>`, then `**Language**: British English (en_GB)`. Media's chapters under `how-to/src/TEMPLATE-GUIDE/syntek-media/` carry no header and no delimiter at all (DESIGN.md Section 6.18).
- **Workflow folders** hold `CONTEXT.md`, `CLAUDE.md`, `STEPS.md` and `CHECKLIST.md`, with routing frontmatter (`workflow`, `phase`, `skills`, `model`; no `agent` key). STEPS steps open `> **Skill:** … · **Guide:** …` and end `_Substantive._` or `_Mechanical._`; CHECKLIST items end ` · _opus_` or ` · _sonnet_`. Every CHECKLIST's `> **See**` line names its guide and the ladder gate it serves, as `M2 (briefed → scripted)`, or the fixed gate-less form of DESIGN.md D17. A how-to procedure under `how-to/workflows/syntek-media/` takes `skills: []` and that gate-less form (DESIGN.md Section 4.4).
- **Guides** follow DESIGN.md Section 4.3 (54–82 lines; `skills:` lists only skills that ship whenever the guide does). **Skills** follow DESIGN.md Section 5, moded skills carry the mode paragraph verbatim, and mode files use the four H2s of D7.
- **Cite a workflow by its full folder name** (`production/workflows/02-make-a-voiceover/`), never by its number alone (D32).
- **Companions are named, never shipped** (D10): unbackticked, never in `skills:`, always 'the spelling skill (syntek-author), where present'. The four former companions `grilling`, `grill-with-docs`, `handoff` and `wayfinder` ship since 0.5.0 as family-shared skills (D80), with `grill-me`, `to-questionnaire` and `wait-what`: name them as 'the `grill-with-docs` skill, where present' (they are copy-only, so a project lacks one where its owner deleted it, or where no update script has run on Python 3.14 since it was made before 0.5.0), never in `skills:`, and put media's routing in their `MEDIA-<KIND>.md` mode files.
- **Every instructional `.md` stays within 300 lines** (D31); `src/` artefacts and `README.md` are exempt, but the chapters of `how-to/src/` are instructional and capped (D31 as D84 amends it).
- **Media's chapters** (`how-to/src/TEMPLATE-GUIDE/syntek-media/NN-kebab-title.md`, numbered from 01, frozen) follow DESIGN.md Section 6.18 and Section 4.4: plain English for the owner, one sentence per line, at most 300 lines though under `src/`, no header, no delimiter and no gated path in backticks; they end with 'Where the rules live' and then 'Next', and stay clean under syntek-author's `make lint` and `make flags` with `SCOPE=how-to/src` (`coexist-test.sh` check 24). They explain and route, never restate a rule, and never touch the three shared chapters beside them, which are syntek-author's bytes.
- **Locale:** en_GB, single quotation marks, DD/MM/YYYY in prose, `DD-MM-YYYY` in filenames, timecodes `HH:MM:SS.mmm`, "Section 3.2" and never the section sign.

## 7. How to change the template

Each recipe ends the same way: run the audits (Section 8) and add a `CHANGELOG.md` entry under `[Unreleased]`.

- **Check every new name first.** A new top-level folder, `.claude/` path, skill folder or rules file is checked against `.github/scripts/syntek-author-names.txt` before it is written. A copy over a syntek-author project stops on a collision, but an update does not: it overwrites syntek-author's file and leaves conflict markers in it (DESIGN.md Section 10).

**7.1 Add a skill.**

1. Add its row to DESIGN.md Section 5 (approved first, Section 2 above). A name in `syntek-author-names.txt` is refused (D27). A family-shared skill is never added or written here: it arrives with a syntek-author tag (7.9).
2. Write `template/.claude/skills/<name>/SKILL.md` to the conformance rules of DESIGN.md Section 5. A moded skill gets one mode file per brand kind (7.2).
3. A gated skill gets one `_exclude` line in its block of `copier.yml`: `"<: if not (GATE) :>/.claude/skills/<name><: endif :>"`.
4. Add its row to `template/.claude/rules/syntek-media/02-skills.md` Section 3, wrapped in its gate, and to the skill catalogue in `.github/scripts/_common.sh`.
5. Propose its `Skill(<name>)` deny line and its `"<name>": "off"` `skillOverrides` entry for the root `.claude/settings.json` and its line in the user-level Codex recipe of `.codex/CLAUDE.md` (Section 3).
6. If it runs or teaches a toolkit command (`media.py`, `card.py`, `scene.py`, ffmpeg or `git lfs`), add its folder to rules 04's `paths` globs (D87) in one change, in all three places: the frontmatter of `template/.claude/rules/syntek-media/04-toolkit-pipeline.md`, its transcription in DESIGN.md Section 4.1 (approved first) and `SM_RULE_PATHS_04` in `_common.sh`. The list is one superset, never gated; `shipped-seeds.sh` check 37 catches a dead glob, never a missing one, and holds the frontmatter to `SM_RULE_PATHS_04`, but no audit reads DESIGN.md's copy: compare it by hand.

**7.2 Add or remove a mode file.** Write `BUSINESS.md`, `FICTION.md` or `NONFICTION.md` beside the `SKILL.md` with the four H2s (beside a family-shared skill, `MEDIA-BUSINESS.md`, `MEDIA-FICTION.md` or `MEDIA-NONFICTION.md`, routing only: D7 as D80 amends it), then regenerate the block of `copier.yml` between the `BEGIN`/`END generated mode excludes` markers:

```bash
bash .github/scripts/gen-mode-excludes.sh
bash .github/scripts/gen-mode-excludes.sh --check
```

Never type a line in that block; `--check` fails CI when the block and the files disagree.

**7.3 Add a gated path.**

1. Add the path and its gate to DESIGN.md Section 3.5 (and its layer table in Section 4.3).
2. Add one line to the right block of `copier.yml`: `"<: if not (GATE) :>/path<: endif :>"`, `GATE` copied verbatim, its item single-quoted and with no parentheses inside it. A membership test on `PLATFORMS` or `MEDIA_KINDS` needs no `BRAND_KIND` test (D15); a gate on a list question hidden by `when:` does, because a hidden question keeps its default in the render context.
3. Wrap every index row, tree line and cross-reference that names the path in `<: if GATE :>…<: endif :>`, or name it in prose.
4. If the path is also a seed or an example, it needs its gate line **and** its seed or seed-once line.
5. If the path is a `src/` folder the toolkit reads or writes, or a workflow, guide or skill that runs or teaches a toolkit command, add it to rules 04's globs as 7.1 step 6 says, ungated: a glob for a path a render lacks matches nothing (D87).

Never negate anything back in under a gated directory except a README-only output folder's own
`README.md` (D42), with that negation above every gated line (D19, Sections 3.5 and 10).
Copier obeys the last matching pattern, so a negation below a shut gate would reopen its path.
`shipped-seeds.sh` check 16 checks the order; `shipped-brands.sh` check 12 checks the renders.

**7.4 Add a workflow.** Numbers are frozen and append-only, unique within a layer across every brand kind, platform and media kind (D32). Take the next unused number, write all four files, add the row to the layer's `workflows/CLAUDE.md` table and `workflows/CONTEXT.md` (gated if the workflow is), and gate the folder in `copier.yml` if it is gated. Cite it everywhere by its full folder name. A how-to procedure takes the next unused number in `how-to/workflows/syntek-media/` (from 01, frozen and append-only), its four files, its row in that folder's `CLAUDE.md` table and its tree line in its `CONTEXT.md`, and its row in `_common.sh`'s catalogue; it is never gated (DESIGN.md Section 4.4, D84). If its steps run or teach a toolkit command beyond `presets`, add its slug to rules 04's globs as `*-<slug>`, with a layer workflow's `workflows/local/` twin (7.1, step 6); `shipped-seeds.sh` check 37 fails on a layer workflow that names the toolkit and that no glob matches.

**7.5 Add a seed.** Add it to DESIGN.md Section 3.1 and to `_skip_if_exists` in `copier.yml`, **anchored with a leading slash** (an unanchored name matches at every depth and would freeze template-owned files of the same name). Ship it empty of entries. A gated seed also needs its `_exclude` line. **Never stop shipping a seed** without a migration that preserves it first: a seed the template drops is deleted from every project on its next update, filled in or not. **A shared root file, once shipped, is never removed from `template/` or renamed, and neither of its two lines in `copier.yml` is ever deleted** (D11, DESIGN.md Section 10).

**7.6 Add a question.** Add it to DESIGN.md Section 2 and to `copier.yml` in its group: an `UPPER_SNAKE` key, `>-` help written to the person answering, a validator as `<: if bad :>message<: endif :>`, and `when:` with its `BRAND_KIND` test if it is hidden for some kinds. A default must never open a gate in a render that hides the question, and `_external_data` is read in D14's three places only, as D80 widens it and D81 corrects its text: `BRAND_KIND`'s validator; the family-shared questions block's own defaults and validators, syntek-author's bytes, which read the project's previous answers and syntek-author's recorded `DATA_*` and `DATA_PROVIDER` answers and, since 0.6.0, its `AGENT_CLIENTS`, `CODEX_MODEL`, `GEMINI_MODEL` and `OPENCODE_*` answers; and `_message_after_update`, which compares the new answers with syntek-author's record, never with `prev`. Never in a file body, a computed value, an `_exclude` gate or `_message_before_update`; from syntek-author's answers file media reads only those keys, and whether the file exists. The family-shared questions are syntek-author's block, byte for byte between its marker lines: never add a question inside it. Then add a row to the questions table in `README.md` and the key to all three `examples/*.answers.yml`.

**7.7 Rename or move a folder.** Do not, if it can hold author work: names and numbers are frozen. If a release must, it ships a version-keyed migration in the same commit (`copier.yml`, under `_migrations`, has the house shape). The same applies when a release changes what a seed must contain, or stops shipping one. Every migration is version-keyed, with two stated exceptions, each unversioned so that it runs on every update: D76's `agents-outside-link.py` hold/restore pair, at the top of `_migrations`, and D81's family 'update' entry, which runs `migrations/family-update.py` and closes `_migrations`. Never add another unversioned entry without the maintainer's approval and a DESIGN.md decision.

**7.8 Add a platform or a media kind.**

1. Its value and label in `choices` (DESIGN.md Section 2 and `copier.yml`), and in a brand kind's default only where every project of that kind should have it.
2. Its gated paths (7.3): for a platform, its profile seed `brand/src/platforms/<platform>.md` (also a seed line, 7.5) and its guide `publishing/docs/reference/<platform>.md`; for a media kind, its guide in `scripts/docs/reference/` and anything that serves only it.
3. Its tables in `toolkit/data/platforms.toml`, each with `checked`, `source` and `verify`: limits live there, never as numbers in a guide (D26).
4. Its line in `_message_before_update`, naming every file removing it deletes, workflows by full folder name (D16).
5. Its row in `README.md`'s platforms or media-kinds table, and its rows in `_common.sh`'s path catalogue.
6. Turn it on in at least one `examples/*.answers.yml`, so the three still cover every value, and check that it appears in the `all` renders and not in the `minimal` ones.
7. Every guide, workflow, skill or `src/` folder it adds that runs or teaches a toolkit command goes into rules 04's globs (7.1, step 6), a guide with its `docs/project/` twin.

**7.9 Adopt a new syntek-author tag (the family-shared set, D80).** Change `DESIGN.md` first: D80 and D81 name the tag media vendors from.

1. Re-read the tag's `DESIGN.md`, its `family-shared.json` and its release notes for media. Take each entry and block with `git show <tag>:<path>` from a clean clone, byte for byte, under media's names (`syntek-media` for `<template>`); never edit one.
2. A new family path gets its `copier.yml` lines (7.5, 7.3) and its `_common.sh` rows; `SM_FAMILY_SHARED` lists every vendored file and `SM_FAMILY_BLOCKS` every block, and `SM_FAMILY_DEFERRED` stays empty. Transcribe the `baseline` task from the tag's `copier.yml` into `SM_BASELINE_TASK`, line for line (`shipped-seeds.sh` check 30), and bring the refresh lists of `_common.sh` and `migrations/family-refresh.json` to the tag's: `coexist-test.sh` check 22 compares the family lists with the tag's own refresh data.
3. Bump `SM_FAMILY_RELEASE` in `_common.sh` and `SYNTEK_AUTHOR_TAG` in the workflow together, with the names refresh (Section 9).
4. Write the record: `bash .github/scripts/shipped-seeds.sh --write-manifest`, never a hand edit of `family-shared.json`. `coexist-test.sh` check 22 then holds it to the tag's own, entry by entry. Run `migrations/family-update.py --self-test` on Python 3.14 (`run-all.sh` runs it with the other vendored self-tests).
5. Re-read every media text that describes vendored bytes, and correct each clause the new tag makes untrue (D85): the README's 'Updating a project', its 'Migrations' paragraph included, `migrations/CONTEXT.md` and the bridge (`template/.claude/syntek-media-agents.md`).

## 8. Before you commit

- **Run the audits.** All of them, or at least those your change touches:

  ```bash
  bash .github/scripts/run-all.sh --author ../syntek-author
  ```

  `generate-all.sh` renders every brand kind and profile from a copy of the working tree; `shipped-brands.sh <tree>` checks one rendered tree. A change to `copier.yml`, a gate or a seed is not done until a render proves it. The summary keeps `PASS`, `FINDINGS`, `ERROR` and `SKIP` apart, names each SKIP on a row of its own and counts them (D81): read the count, never the exit code alone.
- **The audits need Python 3.14.** `_common.sh` sets `UV_PYTHON` to `python3` where it is unset and refuses an older `python3` or `UV_PYTHON` with exit 2, so every Copier the audits run, and the family scripts inside it, runs on 3.14 (D81).
- **`--author` names a clean clone of syntek-author at the tag media vendors from** (`SYNTEK_AUTHOR_TAG` in the workflow, now `v0.13.0`): a working tree that has moved past it fails `coexist-test.sh` checks 20 (the frozen names) and 22 (the manifest) on drift, not on a fault of media's. The renders over syntek-author, the over-author half of `update-test.sh` check 24 and `coexist-test.sh` need it; without one they report SKIP, which is never a pass. `coexist-test.sh` check 24 also SKIPs, named, where the `--author` tree is older than v0.6.0 or `make` is missing.
- **`update-test.sh` check 24 needs this repository's release tags**, so it SKIPs in a clone made without them. It updates from the newest tag older than `VERSION`, so its crossing assertions for a release run only once `VERSION` names that release, and are gated off, quietly, before.
- **Never edit an audit script, or `_common.sh`, while an audit that sources it is running.** Bash reads a script as it runs and each audit sources `_common.sh` when it starts, so an edit mid-run changes what the rest of the run executes, and its result proves neither version: wait for the run to end, then edit and run it again.
- **Never commit rendered output, audio, video or images.** Renders go to a temporary directory and stay there; fixtures are generated at run time (`ffmpeg -f lavfi …`).
- **Commit only when the maintainer asks**, on a branch, with a `CHANGELOG.md` entry.

## 9. Releasing

- `VERSION` and `CHANGELOG.md` move together; the release is tagged `vX.Y.Z`. `copier copy` takes the latest tag, so unreleased work is rendered with `--vcs-ref=HEAD`.
- **Never tag a release while `coexist-test.sh` reports SKIP** (D27). Run it against a clean clone of syntek-author at `SYNTEK_AUTHOR_TAG` and see it pass; `run-all.sh`'s summary names and counts every SKIP (D81), and a release waits until none of them is `coexist-test.sh`'s (WhisperX and a missing Chromium are named, never a pass, but do not hold a tag).
- **Refresh the frozen names when syntek-author has moved:** `bash .github/scripts/coexist-test.sh --refresh-names --author DIR` rewrites `syntek-author-names.txt`; bump `SYNTEK_AUTHOR_TAG` in `.github/workflows/audit-template.yml` and `SM_FAMILY_RELEASE` in `_common.sh` to the same release, in one commit with the vendoring (7.9) and the names refresh (D81, D85). Re-check every new name against media's paths before anything else.
- **`family-shared.json` follows the family's release rule** (syntek-author D48): `v` + `VERSION` on the release commit and on the tagged one. On the release commit, bump `VERSION` first, then run `bash .github/scripts/shipped-seeds.sh --write-manifest`, which records `v` + `VERSION`. The first commit after the tag runs it again, which records `unreleased`; until then `shipped-seeds.sh` check 23 fails.
- **Every release entry in `CHANGELOG.md` names the syntek-author baseline** its coexist test passed against: the commit, and the date it was read.
- A migration is keyed to the release its change shipped in, never the release somebody noticed. The two exceptions run on every update and are keyed to none: D76's outside-link pair (`migrations/agents-outside-link.py`) and D81's family 'update' entry (`migrations/family-update.py`).
- **Every shown copy and update command runs Copier as `uvx --python '>=3.14' copier`, quoted** (D3, D81): left to itself `uvx` may run Copier on an older Python, where the family scripts do nothing, and unquoted the shell reads `>` as a redirection. Updates of generated projects also need `-a .copier-answers.syntek-media.yml` (D3); every instruction that shows an update command says so, and gives it with Git's housekeeping off (the five `GIT_CONFIG_*` variables of `README.md` 'Updating a project') or beside a sentence that says to add them. A comment, or a line that points with 'see', 'gives' or 'shows' to a section giving the protected form, may show it bare, in either respect. DESIGN.md Section 7's `docs-pairing.sh` check 20 (D81) holds the quoted `--python` form of this rule, and honours the pointer exemption, over the renders and every file of this repository outside `template/` that Git holds or would add, but never `CHANGELOG.md` or `.github/scripts/`; the `-a` and housekeeping half is for the author of each instruction to keep.
