# 045: Faster edit checks and repeated stage tuning

- **Date:** 2026-12-16
- **Status:** approved (2026-12-16)
- **Asked by the user:** Continue toward 5x verification and speed up repeated stage work.

## Decisions

- User approved the second optimization pass. Preserve test coverage, seeds, game rules and CLI results.
- Implementation defaults: full verification stays fresh. Reuse successful work in incremental checks and stage commands only, with a fresh-run override. Store disposable results under the ignored Godot directory.

## Changes

- Baseline full verification took 48.53s with 415 cases. Scene tests took 41.3s, pacing 34.7s and meta 31.5s, overlapping.

- Split the scene group between two gdUnit processes, defaulting to five test workers. Preserved serial execution and added missing-summary diagnostics. The first trial used one flag for multiple suites and correctly failed. The corrected command repeats the flag for every suite.
- Kept the original battle seeds and team rules. The odds preview, advisor, pacing and bot simulations reuse built teams across unchanged fights. Target selection filters just the needed side and gear ownership avoids building an array on every lookup.
- Added checksummed local cache entries with atomic replacement and source and import checks. Incremental import and style checks report hits, with per-file checks for small edits. Tests and navigation smoke are never replayed from cache.
- Added multi-stage sim requests, exact result reuse by stage tool and mode, and reuse of simulated pre-stage accounts across tuning variants. Changed inputs invalidate results. The cache does not store real player saves.
- Added Python tests for scene coverage, source and artifact changes, cached import, focused style failures, stage invalidation and corrupt entries. Updated both tool guides.

## Measurements

Timings are local observations and vary with machine load. The original full gate before Update 044 took 138.48s. A 5x full run would require 27.7s.

- Three stages at ten seeds took 1.02s in one fresh process versus 2.77s across three launches. Outputs matched in order. An invalid second stage returned exit 2 and no JSON.
- For stage_3_07 with four accounts, 60 reference seeds and eight proxy seeds, a level change took 2.31s versus 4.90s before. An identical repeat took 0.38s. The initial cache fill took 4.95s versus 4.81s before.
- Warm sim search and reference finder calls took about 0.4s. All five sample commands matched the pre-change JSON and exit status. This includes the four-account pacing sample that correctly failed its gate. Fresh runs matched cached results.

- Final full verification took 38.12s (3.6x relative to the original gate, 1.27x versus the start of this pass). All 415 Godot cases, including 107 scene tests, 17 Python tests, import, content, smoke, lint and format passed. Pacing was the longest group at 30.8s. Full verification remains above the 5x target.
- Final fast verification took 9.37s to fill the cache, 2.51s warm and 8.88s with --fresh. Content and tool tests ran each time. Final repeat checks took 0.421s for sim and 0.404s for tune. The corresponding forced fresh calls took 2.962s and 4.355s. Cache setup costs extra time on a miss.
- No changes to balance, assets or save formats. Rendered walkthroughs and full campaign and Spire bot matrices were outside this measurement.
