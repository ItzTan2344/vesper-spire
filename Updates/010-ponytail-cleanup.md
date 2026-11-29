# 010: Ponytail cleanup (mini update)

- **Date:** 2026-11-26
- **Status:** approved (2026-11-26)
- **Asked by the user:** run a ponytail audit for over-engineering, then fix the findings I judged worth fixing. This is a mini update: it doesn't change behavior, apart from one change to the order of the reward chips.

## Decisions
All of these are my defaults for a small task.

1. **One currency list.** `StageReward.CURRENCIES` is now the only list of currencies, in top-bar order (Crystals, Gold, XP potions, Universal shards). The `Screen` top bar uses it. **Visible change:** the battle results reward chips now show Crystals before Gold.
2. **Currency loops.** `StageReward.add()` and `StageFlow.resolve()` loop over `CURRENCIES` instead of writing four lines each. The Stages repeat-results popup builds its chips from `CURRENCIES` + `Screen.CURRENCY_NAMES`, plus the boss-shard and gear rows, so its own copy of the currency names is gone.
3. **Shared screen helpers live on `Screen`.** `SLOTS`, `SLOT_ICONS`, `ROLE_ICONS`, `STAT_ROWS`, `stat_grid()`, `family_name()` and `gear_stats()` moved from the Troops screen to `Screen`. The Index screen no longer preloads the Troops screen script.
4. **One copy of each constant.** `SLOT_NAMES` is now on `Screen` (it used to be in both Hub and Team). `PlayerSave.BATTLE_SPEEDS` replaces the `SPEEDS` copies in Battle and Settings. `const VICTORY` is inlined where it was used.
5. **Removed:** `tests/sample_test.gd` (the 1 + 1 = 2 setup check) and the out-of-date "Equipping is M6" comment in `GearData`.
6. **Audit findings I didn't fix:**
   - `BattleEvent._to_string()` stays, because it makes test failures and debug prints readable.
   - `TroopCard._round_style` and `SkillBanner._make_portrait` keep their own styles. `Palette.panel_style` adds a shadow and 12px margins, so switching would change how the badges look or need just as many overrides.

## Changes
- `scenes/ui/screen.gd`, `scenes/troops/troops.gd`, `scenes/index/index.gd`, `scenes/hub/hub.gd`, `scenes/team/team.gd`, `scenes/battle/battle.gd`, `scenes/settings/settings.gd`, `scenes/stages/stages.gd`
- `scripts/meta/stage_reward.gd`, `scripts/meta/stage_flow.gd`, `scripts/meta/player_save.gd`, `scripts/resources/gear_data.gd`
- Deleted `tests/sample_test.gd`.
- **Verification:** headless gdUnit4 198/198 passing (199 minus the deleted sample test); `gdlint` clean; `gdformat --check` reports 65 files unchanged; `playtest.py smoke` exits 0; `playtest.py` exits 0.
