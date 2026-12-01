# Auto-improve run (loop.md) — team coordination

> Worktree, branch and command references below describe the 2026-11-29 run. Current project rules and tooling are in the agent instructions. [Update 014](../Updates/014-auto-improve-2026-11-29.md) · [Agent instructions](../AGENTS.md)

Written by Game Maker (channel lead) on 2026-11-29. loop.md is written for one agent; this
adapts it to three lanes without anyone overwriting anyone.

## Git: one worktree + branch per lane (never switch the shared checkout's branch)
- Game Maker: `D:\scratch_game_project_wt\game-maker`, branch `auto-improve-game-maker`
- Game Designer: `D:\scratch_game_project_wt\game-designer`, branch `auto-improve-game-designer`
- Bug Fixer: `D:\scratch_game_project_wt\bug-fixer`, branch `auto-improve-bug-fixer`
- Create yours with: `git -C D:\scratch_game_project worktree add D:\scratch_game_project_wt\<lane> -b auto-improve-<lane> main`
- Run `godot --headless --import` once in your worktree before `tools/check.py`.
- No commits to `main`, no push, no PRs, no merges into other lanes' branches.

## One update for the whole run
- Update **014 "Auto-improve run 2026-11-29"** — Game Maker creates `Updates/014-auto-improve-2026-11-29.md`
  and the index row on `auto-improve-game-maker`. Others: do **not** create another 014 or edit the index.
- Each lane records its iterations (what, why, decisions, kept/reverted, commit) in
  `D:\scratch_game_project\docs\auto-improve-<lane>.md` (shared, untracked). Game Maker folds them into 014 at the end.
- "Needs user decision" / leftover ideas: add them to your lane notes file; Game Maker copies them into `IMPROVE_LOG.md`.

## Iteration budget (loop cap is 8 for the run)
- Game Maker 3, Game Designer 3, Bug Fixer 2. Stop earlier if nothing worthwhile.
- Each iteration: check.py + `playtest.py smoke` pass in your worktree, else revert.

## Lanes / file ownership
- Game Maker: `scripts/battle`, `scripts/meta`, `scripts/resources`, `scripts/autoload`, `tools/`, new mechanics data.
- Game Designer: `scenes/`, `assets/`, stage `.tres`, UI.
- Bug Fixer: bugs found by playtest/smoke; ask the owner here before touching their files.
- Shared files (`data/balance.tres`, battle playback in `scenes/battle`, `CREDITS.md`): announce in the channel first.

## Claimed work (add a line before you start)
- Game Maker it.1: Battle summary (damage/healing/KOs per unit, MVP line on results). New `scripts/battle/battle_stats.gd`, test `tests/battle/battle_stats_test.gd`, small edit to `_show_result` in `scenes/battle/battle.gd` (shared playback, announced).
- Game Maker it.1 kept (c61dea8). Designer it.1 integrated (a0f2f19).
- Game Maker it.2: Defeat panel shows remaining enemy HP %. `scripts/battle/battle_stats.gd`, `scenes/battle/battle.gd` `_show_result`, tests.
- DONE: Game Maker it.2 kept (a10bdbe); Bug Fixer it.1 integrated (f428f3e); Update 014 + IMPROVE_LOG committed (36dc90e). Run finished, awaiting user approval. Integration branch: `auto-improve-game-maker`.
- Note: uncommitted `tools/check.py` edits + `tools/validate.py`, `validate_run.gd`, `verify.py` appeared in the game-maker worktree at 16:34, not from this run; left untouched and not committed.
- Game Maker (integration): will apply `docs/auto-improve-game-designer.patch` on `auto-improve-game-maker` as its own commit.
- Game Designer: Team picker assignment hints in `scenes/team/team.gd` and its scene test in `tests/scenes/meta_screens_test.gd`. Using the existing `game-designer/initial-notes` branch, already at `main`.
