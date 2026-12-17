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

## Follow-up on the same branch

- User requested a resource and process-safety review across the agent tools. Implementation defaults below apply to development wrappers only.
- On Windows the shared launcher uses below-normal priority and a per-user file lock across checkouts. Two engine slots on this 12-logical-CPU machine, one below eight CPUs. Imports take both slots and renders share the first slot. A busy tool waits up to five minutes. Idle locks release on close. The launcher uses the engine directly when available so a timeout targets the engine it started. The private desktop inherits only the input and log handles.
- Capped normal captures and replays at 30 FPS, leaving the explicit frame benchmark unpaced by the tools. Reduced stage simulation parallelism to two tasks. Streamed cache hashing and reused image buffers for pixel differences.
- Isolated gdUnit reports per run. Campaign and Spire report files publish by atomic replacement, so the last completed write to a given path wins. Cleanup skips recent reports and temporary directories, skips redirected paths, requires Git tracking information and refuses destructive runs while the Windows engine budget is occupied.
- Five independent Python processes competed for the same test lock and peaked at two concurrent holders. Observed below-normal priority on real Godot workers, captured the Hub and benchmarked 45 frames at about 144 FPS. Tested cleanup in temporary fixtures only. Older branches and direct engine launches do not participate.
- Final full verification passed in 65 seconds with 418 game tests, 22 tool tests, import, style, content and both smoke checks. Previous 37-second verification used higher concurrency. No full bot matrices or sustained GPU load tests.
