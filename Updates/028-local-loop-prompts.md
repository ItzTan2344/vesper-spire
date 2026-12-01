# 028: Keep loop prompts local

- **Date:** 2026-12-01
- **Status:** done, awaiting user approval
- **Asked by the user:** Git-ignore `loop/` and never commit it. It holds the user's own prompts for agents.

## Decisions

- The user decided `loop/` stays local only.

## Changes

- `.gitignore` now ignores `loop/`, and `loop/loop.md` and `loop/loop-v2.md` are removed from the repo. The local copies are kept, including the uncommitted edits to `loop-v2.md`.
- The README layout row and the `IMPROVE_LOG.md` header no longer link into `loop/`.
