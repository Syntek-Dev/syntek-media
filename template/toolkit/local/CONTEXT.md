# CONTEXT.md — toolkit/local/

The author's own tooling: scripts, data and notes this project uses that the template's toolkit
does not provide (a batch rename for a shoot day, a project's own export check, a list of the
show's recurring guests for a script to read). The template ships only this pair; everything
else here is yours, and `copier update` never touches it.

## Directory Tree

```text
toolkit/local/
├── CONTEXT.md              ← this file: your index of local tooling
├── CLAUDE.md               ← operating rules
└── <kebab-name>.py         ← one script, data file or note of yours
```

## What's here

No local tooling yet. Nothing in the template's toolkit imports, reads or writes this folder:
`media.py`, `card.py`, `scene.py` and `transcribe.py` never call a script here, and a script
here never replaces one of theirs. **A Python script here runs without a permission prompt**
wherever `.claude/settings.json` allows `python3 toolkit/*.py`, as the seeded one does, so keep
only scripts you trust in this folder.

| File | What it does | Run as |
|---|---|---|

## Cross-references

- `toolkit/` — the template's toolkit, and the shape a script of yours copies.
- `.claude/rules/syntek-media/04-toolkit-pipeline.md` — the toolkit's rules, which a script
  here follows too.
- `.claude/rules/syntek-media/01-layout-and-routing.md` — what each ownership class means.
