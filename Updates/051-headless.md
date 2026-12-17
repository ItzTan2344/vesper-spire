# 051: Headless interaction and isolated rendering

- **Date:** 2026-12-17
- **Status:** done, awaiting user approval
- **Asked by the user:** Branch off and expand agent tools so work can happen without taking desktop focus.

## Decisions

- User selected both expanded headless UI interaction and a separate Windows desktop for rendered tools. Branch from main.
- Implementation defaults: keep existing steps, add viewport input and control inspection, and fail closed on Windows if desktop isolation fails. Keep the player launcher unchanged.

## Changes

- Branch `update-051-headless` uses a dedicated worktree because another session switched the shared checkout. Reconcile the parallel 051 numbering before merging both branches.
- Updated drive.py and drive_run.gd with viewport taps, keys, focused text replacement, project viewport sizing and control dumps on failure. Full verify.py now exercises these inputs.
- Added windows_desktop.py for the rendered path shared by capture, visual replay and frame benchmarks through playtest.py. Suppressed console creation for headless commands there and in check.py. Updated capture help and the tool guide.
- Added test_tools.py checks for the child desktop name, exit status and refusal to fall back when desktop creation fails.
- The first clean import failed on missing fonts. Reused the existing project import cache and reran full verification successfully (418 game cases, 19 tool tests, both smoke checks, content, lint and format). Also checked two Hub capture sizes, a 30-frame benchmark, field clearing and invalid tap diagnostics. Full visual bot replay was not run.
