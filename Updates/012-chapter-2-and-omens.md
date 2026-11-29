# 012: Chapter 2 and Stage Omens

- **Date:** 2026-11-26
- **Status:** approved (2026-11-26)
- **Asked by the user:** design more campaign stages. Creative freedom is left to me. Follow the existing design and mechanics philosophy, but make the new stages unique and different. Follow-up (same update): add a stage tuning tool that makes balancing convenient for future AI agent sessions.

## Decisions

### Settled with the user (2026-11-26)
| Decision | Choice |
|---|---|
| Scope | **Chapter 2, "The Saltglass Coast", 10 stages.** It features the 5 families from 008 (Iron, Ash, Gale, Tide, Verdant), which no stage used as enemies before. |
| What sets it apart | **Stage Omens:** each Chapter 2 stage has one field rule, shown on the stage row and in battle. |
| Bosses | **3 new boss-only troops:** Iron Oathkeeper Brann (2-4), Tide Queen Maresh (2-7) and Ash Hierophant Vael (2-10). Gale Riders and Verdant Pact bosses wait for a later chapter. |
| Gear | **3 tier 4 pieces** (Oathbreaker Edge, Tidewall Mail, Cantata Bell), one from each Chapter 2 boss. The normal stages drop tier 2/3. |
| Level range | **Lv33 → 60** (user, changed from the approved Lv32→50 once it was built). Lv32→50 raised enemy stats only ~35% over the chapter, against ~145% in Chapter 1, so pacing accounts outgrew it and cleared 2-7 to 2-9 with ~0 repeats. Stage level is the one lever that changes player difficulty without moving the reference-team bands. The cap needs 5★ (Lv60). |

### My defaults
1. **An omen has two parts** (this replaces the "omen = a shared passive" draft):
   - **`bonuses`**: battle-start stat bonuses, reusing the `FamilyBonus` types, for every unit that meets an optional `condition`. I made these a separate channel because of the "a re-applied status replaces the old one" rule: an omen buff stored as an ATK Up status would be wiped by the first skill that applies ATK Up.
   - **`passive`**: a `SkillData` passive that every unit on both sides also has, with the unit itself as owner (so Burn and heals scale off its own ATK). It runs through the existing trigger code.
   - Both are pure `.tres` data in `data/omens/`. BattleSim has one new handler (`_passives`) and one bonus loop.
2. **Omens are symmetric.** Most favor an element or family, so the counterplay is team building.
3. **Two new conditions:** `UNIT_ELEMENT` and `UNIT_FAMILY` (the owner's or caster's own element or family). `ConditionData` gained an `element` field.
4. **Display:** the stage row has a purple ★ omen chip whose tooltip is the rule from `SkillText.omen()`. The battle header reads "Omen: name" with the same tooltip. Omen passives in battle get a quick purple tag instead of a full cast, because some fire every turn. Negative bonuses read "−25% ATK".
5. **Multi-chapter plumbing:** `Catalog.chapters` (from `Catalog.CHAPTERS`) and the flat `Catalog.stages` replace `Catalog.chapter`. `StageFlow.is_unlocked` takes the flat list, so 2-1 opens when 1-10 is cleared. The Stages screen shows a heading per chapter. The hub hint, Settings "unlock all", capture, the bots, `sim.py` and the tests all use the flat list. Stage ids are `stage_2_01` … `stage_2_10`, so old saves keep working.
6. **Difficulty targets are unchanged** (reference teams with no Legendaries: 70–85% on normal stages, 50–65% on bosses; pacing 1.5–9 per stage and a 3–8 chapter mean, bosses ≥ normal). `pacing_test` now checks **each chapter on its own**.
7. **Rewards** continue Chapter 1's curve: gold 1460 → 2900 (+160 per stage), 5 Crystals, first clear 100 (250 on bosses), XP potions 1 + level/3, and 5 troop shards plus 1 universal shard on bosses.
8. **Content tests that had to change:** 43 troops (5 per family, +1 for the 3 families with a Chapter 2 boss); the "every element has exactly 8 troops" check became "element counts within 1 of each other" (the bosses add one Fire, Dark and Light); gear is 4 tiers × 3 slots.
9. **Boss portraits** are mirrored versions of their family's same-element portraits (Iron Halberdier, Tide Broker, Ash Seraph) with a gold crown and a boss ring. They're placeholders in the same Moonlit Arcana style, all our own art, so there's nothing new to credit.
10. **Theme drift from tuning:** to hit the bands and pacing, some lineups bring in "hired" troops from outside the featured families (for example, Gale Tempest and Tide Admiral at the Iron camp, and Solenne at the Drowned Exchange). Requiem was cut from +30% to +15% ATK, because at +30% stage 2-9 fell under the pacing floor.

