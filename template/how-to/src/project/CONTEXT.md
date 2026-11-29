# CONTEXT.md — how-to/src/project/

The project's own chapters of the user guide, empty at first. A chapter here explains something
about this project that the templates' chapters do not, written for the person the project
belongs to. Unlike the rest of `how-to/`, this folder is the owner's: a session may write here on
the owner's word, and no update restores, writes or lists a chapter here. It is still not the
work: no draft, plan or artefact goes here.

## Directory Tree

```text
how-to/src/project/
├── CONTEXT.md          ← this file (shared)
├── CLAUDE.md           ← how to write a chapter here (shared)
└── <kebab-title>.md    ← the project's own chapters, the owner's
```

## What's here

- **A chapter adds; it never replaces.** It explains a practice of this project's own, such as
  how its owner works with a session or keeps its tools. A departure from a template's chapter
  is recorded where the project's rules in `.claude/rules/` say, never by copying the chapter
  here.
- **The shape of a template's chapter.** A title and a short gloss, one sentence per line, no
  header, and 'Where the rules live' then 'Next' at the end, so the same checks can read it
  when asked.
- **No index to fill.** List the folder to see its chapters; this pair stays as the templates
  wrote it.

**Ownership.** This pair is shared, the same bytes in every template of the family that ships it;
the first template applied to the project writes it once. An update refreshes the pair only
while it stands as a template wrote it, and never overwrites one you changed. Every other file
here is the owner's, and no template's update touches it.

## Cross-references

- `how-to/src/CONTEXT.md`: the chapters, and who owns each folder of them.
- `how-to/src/TEMPLATE-GUIDE/CONTEXT.md`: the templates' chapters, whose shape these follow.
- `.claude/rules/`: the project's rules, which decide wherever a chapter only explains.
