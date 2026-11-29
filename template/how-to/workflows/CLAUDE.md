@./CONTEXT.md

# CLAUDE.md — how-to/workflows/

Read order: `.claude/CLAUDE.md` → `.claude/MEMORY.md` → `how-to/CONTEXT.md` →
`how-to/CLAUDE.md` → this folder's `CONTEXT.md` (what a procedure is, imported above) → this
file.

## Purpose (one line)

Run a template's procedure exactly as written, with the owner, and never change it.

## How to work here

- **Routing:** any alias the project's rules record comes first. Then `how-to/workflows/local/`:
  a folder there with the procedure's slug replaces it, whatever its number. Otherwise the
  template the job concerns → its folder here → the procedure its pair names for the job.
- **Model:** **Opus**: a procedure can change the template's files, the project's rules or a
  settings file, and a wrong step there is costly to undo.
- **Concrete steps:** read the procedure's files in the order its own `CLAUDE.md` gives → run
  each step in order, stopping for the owner where a step says → confirm each check it lists →
  report what changed.
- **Definition of done:** every step ran or was agreed away with the owner, every check the
  procedure lists holds, and nothing under `how-to/` outside `local/` and `how-to/src/project/`
  changed except through a template's update, its recovery and the commands its report prints.

## Guardrails

- **Never edit, write, move or delete a template's procedure, even when asked**, except through a
  template's update, its recovery and the commands its update report prints for a file here.
  Claude Code denies it, a hook refuses it, and the next update puts the file back.
- **The project's own way is an alias or a procedure in `local/`, never an edit.** An alias the
  project's rules record wins first; then a procedure in `local/` wins over the procedure whose
  slug it takes.
- **Use the procedure of the template the job concerns.** Never run one template's procedure,
  or its command, for another template's job.
- **Never renumber or add a procedure in a template's folder.** Numbers are frozen, and the
  owner's own procedures go in `local/`, on the owner's word.
- **Commands run exactly as written**, and only with the owner's agreement where a step asks
  for it; a step that fails stops the procedure, and the owner hears why.

## Output & naming

- **Writes nothing here but the owner's.** A procedure's steps change the project as they say;
  only `local/` takes the owner's procedures.
- **Names:** each template's procedures sit in its own `<template>/` folder, as
  `NN-verb-first-name/` folders numbered from 01, their numbers frozen; the owner's sit in
  `local/` as `NN-verb-first-name/`, numbered in its own sequence.
