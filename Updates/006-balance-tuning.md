# 006: Balance tuning

- **Date:** 2026-11-25
- **Status:** approved (2026-11-25)
- **Asked by the user:** run a playtest with game balancing as the goal, then apply the suggested tuning changes and verify with `playtest.py` and `stage_balance_test.gd`.

## Decisions
1. **Economy (`data/balance.tres`, user-approved):**
   - `level_gold`: `50` → `45`
   - `skill_gold`: `200` → `175`
   - `level_potions_step`: `10` → `7` (absorbs the ~70% XP potion surplus)
   - `boss_shards_per_dupe`: `50` → `25`
2. **Early stage gold & first-clear crystals:**
   - Boost `gold` on `stage_01` (`140` → `250`), `stage_02` (`220` → `300`), `stage_03` (`340` → `420`), `stage_04` (`460` → `520`) to smooth the early farming walls.
   - Boost `first_clear_crystals` (`50` → `100` on `stage_01`–`stage_03` and `stage_09`; `150` → `250` on bosses `stage_04`, `stage_07`, `stage_10`) instead of lowering `pity` in `standard.tres`, preserving the 50-pull pity spec and `summon_test.gd` seeded RNG checks.
3. **Late-game curve (`stage_09.tres`, `stage_10.tres`):**
   - Kept `stage_09` at `level = 29` and `stage_10` at `level = 30` with their original lineups (required by `content_test.gd` level progression checks and `stage_balance_test.gd` reference-team win rates); the economy tuning above reduces late-game farming grind without breaking those invariants.
   - Updated `tests/meta/upgrades_test.gd` to read `balance.tres` fields instead of hardcoded `50`/`200`/`10`/`50`.

## Changes
- `data/balance.tres`
- `data/stages/stage_01.tres`, `stage_02.tres`, `stage_03.tres`, `stage_04.tres`, `stage_07.tres`, `stage_09.tres`, `stage_10.tres`
- Verified with `stage_balance_test.gd`, `playtest.py`, and `gdtoolkit.linter`.
