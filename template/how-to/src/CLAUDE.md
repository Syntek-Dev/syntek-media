@./CONTEXT.md

# CLAUDE.md — how-to/src/

Read order: `.claude/CLAUDE.md` → `.claude/MEMORY.md` → `how-to/CONTEXT.md` →
`how-to/CLAUDE.md` → this folder's `CONTEXT.md` (what the chapters are, imported above) → this
file.

## Purpose (one line)

Find the chapter that answers the question; never treat a chapter as the work.

## How to work here

- **Routing:** every template's chapter is under `how-to/src/TEMPLATE-GUIDE/`, whose pair says
  which to read; the project's own are in `how-to/src/project/`. The work lives in the folders the
  project's rules in `.claude/rules/` name, never here.
- **Model:** **Opus**: choosing the chapter that owns an answer is judgement.
- **Concrete steps:** go to `how-to/src/TEMPLATE-GUIDE/` → read its `CONTEXT.md` → read the
  chapter it names → follow the chapter to the rule that decides.
- **Definition of done:** the right chapter is found, and nothing under `how-to/` outside the
  project's own folders changed except through a template's update, its recovery and the commands
  its report prints.

## Guardrails

- **This `src/` is not a production folder.** Never draft, revise, promote or file anything
  here, and never count a chapter as part of the work.
- **Never edit, write, move or delete a chapter in `TEMPLATE-GUIDE/`, even when asked**, except
  through a template's update, its recovery and the commands its update report prints for a
  file there. Claude Code denies it, a hook refuses it, and the next update puts the file back.
  A chapter in `project/` is the owner's, written or changed only on the owner's word.
- **Check a chapter only when asked.** A template's lint and flag checks read this folder only
  when they are pointed at it; a finding here is reported to the owner, never fixed here.

## Output & naming

- **Writes nothing but the owner's.** Every chapter in `TEMPLATE-GUIDE/` is a template's;
  `project/` takes the owner's chapters.
- **Names:** `TEMPLATE-GUIDE/` and `project/` are the two folders here; see each one's
  `CLAUDE.md` for chapter names.