### Chapter 2 as built
| # | Stage | Lv | Enemies (Front, Mid, Mid, Back) | Omen |
|---|---|---|---|---|
| 2-1 | Saltwind Pier | 33 | iron_halberdier, iron_banneret, ash_chanter, tide_corsair | Low Tide: Water units +15 SPD |
| 2-2 | Gullcry Cliffs | 35 | iron_squire, gale_scout, gale_tempest, gale_herald | Crosswind: every unit +20% Crit Rate, +30% Crit DMG |
| 2-3 | Rustfield Camp | 37 | gale_tempest, ash_cantor, iron_squire, tide_admiral | Cold Iron: every unit −25% ATK |
| 2-4 Boss | Oathbreaker's Bastion | 40 | oathkeeper_brann, tide_beacon, iron_banneret, iron_halberdier | Iron Vow: Iron Oath units +30% DEF, +20% Resistance |
| 2-5 | Mirewood Shrine | 42 | verdant_stag, tide_corsair, iron_halberdier, verdant_mystic | Overgrowth: Nature units heal 25% ATK at turn start |
| 2-6 | Smuggler's Grotto | 44 | verdant_archdruid, tide_admiral, tide_deckhand, tide_beacon | Black Market: a kill gives the killer +30% ATK |
| 2-7 Boss | The Drowned Exchange | 50 | solenne, queen_maresh, ember_seal_weaver, gale_reaver | Undertow: Fire units −15 SPD |
| 2-8 | Cinderbell Steps | 55 | ash_bellringer, ash_canticle, tide_admiral, verdant_stag | Ashfall: every unit Burns for 10% of its own ATK each turn |
| 2-9 | Choir Spire | 59 | hexwright_corvin, ash_seraph, iron_warden, gale_reaver | Requiem: an ally death gives each survivor +15% ATK |
| 2-10 Boss | The Last Cantata | 60 | drowned_maw, hierophant_vael, verdant_stag, verdant_acolyte | Silent Hymn: every unit −30% Effectiveness |

### Follow-up: `tools/tune.py` (user-approved, same update)
Balancing Chapter 2 took most of this update's time: the reference band and pacing barely correlate, stages chain through farming, and I ran ad hoc scratch scripts. The tool turns that loop into one command (my defaults for its shape):
- **Python launcher + `tools/tune_run.gd`**, next to `sim.py`. It reuses its engine path and disposable user-data directory. Options go to Godot as a JSON spec file, not positional args, so new options don't break the argument order.
- **`pacing` mode** replays `pacing_test.gd`'s policy (it calls the test's `clear_stage` and `prepare_team`, so there is only one policy) and prints per-stage means and per-chapter checks. Exit 100 on failure. Its numbers match the test exactly.
- **Stage mode** scores variants (`--swap`, `--level`, `--ref`, `--sweep`, `--search`, `--pool`) on the reference band and on a **first-try** proxy: the win rate of pacing accounts as they arrive at the stage. The proxy aims (10–25% normal, 0–15% boss) are calibrated on this update's stages. It's a heuristic, and the tool says so.
- **For agents:** `--json` prints one machine-readable line, bad input exits 2 with a `TUNE ERROR` line, and the docstring (`-h`) carries the workflow lessons. `AGENTS.md` documents it.

## Results
| Stage | Reference win % (round-cap losses), 200 seeds | Pacing: mean repeat clears |
|---|---:|---:|
| 2-1 | 80.0 (0) | 2.21 |
| 2-2 | 77.5 (0) | 1.63 |
| 2-3 | 76.0 (31) | 4.13 |
| 2-4 | 56.0 (31) | 4.96 |
| 2-5 | 77.5 (4) | 3.13 |
| 2-6 | 80.0 (2) | 4.63 |
| 2-7 | 53.5 (0) | 4.13 |
| 2-8 | 75.0 (26) | 1.54 |
| 2-9 | 79.0 (0) | 3.00 |
| 2-10 | 53.0 (14) | 1.92 |

- Chapter 2 pacing mean is **3.13** (bosses 3.67 vs normal 2.90). Chapter 1 is unchanged at 3.96.
- `python tools/playtest.py`: **80/80** accounts clear both chapters with no stalls. Late-chapter bot win rates, counting farming fights: 2-9 33%, 2-10 25%. That's similar to stage 10 before 011.
- **Known rough edges:** 2-8 sits just over the pacing floor (1.54). That's deterministic, so it won't flake, but it's the first stage to watch if content changes. 2-3 (Cold Iron, a deliberate slog), 2-4 and 2-8 lose 13–16% of reference fights to the round cap.

## Changes
- **New scripts:** `scripts/resources/omen_data.gd`.
- **Engine:** `battle_sim.gd` (omen param, omen bonuses, `_passives` replaces `_has_trigger`, pending entries carry their passive, 2 condition handlers), `condition_data.gd`, `stage_data.gd` (`omen`), `skill_text.gd` (`omen()`, condition text, negative bonus sign).
- **Meta:** `catalog.gd` (`CHAPTERS`, `chapters`, `stages`), `stage_flow.gd` (`is_unlocked` on the flat list, `simulate` passes the omen).
- **Scenes:** `stages.gd` (chapter headings, omen chip), `hub.gd`, `settings.gd`, `battle.gd` (omen in the header, quick omen tags, passes the omen to the sim), `palette.gd` (`OMEN`).
- **Tools:** `playtest_bot.gd`, `sim_run.gd`, `capture.gd` (flat list; the sims pass the omen). New: `tools/tune.py` + `tools/tune_run.gd`. `AGENTS.md` documents `tune.py`.
- **Data:** `data/stages/chapter_2.tres` + `stage_2_01…10.tres`, `data/omens/` (10), `data/troops/oathkeeper_brann.tres`, `queen_maresh.tres`, `hierophant_vael.tres`, `data/gear/*_t4.tres`, 3 SVG portraits.
- **Tests:** new `tests/battle/omen_test.gd` (7: bonuses on both sides, element and family conditions, the omen passive per unit with self as owner, own + omen passive both fire, the trigger condition checks the owner, text). `stage_flow_test.gd` adds the cross-chapter unlock. `content_test.gd` adds every-chapter shape (10 stages, bosses 4/7/10, levels rising across chapters to 30/60), omens only in Chapter 2, and tier 4 only from Chapter 2 bosses. `stage_balance_test.gd` and `pacing_test.gd` cover all chapters.
- **Verification:** `python tools/check.py` passes (import ok, **208/208** tests, gdlint and gdformat clean). `python tools/playtest.py smoke` exit 0. `python tools/playtest.py` 80/80. Screenshots of the Stages screen (Chapter 2 rows) and a Chapter 2 battle look right.
