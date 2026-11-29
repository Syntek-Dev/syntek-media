# CONTEXT.md — <%BRAND_SLUG%>/

<: if BRAND_KIND == 'business' :>The production repository for the video and audio of <%BRAND_NAME%>, a business.
<: endif :><: if BRAND_KIND == 'author-fiction' :>The production repository for the video and audio of <%BRAND_NAME%>, a novelist's brand.
<: endif :><: if BRAND_KIND == 'author-nonfiction' :>The production repository for the video and audio of <%BRAND_NAME%>, a non-fiction author's brand.
<: endif :>The deliverables are finished video and audio, made from plain files: every file in a `src/` folder
is part of a piece, or the plans, registers and source records behind it. The brand brief lives
in `.claude/rules/syntek-media/01-layout-and-routing.md` Section 1, and the rules beside it in
`.claude/rules/syntek-media/`, not here. This file is orientation only.

## Directory Tree

```text
<%BRAND_SLUG%>/
<: if 'codex' in AGENT_CLIENTS or 'opencode' in AGENT_CLIENTS :>├── AGENTS.md               ← Codex and OpenCode: reads the shared instruction bridge
<: endif :><: if 'gemini-cli' in AGENT_CLIENTS or 'antigravity' in AGENT_CLIENTS :>├── GEMINI.md               ← Gemini CLI and Antigravity: reads the shared instruction bridge
<: endif :><: if AGENT_CLIENTS | length > 0 :>├── .agents/                ← skills (a link to ../.claude/skills)<: if 'antigravity' in AGENT_CLIENTS :> and Antigravity's MCP servers<: endif :>
<: endif :><: if 'codex' in AGENT_CLIENTS :>├── .codex/                 ← Codex: folder-manual fallback, model and MCP servers
<: endif :><: if 'gemini-cli' in AGENT_CLIENTS :>├── .gemini/                ← Gemini CLI: model, MCP servers and excluded tools
<: endif :><: if 'opencode' in AGENT_CLIENTS :>├── opencode.json           ← OpenCode: model, MCP servers and permissions
<: endif :>├── .claude/                ← Claude Code: the manual, the template's rules, memory, settings, hooks, skills
│   ├── syntek-media-agents.md ← shared read order and client setup (template-owned)
│   ├── CLAUDE.md           ← the project brief and where the rules live (read first)
│   ├── MEMORY.md           ← project memory (read second)
│   ├── hooks/              ← the two session hooks (hand off, never compact) and the guide guard (shared)
│   ├── rules/syntek-media/ ← the brand brief (01, Section 1) and the template's rules (never edit): at launch, but 04 with the files it covers
│   └── skills/             ← one folder per skill
├── handoffs/               ← session handoffs, one per handed-over session (the pair is shared)
├── how-to/                 ← the user guide: chapters, guides and procedures (read-only but for src/project/ and workflows/local/, yours; the shared pairs and chapters are the family's)
├── brand/                  ← LAYER (production): design tokens and layouts, design exports, the spoken voice, platform profiles
├── scripts/                ← LAYER (production): one folder per piece (brief, script or transcript, storyboard, shot list)
├── production/             ← LAYER (production): source media, voiceover, edit decision lists, cards, timing, scenes, rights, credits<: if 'audiobook' in MEDIA_KINDS :>, audiobooks<: endif :>
├── publishing/             ← LAYER (production): cut-down plans, captions, thumbnails, post packages, schedule, publish log<: if 'podcast' in PLATFORMS :>, podcast show registers and feeds<: endif :>
├── toolkit/                ← SUPPORTING: media.py and card.py, the platform data, the fallback layouts
├── CONTEXT.md              ← this file
├── README.md               ← the human-facing overview
├── .gitignore              ← what Git never tracks (media's own ignore rules are nested in its folders)
├── .mcp.json               ← project MCP servers: scrapling and code-review-graph (ElevenLabs is configured at user scope)
└── .copier-answers.syntek-media.yml ← Copier's record of the answers; never edit by hand
```

## What's here

- **Production layers** — `brand/`, `scripts/`, `production/` and `publishing/`. Each splits into
  `docs/` (guides: `reference/` from the template, `project/` your own), `src/` (the artefact)
  and `workflows/` (numbered procedures, with `local/` for your own). **The unit of work is the
  piece**: one folder in `scripts/src/pieces/` per short, explainer, talk, trailer, episode or
  audiobook.
- **Supporting layer** — `toolkit/`: the one command line every render runs through, the
  platform data and the fallback layouts. Flat, run rather than produced inside.
- **Generated output** — the renders and generated folders inside `production/src/` and
  `publishing/src/`: masters, deliverables, card and thumbnail PNGs and generated audio, each
  piece's in a folder named for it. They are git-ignored and never edited by hand; everything in
  them can be made again except an approved take or audiobook master, which is archived as
  source media. A piece's tracked files stay flat in the layers, under the piece's name.
- **Source footage** — kept in external storage and listed in
  `production/src/footage/manifest.toml`; the local mirror beside it is git-ignored.
- **User guide** — `how-to/`, read-only and put back by every update: the template's chapters,
  guides and step-by-step procedures, media's in folders named syntek-media. It starts at
  `how-to/src/TEMPLATE-GUIDE/syntek-media/01-overview.md`. Its two folders of yours,
  `how-to/src/project/` for chapters and `how-to/workflows/local/` for procedures, are never put
  back.
- **Coding agents** — Claude Code reads `.claude/` natively; every other client this project was
  generated for reaches the same rules, skills and memory through `.claude/syntek-media-agents.md`.
- **Every folder carries a `CONTEXT.md` and a `CLAUDE.md`**, with the exceptions listed in
  `.claude/rules/syntek-media/01-layout-and-routing.md` Section 6. Read both before working
  inside a folder.

## Cross-references

- `.claude/CLAUDE.md` — the project brief and the project's own rules; read it first.
- `.claude/rules/syntek-media/01-layout-and-routing.md` — the brand brief, the layers, the folder
  pair, who owns which files, and the read order.
- `.claude/rules/syntek-media/03-production-ethics.md` — who decides, the piece ladder, credits,
  disclosure and rights.
- `README.md` — the overview for people, including how to render and how to update from the
  template.
