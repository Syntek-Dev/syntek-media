@./CONTEXT.md

# CLAUDE.md — how-to/workflows/local/

Read order: `.claude/CLAUDE.md` → `.claude/MEMORY.md` → `how-to/CONTEXT.md` →
`how-to/CLAUDE.md` → `how-to/workflows/CONTEXT.md` → `how-to/workflows/CLAUDE.md` → this
folder's `CONTEXT.md` (imported above) → this file.

## Purpose (one line)

Hold the owner's own procedures about the project's templates, which extend or replace a
template's.

## How to work here

- **Routing:** checked before every template's folder under `how-to/workflows/`; a folder here
  with a template procedure's slug replaces it, whatever its number.
- **Model:** **Opus**: a procedure here can change the template's files, the project's rules or a
  settings file, and writing one is judgement.
- **Concrete steps to add a procedure:**
  1. Confirm with the owner that the job recurs and no template's procedure fits it, or that the
     one that covers it does not fit this project.
  2. Create `NN-verb-first-name/` with all four files, in a template procedure's shape: routing
     frontmatter and the metadata header on `STEPS.md` and `CHECKLIST.md`; each step opens with
     its skill and guide and ends `_Substantive._` or `_Mechanical._`; each checklist item ends
     with a model tag.
  3. Name, in its `CONTEXT.md`, each template procedure it replaces, by its folder's full path.
- **Definition of done:** four files, consistent with each other, every command runnable as
  written, and agreed by the owner.

## Guardrails

- **Only on the owner's word.** No session writes or changes a procedure here unasked.
- **The owner's.** No template's update restores, writes or lists a procedure here; this pair is
  refreshed only while it stands as a template wrote it.
- **Change all four files together.** A changed `STEPS.md` with a stale `CHECKLIST.md` is worse
  than either alone, because the checklist is what gets ticked.
- **Carry every command.** A template's procedure this one replaces may change on update, so copy
  each command it needs rather than pointing at the template's steps.
- **Name only skills the project has**, in `.claude/skills/`.

## Output & naming

- **Hand-written:** every procedure here.
- **Folders:** `NN-verb-first-name/`, numbered from `01` in this folder's own sequence; a
  replacement takes the slug of the template procedure it replaces, the name after its number.
