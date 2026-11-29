# 009: Architecture deepening

- **Date:** 2026-11-26
- **Status:** approved (2026-11-26)
- **Asked by the user:** run the improve-codebase-architecture review and apply the improvements directly, with no HTML report and no grilling. Subagents were allowed for this session; one read-only subagent did the exploration.

## Decisions
These are my defaults for a refactor that preserves behavior. No gameplay or balance numbers changed.

1. **Family bonus activation lives in one place.** `FamilyData.active_bonuses(count)` is the only place the "N members turns a bonus on" rule lives. `BattleSim` and the Team screen both call it, so the panel can't disagree with the battle.
2. **A family-bonus type is one table row.** `FamilyBonus.EFFECTS` maps each type to the BattleUnit field it adds to and whether its value is a fraction. `BattleSim._add_bonus` (previously an 11-arm `match`) and `SkillText` (previously a separate `PERCENT_BONUSES` list) both read it. A new type is now one row plus its BattleUnit field (§6 "one new handler"). A test checks that every type has a row and a real field.
3. **Stat statuses are one table.** `EffectData.STAT_EFFECTS` maps each status to [stat, +1/-1], and `EffectData.status_sign()` is built on it. `BattleUnit` getters, SkillText, the battle screen's buff glow and TroopCard's arrows all read it. This removed four hand-kept lists.
4. **Battle playback reads the log, not the rules.** `SKILL_USED` events now carry `basic`, so the battle screen no longer re-derives skill choice. `_finish` takes `won: bool` instead of comparing the title string to `"Victory!"`.
5. **The team-slot rule is pure.** `PlayerSave.set_team_slot` enforces "a troop is never in two slots". The Team screen calls it, and it has a unit test.
6. **Family lookup by id:** `BalanceData.family(id)` replaces the hand-written loops in TroopCard and the Troops screen.
7. **Small visible change:** the floating status text in battle now uses the Index names ("ATK Up") instead of the enum name capitalized ("Atk Up").
8. **Bug fix found while verifying: StringName ordering.** In Godot, `StringName < StringName` compares interned pointers, not text. The playtest bot's tie-breaks depended on memory layout, so any code change, even one that changed no rules, could change bot results. The same applied to the Index, Troops and Team list orders. All of these now compare `String(a) < String(b)`, as `pacing_test.gd` already did. Playtest numbers therefore differ from the ones recorded in Update 008: the old numbers came from arbitrary pointer-order tie-breaks.

### Follow-up (same update, asked by the user)
9. **Typed stage reward.** `StageFlow.resolve` returns a `StageReward` instead of an untyped dictionary, so a mistyped field is a parse error instead of a silently missing chip. `StageReward.CURRENCIES` lists the save currencies, and the battle results screen loops over it. `StageReward.add()` builds the Stages repeat-run totals, which replaces the hand-kept key list there.
10. **One team-picking policy.** `StageFlow.ranked_troops` (rarity, then level, then id) and `StageFlow.place_team` (highest base HP in Front) replace three copies in `playtest_bot.gd`, `pacing_test.gd` and `full_loop_test.gd`. `TroopData.RARITIES` is now the one rarity order, replacing the bot's `RANK`, the tests' `RARITY_RANK` and the Troops screen's `RARITY_ORDER`. `full_loop_test` now uses the same policy. It used to sort by rarity only, with no tie-break.
11. **Battle cards and turn-bar tooltips show battle-start stats.** Family bonuses are included and statuses are not, through `BattleUnit.get_atk/def/spd(with_statuses := false)`. The SPD shown now matches the turn order.
12. **Not done, on purpose (deletion test fails):**
    - Moving family colors onto `FamilyData` wouldn't make adding a family a data-only change, because the GameIcon sigil is still code. `content_test.gd` already checks that every family has a Palette color and a GameIcon kind.
    - Passing `reduce_effects` into TroopCard as a setting would only move the global read into `battle.gd` and add a value to keep in sync.

## Changes
- `scripts/resources/family_bonus.gd`: `EFFECTS` table, `unit_field()`, `is_percent()`.
- `scripts/resources/family_data.gd`: `active_bonuses(count)`.
- `scripts/resources/balance_data.gd`: `family(id)`.
- `scripts/resources/effect_data.gd`: `STAT_EFFECTS`, `status_sign()`.
- `scripts/battle/battle_unit.gd`: getters read `STAT_EFFECTS`.
- `scripts/battle/battle_sim.gd`: table-driven `_add_bonus`, `active_bonuses`, sets `SKILL_USED.basic`.
- `scripts/battle/battle_event.gd`: `basic` field.
- `scripts/meta/skill_text.gd`: dropped `STAT_STATUS` and `PERCENT_BONUSES`; added `status_name()`.
- `scripts/meta/player_save.gd`: `set_team_slot()`.
- `scenes/battle/battle.gd`, `scenes/battle/troop_card.gd`, `scenes/team/team.gd`, `scenes/troops/troops.gd`, `scenes/index/index.gd`: use the above; `String` tie-breaks.
- `tools/playtest_bot.gd`: `String` tie-breaks.
- Tests: `family_bonus_test.gd` (activation rule, every bonus type maps to a field, family lookup), `status_test.gd` (every stat status moves its stat in its direction), `rotation_test.gd` (`basic` flag), `player_save_test.gd` (`set_team_slot`), `battle_screen_test.gd` (synthetic events now set `basic`).
- Follow-up: new `scripts/meta/stage_reward.gd`; `stage_flow.gd` (`resolve` → `StageReward`, `ranked_troops`, `place_team`); `troop_data.gd` (`RARITIES`); `battle_unit.gd` (`with_statuses`); `battle.gd`, `troop_card.gd`, `stages.gd`, `troops.gd`, `index.gd`; `tools/playtest_bot.gd` (`_stronger`/`RANK` removed); `pacing_test.gd`, `full_loop_test.gd` use the shared policy. New tests: ranking, placement, reward totals plus currency icons (`stage_flow_test.gd`), and battle-start stats (`status_test.gd`).
- **Verification:**
  - Headless gdUnit4 199/199 passing; `gdlint` clean; `gdformat --check` reports 66 files unchanged.
  - After the follow-up, the full 80-run `playtest.json` is identical to the run before it, so the shared team policy picks exactly what the bot used to.
  - `playtest.py smoke` exit 0; `playtest.py` 80/80 cleared.
  - Behavior preservation: a copy of the project with the original code plus the same bot tie-break fix produced the same `playtest.json` runs as the new code (24 runs, seeds 0–5).
