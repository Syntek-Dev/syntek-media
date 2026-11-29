# CONTEXT.md — how-to/workflows/local/

The project's own procedures about its templates, empty at first: updating, setting up, or any
recurring job about the project's machinery. A procedure here either covers a job no template's
procedure covers, or replaces a template's procedure by sharing its slug, the name after its
number, whatever its number. Unlike the rest of `how-to/`, this folder is the owner's.

## Directory Tree

```text
how-to/workflows/local/
├── CONTEXT.md              ← this file (shared)
├── CLAUDE.md               ← how to write a procedure here (shared)
└── NN-verb-first-name/     ← one folder per procedure: CONTEXT.md · CLAUDE.md · STEPS.md · CHECKLIST.md
```

## What's here

- **Its own numbering**, starting at `01`, independent of every template's.
- **A replacement shares the slug.** A procedure here whose slug is a template procedure's, the
  name after its number, whatever its number, replaces that procedure in the template's folder
  under `how-to/workflows/`. The project's workflow router, as its rules say, reads this folder
  before any template's.
- **Say which it replaces.** Two templates may ship procedures with one slug; the procedure's own
  `CONTEXT.md` names, by its folder's full path, each template procedure it replaces.
- **No index to fill.** List the folder to see its procedures; this pair stays as the templates
  wrote it.

**Ownership.** This pair is shared, the same bytes in every template of the family that ships it;
the first template applied to the project writes it once. An update refreshes the pair only
while it stands as a template wrote it, and never overwrites one you changed. Every procedure
here is the owner's, and no template's update restores, writes or lists it.

## Cross-references

- `how-to/workflows/CONTEXT.md`: the templates' procedures, which these extend or replace.
- `how-to/CONTEXT.md`: the whole guide, and who owns each file in it.
- `.claude/rules/`: the project's rules, which say how the router chooses a procedure.
