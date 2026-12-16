# 044: Faster verification and stage simulations

- **Date:** 2026-12-15
- **Status:** approved (2026-12-16)
- **Asked by the user:** Review agent tools and aim for 5x faster verification and stage work.

## Decisions

- Implementation defaults: measure the existing commands, retain full gate coverage, seeds, account ordering and CLI output. Avoid creating replay logs when only outcomes are needed. No balance or save changes.

## Changes

- BattleSim now counts turns directly, skips event creation on request, and avoids repeated speed, status, family and survivor scans. StageFlow, TeamAdvisor, campaign and Spire bots, boon simulations, stage tools and balance tests use outcome-only runs. Playback, traces and benchmarks retain their logs.
- The stage batch helper distributes independent work across up to four Godot threads and preserves row order. The tests still check every account and seed. Only search candidates that cannot reach the band skip remaining battles. The tuner skips first-try simulations for rejected swaps. The reference finder retains its existing screening policy.
- The verifier and check command share sharded content selection for data edits, isolate gdUnit reports by target, and check summary errors. Stage wrappers report engine errors even in JSON mode. Chapter scaffolding checks the entire batch before writing. An I/O failure during writing can still leave partial output.
- Validation prunes excluded directories and reuses successful lookups within one run. Cleanup uses a single source walk and skips directories containing tracked files. PNG diff skips metric calculation for identical decoded pixels.
- Added regression coverage for outcome and turn-count parity on all stages, inclusive band boundaries, changed-test selection, chapter conflicts, worker errors, tracked report folders and stage CLI help. Updated both tool guides.

## Measurements

Wall seconds on this checkout, original versus final. These are individual runs under variable machine load. File scans use the median of three paired runs. All five stage examples returned identical parsed JSON and exit codes, including the four-account pacing sample which failed its band as expected.

| Workload | Before | After | Speedup |
|---|---:|---:|---:|
| Full verify | 138.48 | 51 | 2.7x |
| tune audit --chapter 2 | 32.08 | 8.22 | 3.9x |
| tune pacing --accounts 4 --through-chapter 2 | 11.36 | 3.81 | 3.0x |
| find_ref stage_3_07 --pool ash_choir | 18.07 | 4.23 | 4.3x |
| tune stage_02 --search --seeds 12 --proxy-seeds 3 --accounts 2 | 29.86 | 4.84 | 6.2x |
| sim stage_10 --search --seeds 12 | 16.71 | 3.94 | 4.2x |
| check_refs | 0.302 | 0.068 | 4.4x |
| Cleanup scratch, cache and orphan scan | 0.367 | 0.060 | 6.1x |

Full verify passed import, 415 gdUnit cases, 12 Python tests, lint, format, references, content and navigation smoke. Also checked stage and chapter dry runs, a level sweep, a small boon run, invalid stage handling and failing audit JSON. No rendered captures, full bot matrices or destructive cleanup were run. The 5x target remains unmet for full verification.
