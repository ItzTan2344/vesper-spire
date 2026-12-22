# 066: Chapter solver

- **Date:** 2026-12-22
- **Status:** approved (2026-12-22)
- **Asked by the user:** Creating and tuning a chapter takes agents too long even with the current tools. Study the Chapter 4 thread and add practices or tooling. Goal: 35–40% less time than past runs, and at most 50 minutes for a new chapter.

## What the Chapter 4 thread showed

About 111 minutes from request to finished chapter, 25 of them waiting for one answer: roughly 86 minutes of work.

- **Joint search by hand.** Level, lineup and reference team depend on each other, but each tool changes one of them. The agent ran about 70 tuner launches, one idea at a time, and tuning commands took about 64 of the 86 minutes.
- **Steering by an estimate.** First-try % often disagreed with the pacing gate, so finished stages were reopened. Each full pacing run replayed Chapters 1–3 as well.
- **Late rule failures.** Two content rules (bosses must be new troops, troop names) failed in the full gate after 70 and 107 minutes. The content suite that checks them takes 4 seconds.

## Decisions

All are agent defaults. No game data or balance changes.

- One command solves a chapter in play order with the pacing gate's own accounts and seeds, so its pace numbers are the gate's numbers.
- The agent still designs. The solver changes levels, single enemies and reference teams. It never changes bosses, rewards, names, omens or affixes.
- The solver doesn't write data. `tune.py apply` does, so a result can be reviewed first.
- Its targets are tighter than the gates, because four Chapter 4 stages ended close to the 1.5 floor.
- Levels rise by at most 5 per stage (15 on the finale, 40 on a chapter's first stage) and stay below the next chapter's first level.
- Scaffolds from Chapter 4 on give 1 universal shard per clear on every stage, matching Update 064.
- When a boss is itself the wall, the solver reports the stage instead of rebuilding it. Changing several enemies at once was tried and dropped: the trial took 26 minutes instead of 17 and the finale still failed.
- The simulator, seeds, gates and the two-thread limit from Update 051 are unchanged. The gain comes from fewer launches and fewer wasted battles.

## Changes

- New `tools/stages/solve_run.gd`. `tune.py` gains `solve` and `apply`. `edit_stage.py` exposes its writer for `apply`.
- `pacing_test.gd`: `clear_stage` takes an optional attempt limit. The gate still uses 50.
- `scaffold_stage.py`: the closing hint no longer says to register chapters in the catalog, which has been automatic since Update 046.
- Stage guide: solver first, content rules checked before balancing, and lineup advice for late chapters.
- New Python test for `apply`.

## Measurements

Replay of Chapter 4 from the agent's first untuned draft (10:01 in the thread), in a throwaway checkout. It kept the final rewards and the three new bosses.

| | By hand (thread) | `solve` |
|---|---|---|
| Tuner launches | about 70 | 2 |
| Draft to both gates passing | about 75 minutes (68, then 7 more after the new bosses) | about 11 minutes |

- The first version solved nine stages in 8.5 minutes. The finale needed a solver fix and a second run of 77 seconds from stage 4-10.
- After `apply`, `tune.py pacing` passed with the same mean the solver had printed for every Chapter 4 stage (chapter mean 3.73, no stalls). `tune.py audit --chapter 4` passed on all ten.
- The accounts' trip through Chapters 1–3 costs 26 seconds once, then 2 seconds from the cache.

Trial of a made-up Chapter 5 drafted by hand with existing troops, in the same throwaway checkout. Nothing from it was kept.

| Step | Time |
|---|---|
| `solve --chapter 5`: 9 of 10 stages solved, finale failed (its boss stalled every account) | 17 min 12 s |
| New finale boss and lineup, `solve --from stage_5_10` | 2 min 13 s |
| `pacing` and `audit --chapter 5` run together, both passed (chapter mean 4.01, no stalls) | 1 min 42 s |

About 21 minutes of tool time from draft to both gates passing. An earlier trial draft without universal shards was stopped at stage 5-5, where accounts stalled.

A whole chapter was not timed. With tuning at 11–21 minutes instead of about 75, the Chapter 4 thread's 86 active minutes would become roughly 25–35, before any extra work a harder chapter needs. That is an estimate.

## Risks and follow-ups

- **Chapter 5 has no player headroom.** Accounts reach it at Lv 76–79 of 80 with 7 stars, and by the finale 97% of their troops are at their cap. It can be balanced, but small changes swing a stage from too easy to a stall. Decide on more progression (level cap, stars or gear) before designing it.
- The solver judges numbers, not fun. It changed the lineup of most trial stages, so check that the themes still hold after `apply`.
- The Chapter 4 replay was not repeated after the last solver fixes. The Chapter 5 trial used the final version.
