# 024: Code review with reproductions

- **Date:** 2026-12-01
- **Status:** approved (2026-12-01)
- **Asked by the user:** Review the code and report findings with proofs of concept, then fix all reported issues. Up to one subagent was authorized for the review.

## Decisions

- Reviewed `main` at `daa30d6` for the normal single-player workflow. Used one subagent to review the battle core.
- Used disposable user data for headless reproductions.
- For the fixes, keep unsaved progress in memory and show a persistent Retry Save notice. Block upgrades for status-only skills and keep existing saves compatible. Preserve the approved Burn trigger rules and make the flaky recoil test advance the tween directly.
- Implementation plan. Add regressions for autosave retry, skill eligibility, Repeat persistence, both Burn paths and KO credit, and reward totals. Fix the shared rules and affected callers, then run the full headless gate and a campaign sample.

## Changes

- Reproduced all six findings headless and added fixes with regression coverage.
- `GameState` reports a failed autosave across screens. Retry writes the current in-memory progress and clears the notice on success. The test checks that a failed write preserves the last on-disk save.
- Troops hides the upgrade controls for status-only skills. The shared upgrade rule also rejects payment from other callers, including the bot. Existing skill-level values still load.
- Repeat commits a loss before ending the run. Victory and Repeat reward totals include Crystals credited by boss duplicate conversion.
- BattleSim retains the source's passive flag through Burn ticks. Combat statistics check the actual last damaging actor before awarding a KO. The recoil test samples the outgoing motion and return by stepping the tween.
- Added `reports/.gdignore` (and kept it tracked via `.gitignore`) and removed stale `*.import`/`*.uid` files under `reports/` so Godot stops scanning/importing rotated gdUnit4 report assets (`res://reports/report_*/css/logo.png`).

## Findings

1. **Save failures are invisible in the UI.** Block writes to `save.json.tmp` in a disposable save directory, then summon once. Summon displays a result and increments the in-memory counter. Reloading restores the old save and the counter increment disappears. `GameState.commit()` emits `changed` even when `save_game()` fails. Surface that failure to the player and keep the pending save available for retry. See `scripts/autoload/game_state.gd:37` and `scenes/summon/summon.gd:318`.
2. **Status-only skill upgrades spend Gold without improving the skill.** Own Ash Hierophant Vael and buy one level of Ember Psalm. The game takes 175 Gold and the Burn multiplier stays at 0.35. The battle review also compared Lv1 and Lv5 using seed 23 and got identical 201-event logs after spending 1,750 Gold. Block paid upgrades for skills with no scalable damage or heal effect and keep the current skill-scaling rules. See `scenes/troops/troops.gd:383` and `scripts/meta/leveling.gd:72`.
3. **Repeat losses disappear from Records after reload.** Mark stage 1-1 cleared on a starter save, seed `GameState.rng` at 8, and run Repeat ×5. The first battle loses. `battles_lost` is 1 in memory and 0 after reloading. Commit after resolving the loss and before exiting the Repeat loop. See `scenes/stages/stages.gd:537` and Update 020.
4. **A passive Burn death can trigger another passive.** Run stage 2-8 with its level-58 reference team and battle seed 11. In round 16 Tide Kelp Corsair dies to its own Ashfall Burn and Iron Tide Warden’s Unbroken Line grants DEF Up to survivors. The Burn tick loses the flag that suppresses follow-on triggers for passive-caused deaths. Preserve the flag through the status and retain `ALLY_DEATH` for Burn applied by an active skill. See `scripts/battle/battle_sim.gd:251`, the M4 rules and Update 012.
5. **The battle report awards a KO for self-inflicted Burn.** Use the same stage 2-8 reference matchup with battle seed 2. In round 17 Verdant Ember Stag loses its final 12 HP to its own Ashfall Burn. The report credits Tide Kelp Corsair with 1 KO. The damage log shows it dealt 0 lethal hits. Track the actual last damaging actor and award credit only for enemy kills. See `scripts/battle/battle_stats.gd:30`.
6. **Reward summaries omit Crystals from boss-shard conversion.** On a cleared stage 1-4, set its boss troop to max stars with 20 of 25 shards and win once. The wallet gains 55 Crystals while `StageReward.crystals` is 5. Include the conversion in the returned reward without crediting the wallet a second time. Victory and Repeat both read the returned amount. See `scripts/meta/stage_flow.gd:96` and `scripts/meta/stage_flow.gd:110`.

## Reproduce

To reproduce the original findings on `daa30d6`, copy the local `reports/review-024-poc.gd.txt` artifact into that checkout as `reports/review-024-poc.gd`, then run this command from its project root. The script exits 0 when all six findings reproduce. The temp-file write error is intentional. The fixes are covered by the regular test suites.

```powershell
@'
import os
import sys
import tempfile

sys.path.insert(0, "tools")
from playtest import DEFAULT_ENGINE, godot_command, run_godot

with tempfile.TemporaryDirectory(prefix="vesper-review-") as tmp:
    env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
    command = godot_command(DEFAULT_ENGINE, "-s", "res://reports/review-024-poc.gd")
    code, log, _ = run_godot(command, env, 30)
    print(log)
    sys.exit(code)
'@ | python -B -
```

```text
repeat-loss seed=8 memory=1 reloaded=0
boss-shards stage=stage_04 earned=55 reported=5
save-failure block=OK shown=1 memory=1 reloaded=0
ashfall-ko seed=2 self-burn=true corsair actual=0 reported=1
ashfall-chain seed=11 round=16 triggered=unbroken_line
status-upgrade skill=ember_psalm gold-spent=175 same-description=true multiplier=0.35->0.35
```

## Review verification

- All six reproductions passed their self-checks. The full gdUnit suite passed 273 cases on the first run, and the standalone headless smoke passed on rerun.
- The final fast gate passed import, lint, formatting, references, and content validation. The full gate remained intermittent at the existing recoil assertion in `tests/scenes/battle_screen_test.gd:286`, also observed in Update 023.

## Fix verification

- Before the fixes, all six regression checks failed on the expected behavior. After the fixes, the focused run passed 241 tests and the full suite passed 277 tests.
- `python tools/verify.py` passed import, the full suite, lint, formatting, references, content validation, and the headless navigation smoke.
- The headless campaign sample cleared all 30 stages for all four bot strategies on seed 0. Rendered play was outside this pass.
