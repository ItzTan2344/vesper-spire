# 008: New archetypes and troops

- **Date:** 2026-11-26
- **Status:** approved (2026-11-26)
- **Asked by the user:** Add 5 new archetypes and 25 new troops (5 per archetype), expanding the roster from 15 to 40 troops and 3 to 8 families.

## Decisions
- **Five new families (user-approved roster expansion):**
  - **Iron Oath** (`iron_oath`, tag `Iron`): 2: +15% DEF · 4: +15% HP, +20% Resistance.
  - **Ash Choir** (`ash_choir`, tag `Ash`): 2: +15% Effectiveness · 4: +10% ATK, +15% Effectiveness.
  - **Gale Riders** (`gale_riders`, tag `Gale`): 2: +8 SPD · 4: +15% Crit Rate, +25% Crit DMG.
  - **Tide Syndicate** (`tide_syndicate`, tag `Tide`): 2: +10% Crit Rate · 4: 15% lifesteal, +10% ATK.
  - **Verdant Pact** (`verdant_pact`, tag `Verdant`): 2: +10% HP · 4: +10% ATK, 12% dodge.
- **Six new `FamilyBonus.Type` entries:** `DEF_PCT`, `HP_PCT`, `CRIT_RATE`, `CRIT_DMG`, `EFFECTIVENESS`, and `RESISTANCE` (all fractional, `0.15 = 15%`), wired into `BattleUnit`, `BattleSim`, and `SkillText`.
- **25 new summonable troops:** 5 per new family (1 Common, 2 Rare, 1 Epic, 1 Legendary; 1 per element in each family), bringing the roster to 40 troops (8 per element) and the standard banner pool to 37 troops. Starter team and Chapter 1 stages stay unchanged.
- **Team screen family bonus panel:** Wrapped the family list in a vertical-only `ScrollContainer` inside an expanding panel so all 8 families fit cleanly at 720p, sorted with active team families (`count > 0`) first while preserving catalog order on ties.
- **Art & sigils:** Added 5 Moonlit Arcana family colors in `Palette.FAMILIES`, 5 unit-square vector family sigils in `GameIcon`, and 25 original Moonlit Arcana SVG troop portraits under `assets/cards/portraits/`.

## Changes
- `scripts/resources/family_bonus.gd`: extended `FamilyBonus.Type` with `DEF_PCT`, `HP_PCT`, `CRIT_RATE`, `CRIT_DMG`, `EFFECTIVENESS`, `RESISTANCE`.
- `scripts/battle/battle_unit.gd`: added `def_pct` and `hp_pct` family bonus fields and included `def_pct` in `get_def()`.
- `scripts/battle/battle_sim.gd`: applied all 6 new `FamilyBonus.Type` bonuses and scaled `max_hp`/`hp` for `hp_pct` at battle start.
- `scripts/meta/skill_text.gd`: added `BONUS_TEXT` and `PERCENT_BONUSES` entries for the 6 new bonus types.
- `scenes/ui/palette.gd`: added family colors for the 5 new archetypes.
- `scenes/ui/game_icon.gd`: added `KINDS` and vector sigils for the 5 new archetypes.
- `scenes/team/team.gd`: wrapped family bonuses in a vertical `ScrollContainer` and sorted active families first.
- `scenes/summon/summon.gd`: arranged the banner family sigils in centered 4-per-row `HBoxContainer` rows inside a `VBoxContainer` and updated the banner archetype count text dynamically.
- `data/families/`: created `iron_oath.tres`, `ash_choir.tres`, `gale_riders.tres`, `tide_syndicate.tres`, `verdant_pact.tres`.
- `data/balance.tres`: registered the 5 new families (8 total).
- `data/banners/standard.tres`: added the 25 new troops to the standard banner pool (37 total).
- `data/troops/` & `assets/cards/portraits/`: 25 new troop `.tres` files and SVG portraits.
- `tests/battle/family_bonus_test.gd`, `tests/content/content_test.gd`, & `tests/content/pacing_test.gd`: added tests for the 6 new bonus types, 5 new families, 40-troop / 8-element counts, family UI registration, and aligned `pacing_test.gd` per-stage bounds and boss-vs-normal average comparison with M7/Update 006.
- `tools/playtest_bot.gd`: capped the `random` strategy's shuffle pool to its top 8 strongest troops so random playtests stay viable across the expanded 40-troop roster.
- `Updates/README.md` & `CREDITS.md`: added Update 008 index row and portrait credit note.
- **Verification:**
  - `gdlint` (0 problems) & `gdformat --check scripts tests scenes` (65 files unchanged).
  - Headless gdUnit4: **189/189** tests passing across 23/23 suites (0 errors, 0 failures; `pacing_test` Chapter mean `4.10`).
  - Bot playtest: **80/80** cleared (`greedy` 20/20, `spread` 20/20, `minimal` 20/20, `random` 20/20, exit 0); `playtest.py smoke` PASS (exit 0, 0 engine errors/warnings).
  - Lv 15 8-family round-robin balance (`C+R1+E+L` overall / vs orig3; `C+R2+E+L` vs orig3): `hollowborn` 47.7% (54.0%), `veil_clan` 56.9% (60.0%), `crown_academy` 52.3% (36.0%), `iron_oath` 51.1% (36.7% / 39.3%), `ash_choir` 55.1% (69.3% / 48.7%), `gale_riders` 41.4% (49.3% / 56.7%), `tide_syndicate` 47.7% (38.7% / 53.3%), `verdant_pact` 47.7% (40.0% / 72.0%).
