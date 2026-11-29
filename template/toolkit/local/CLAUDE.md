@./CONTEXT.md

# CLAUDE.md — toolkit/local/

Read order: `.claude/CLAUDE.md` → `.claude/MEMORY.md` → `toolkit/CONTEXT.md` →
`toolkit/CLAUDE.md` → this folder's `CONTEXT.md` (imported above) → this file.

## Purpose (one line)

Hold the tooling that belongs to this project alone, beside the template's toolkit and never
inside it.

## How to work here

- **Routing:** a job the template's toolkit does is run through `python3 toolkit/media.py`
  (or `card.py`, `scene.py`, `transcribe.py`), never through a script here; this folder is for
  jobs it does not do.
- **Model:** **Opus** for writing or changing a script; the mechanical tier for running one and
  reporting what it printed (`.claude/rules/syntek-media/05-model-allocation.md`).
- **Concrete steps (adding a script):**
  1. Confirm with the author that the job recurs and that the toolkit has no command for it.
  2. Write it in the toolkit's shape: Python 3.14 or later, standard library where it can be;
     where it needs a package, a PEP 723 script, pinned exactly, run with `uv run`. Give it a
     usage docstring, exit codes 0 done or clean, 1 a finding, 2 could not run, and argument
     lists, never shell strings.
  3. Add a row to the table in this folder's `CONTEXT.md`.
- **Definition of done:** the script exits 0 on a run the author has watched, and its index row
  is added.

## Guardrails

- **Author-owned.** Create, change or delete anything here only on the author's instruction.
- **It runs without a prompt.** Where `.claude/settings.json` allows `python3 toolkit/*.py` or
  `uv run toolkit/*.py`, as the seeded one does, a script here runs without a prompt too. Never write a
  script here that spends a credit, calls a network service or deletes a file without the
  author's yes for that run.
- **Never override the template's toolkit.** A script here never shadows, patches or imports
  past the public commands of `media.py`, `card.py`, `scene.py` or `transcribe.py`; a change the
  template's toolkit needs is reported to the author as a template problem.
- **The toolkit's rules still hold.** Never edit a render, never overwrite outside the output
  folders, and never read what Git ignores except by the path a manifest, register or argument
  names.

## Output & naming

- **Hand-written:** `<kebab-name>.py` for a script, `<kebab-name>.toml` or `.md` for its data or
  notes.
- **Generated:** nothing here; a script of yours writes its output where the toolkit's would.
