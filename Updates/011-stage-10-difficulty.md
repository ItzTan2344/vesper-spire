# 011: Stage 10 difficulty and agent tooling

- **Date:** 2026-11-26
- **Status:** approved (2026-11-26)
- **Asked by the user:** stage 10 is harder than intended, so tune it down a bit. Leave the greedy-vs-spread investment balance as it is. Then, in this same update (user's call): improve agent tooling and headless capabilities.

## Decisions
1. **Tune with the lineup only** (my default). `stage_10` keeps `level = 30`, its boss (Crown Dean Marrowtide) and its rewards. `content_test.gd` fixes the level, and the boss stays the boss.
2. **Swap the front enemy: Cinder Ghoul → Gale Lancer** (my default, picked from a simulated search over every non-legendary single swap). The tests set two limits:
   - `stage_balance_test.gd`: the reference team must stay at 50–65% on a boss stage. The swap passes.
   - `pacing_test.gd`: the boss stages' mean grind must stay at or above the normal stages'. Gale Lancer leaves boss 4.00 vs normal 3.94, so stage 10 can't get much easier without relaxing that rule. That would be a design decision for the user.
3. **Rejected options:** Hexwright Corvin → Drowned Maw made stage 10 roughly 3× easier (13% → 32% bot win rate) and failed `pacing_test.gd` (stage 10 below the 1.5 repeat floor; bosses easier than normal stages). Drowned Maw → Iron Halberdier barely changed bot results and made the stage harder for some team types.
4. **Greedy investment:** unchanged, per the user.
5. **Tooling scope (user-approved):** a one-shot check script, a battle sim CLI that shows the reference team's and the bots' win rates side by side, and the console encoding fix. Deferred: pacing numbers and failure logging in the playtest report.
6. **Tool shape** (my defaults): Python launchers next to `playtest.py` that reuse its engine path and disposable user-data directory. `sim_run.gd` copies the reference bands from `stage_balance_test.gd` (50–65% boss, 70–85% normal), with a comment pointing back to the test. The bot win rate comes from `reports/playtest.json`, so it reflects the content as it was when that run happened.

## Results (`python tools/playtest.py`, 80 accounts)
| | Before | After |
|---|---:|---:|
| Stage 10 win rate | 13.2% | 17.5% |
| Attempts to first clear: greedy / spread / minimal / random | 12.3 / 3.8 / 4.7 / 9.5 | 9.8 / 2.3 / 3.6 / 7.2 |
| `pacing_test` stage 10 mean repeat clears | 5.04 | 3.83 |

## Changes
- `data/stages/stage_10.tres`: the enemies are now Gale Lancer, Dean Marrowtide, Drowned Maw and Hexwright Corvin. Removed the now-unused Cinder Ghoul ext_resource.
- `tools/check.py` (new): runs the import, the gdUnit4 tests, gdlint and gdformat, and prints only failures. Verified against a temporary failing test, which it reported along with its report and exit 100, and against the clean tree (exit 0).
- `tools/sim.py` and `tools/sim_run.gd` (new): headless stage sim with `--team`, `--level`, `--swap`, `--search` and `--seeds`. Bad input exits 2.
- `tools/playtest.py`: now writes stdout as UTF-8, so "—" no longer comes out garbled in the Windows console.
- `AGENTS.md`: documents `check.py` and `sim.py`.
- No game script or test changes. 198/198 tests pass, gdlint and the formatter are clean, and the import has no errors.
