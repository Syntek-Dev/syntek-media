@./CONTEXT.md

# CLAUDE.md — how-to/

Read order: `.claude/CLAUDE.md` → `.claude/MEMORY.md` → this folder's `CONTEXT.md` (what the
guide holds and who owns it, imported above) → this file.

## Purpose (one line)

Read the guide to answer how this project works; never change it, but for the project's own two
folders.

## How to work here

- **Routing:** a question about how the project works goes to the chapter that owns the answer,
  in the asking template's folder under `how-to/src/TEMPLATE-GUIDE/` or among the shared
  chapters there, or among the project's own in `how-to/src/project/`; a job a procedure covers
  goes first to any alias the project's rules record, then to `how-to/workflows/local/` (a
  folder there with the procedure's slug replaces it, whatever its number), then to that
  template's folder under `how-to/workflows/`. Anything a chapter explains, the project's rules in `.claude/rules/`
  decide: follow the rule, and cite it.
- **Model:** **Opus**: answering from the guide means choosing which chapter and which rule
  apply, and a wrong answer is acted on with full confidence.
- **Concrete steps:** find the template's folder (its name is in its answers file,
  `.copier-answers.<template>.yml`) → read the `CONTEXT.md` of its chapter folder for the
  reading order → read the chapter, then the rule it routes to → run a procedure as its
  template's folder under `how-to/workflows/` says, step by step with its checklist open.
- **Definition of done:** the question is answered from the chapter and the rule, and nothing
  under `how-to/` outside the two project folders changed except through a template's update, its
  recovery and the commands its report prints.

## Guardrails

- **Never edit, write, move or delete a template's file here, even when asked**, except through a
  template's update, its recovery and the commands its update report prints for a file here
  (taking the template's version, `git add`, removing a `.rej` file). Claude Code denies it, a
  hook refuses it, and the next update puts the file back. `how-to/src/project/` and
  `how-to/workflows/local/` are the owner's, their pairs included.
- **Record a departure where the project's rules in `.claude/rules/` say**: an override for a
  guide or chapter, or a procedure of the project's own in `how-to/workflows/local/` with the
  template procedure's slug. Never in a template's file.
- **Never add a file here outside the two project folders.** The owner's chapters go in
  `how-to/src/project/` and procedures in `how-to/workflows/local/`; a file elsewhere here that
  no template ships is one no session can edit.
- **Never restate a rule from the guide.** A chapter explains; the rules decide. Quote the rule,
  never the chapter, as the reason for an action.
- **Follow the procedure of the template the job concerns.** Updating one template never
  follows another template's steps or runs its command.

## Output & naming

- **Writes nothing but the owner's.** Only the two project folders take the owner's files, on
  the owner's word; every other file here is a template's.
- **Names:** a template's folders carry its exact name, `<template>/`; its chapters are
  `NN-kebab-title.md`, numbered from 01; its procedures are `NN-verb-first-name/` folders; the
  shared chapters are `kebab-title.md`; `how-to/src/TEMPLATE-GUIDE/` is the one upper-case
  folder. The project's own chapters are `kebab-title.md` and its procedures
  `NN-verb-first-name/` folders, numbered in their own sequence.
