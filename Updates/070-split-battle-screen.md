# 070: Split the battle screen

- **Date:** 2026-12-22
- **Status:** approved (2026-12-22)
- **Asked by the user:** `battle.gd` had reached 999 of the 1000 lines the linter allows. Make room so the battle screen can keep growing.

## Decisions

- **Nothing changes for the player.** This only moves code: looks, timing, rewards and rules stay the same.
- **Split by job, not by size.** `battle.gd` keeps the fight's flow: start, skip, retreat, and which event shows what. Each other job has its own file.
- **The line limit stays at 1000.** Raising it would only delay the problem.

## Changes

- `battle.gd` went from 999 to 387 lines.
- New `battle_fx.gd` (`BattleFx`): casts, hits, heals, passives, floating text, bursts, shake, hit-stop and the marker over the acting card. New effect visuals go here.
- New `battle_results.gd` (`BattleResults`), attached to the `Results` node: outcome, rewards, damage report, and the Retry / Next / Replay buttons. It emits `opened`, and the battle screen then shuts down its own controls.
- New `turn_bar.gd` (`BattleTurnBar`): the turn order chips.
- Tests and `tools/vfx_capture.gd` call the moved functions at their new homes. No test expectation changed.
