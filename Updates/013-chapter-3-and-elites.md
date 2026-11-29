# 013: Chapter 3 and Elite affixes

- **Date:** 2026-11-27
- **Status:** approved (2026-11-27)
- **Asked by the user:** start Chapter 3. The user had no ideas, so the creative direction is left to me. Subagents are allowed.

## Decisions

### Settled with the user (2026-11-27, godot-grill)
| Decision | Choice |
|---|---|
| Level headroom | **Raise the star cap to 7★ (Lv80).** The 6★→7★ step costs **3 duplicates** (13 in total). Chapter 3 runs at about **Lv62 → 80**, and tuning sets the exact levels. Chapters 1–2 don't change. |
| Chapter mechanic | **Elite affixes:** 1–2 enemies per stage carry a visible affix. Affixes are enemy-only (asymmetric, unlike omens). |
| Omens | **None in Chapter 3.** Each chapter keeps one identity. |
| Bosses | **3 new boss-only troops:** a Gale Riders boss (3-4) and a Verdant Pact boss (3-7), which close 012's deferred bosses, plus a second Veil Clan boss as the finale (3-10). |
| Gear | **No new tier. Tier 4 drops more often** (user's custom answer). |
| Subagents | **Side work only:** one subagent draws the 3 boss SVG portraits. Stage building and tuning stay with me, because stages chain through farming and parallel Godot runs fight over the `.godot` cache. |

### My defaults (creative freedom given; open to change)
1. **Theme: "Chapter 3: The Windmoor Wilds".** It climbs the Gale Riders' storm highlands, goes through the Verdant Pact's old forest, and ends in the Veil Clan's hidden sanctum.
2. **Bosses** (each name follows the `<tag> <1–2 words>` rule; the elements keep the element counts within 1 of each other):

   | Stage | Boss | Element | Role idea |
   |---|---|---|---|
   | 3-4 | Gale Stormlord Kestrel | Nature | Fast striker. The kit leans on SPD and Crit, the Gale identity. |
   | 3-7 | Verdant Elder Morrow | Water | Sustain caster: team heals, and dodge from the Verdant identity. |
   | 3-10 | Veil Nightwarden Sable | ~~Dark~~ **Fire** (changed in tuning, see Results) | Finale. Seals and Stuns, with ATK/SPD Down on the whole enemy team. |

   Each boss reuses its family's existing effect types; no new status types. Portraits use the same Moonlit Arcana style as the Chapter 2 bosses (gold crown, boss ring), drawn fresh by the subagent.
3. **Affix shape (pattern):** an affix is **battle-start bonuses + one passive on a single unit**, the same two channels omens use. A new `AffixData` Resource (`id`, `display_name`, `bonuses`, `passive`) goes in `data/affixes/`, and `OmenData` extends it, adding only its `condition`. `StageData.affixes` is slot-indexed like `enemies` (null = not elite). In BattleSim, `_passives` gains one more source and the bonus loop runs once per elite.
   - *Rejected:* "Elite X" copies of `TroopData`. They would duplicate content, clutter the Index and drift from the base kits.
4. **Affix set** (8 planned, 7 shipped, all built from existing bonus types, effects and triggers):

   | Affix | Rule |
   |---|---|
   | Hasted | +25 SPD |
   | Bulwark | +40% HP, +20% DEF |
   | Thorned | When hit, deals 30% ATK back to the attacker |
   | ~~Vampiric~~ | ~~30% lifesteal~~ (cut: no stage used it after tuning, so it would be dead data) |
   | Wrathful | When an ally dies, ATK Up for the rest of the battle |
   | Regrowing | Heals 30% ATK at the start of its turn |
   | Elusive | 25% dodge |
   | Warded | +40% Resistance, +20% Effectiveness |

   Tuning may change the numbers. A "shield on the first hit" affix is out: there's no shield mechanic, and I'm not adding one.
5. **Elites per stage:** 1 on normal stages, 2 on bosses (the boss plus one other). Tuning can move this.
6. **Display:** an elite's battle card gets a red "ELITE" chip with the affix name; its tooltip is the rule from `SkillText`. The stage row shows affix chips the same way it shows the omen chip, and affix passives get the quick tag in battle, like omen passives.
7. **7★ plumbing:** `max_stars = 7` and `star_costs` gets one more step (3). Any UI or test that assumes 6 stars gets fixed. Duplicates now turn into Crystals only after 7★.
   - **Star display (user, 2026-11-27):** cards never show more than **6 star slots**. Stars past 6 start a new **tier** that recolors the slots from the left. At 7★ the first star turns **purple–orange** and the other five stay gold; an 8★ would recolor the second star, and so on. Rule: slot `i` (0-based) of a troop with `s` stars shows tier `(s − 1 − i) / 6 + 1` when `i < s`, and is empty otherwise. The 6-slot row width is presentation and stays in the card code. Tier colors go in `Palette`: tier 1 = the current gold, tier 2 = a purple-to-orange gradient star. A later tier needs only one more palette entry.
8. **Gear "more often":** every Chapter 3 stage drops a **tier 4** piece, not only the bosses, which makes tier 4 farmable on 10 stages instead of 3. The global 25% repeat drop chance stays. *If "more often" should also mean a higher repeat drop chance, that's one extra field.*
9. **Rewards** continue Chapter 2's curve: gold +160 per stage from 3060, 5 Crystals, first clear 100 (250 on bosses), XP potions 1 + level/3, and 5 troop shards plus 1 universal shard on bosses.
10. **Targets unchanged:** reference teams (no Legendaries) win 70–85% on normal stages and 50–65% on bosses. Pacing is 1.5–9 per stage with a 3–8 chapter mean, and bosses ≥ normal. Tune with `tools/tune.py`, in order.
11. **Stage ids** are `stage_3_01` … `stage_3_10`, in `data/stages/chapter_3.tres`.

### Changed during tuning (my calls)
12. **Elites per stage moved:** normal stages have 1–2 elites and bosses 2–3. 3-10's two elites sit on Mist Initiate and Sage Ihara, not on Sable.
13. **Warded is the main balance lever.** It's the one change that makes a stage harder for the pacing accounts (Legendary-heavy, statuses landing on them) while barely moving the no-Legendary reference team. On 3-2 it moved first-try 28% → 17% with the reference team unchanged at 75%.
14. **Sable became Fire and a debuffer.** Four Veil Clan units on 3-10 switch on the Veil 4-member bonus, which made the finale either impossible for the reference team or trivial for the pacing accounts. Final kit: ATK 200 (was 320), SPD 114, Effectiveness 0.55, Thousand Seals 110% ATK with 45% ATK Down / SPD Down, Moonless Sever 210% ATK with a 30% Stun. Fire raised the reference win rate ~10 points at the same first-try. The portrait was recolored to the Fire palette to match. Element counts are now Fire 10, the others 9 (within 1).
15. **Morrow's heals lowered** (Monsoon Canopy 80% → 55%, Elder Bark 40% → 35%): full heals caused round-cap stalemates against the reference team.
16. **The reference team changes per stage group** (still no Legendaries): 3-1..3-3 Warden/Dryad/Canticle/Mystic, 3-4..3-7 Warden/Corvin/Canticle/Dryad, 3-8..3-10 Warden/Corvin/Dryad/Lumen. A random search over 600 non-Legendary teams found nothing better against the finale.
17. **Hired troops** again, as in Chapter 2: Tide Admiral and Hexwright Corvin at 3-1, Mist Initiate at 3-3, Tide Corsair in the forest, and Matron Vesk and Solenne in the Veil stages.

### Chapter 3 as built
| # | Stage | Lv | Enemies [affix] (Front, Mid, Mid, Back) |
|---|---|---|---|
| 3-1 | Stormstep Pass | 62 | gale_lancer, tide_admiral, gale_herald, hexwright_corvin [Hasted] |
| 3-2 | Hawkrest Ridge | 69 | tide_beacon [Bulwark], gale_tempest, gale_lancer, gale_herald [Warded] |
| 3-3 | Thunderfold Steppe | 70 | gale_reaver, mist_initiate, gale_tempest [Elusive], tide_beacon |
| 3-4 Boss | Eyrie of the Stormlord | 72 | iron_banneret [Bulwark], stormlord_kestrel [Elusive], gale_reaver, gale_herald |
| 3-5 | Mossgate Hollow | 73 | verdant_stag, verdant_dryad, tide_corsair [Hasted], verdant_mystic |
| 3-6 | Weeping Grove | 76 | shade_courier [Thorned], verdant_archdruid, rotroot_stalker [Elusive], verdant_mystic |
| 3-7 Boss | Heart of the Old Wood | 77 | shade_courier [Thorned], elder_morrow [Regrowing], verdant_acolyte [Warded], tide_corsair [Warded] |
| 3-8 | Lanternless Path | 78 | shade_courier [Elusive], matron_vesk, ember_seal_weaver, ihara [Warded] |
| 3-9 | Shrine of Hollow Masks | 79 | solenne [Bulwark], ember_seal_weaver, shade_courier [Wrathful], ihara |
| 3-10 Boss | The Unseen Sanctum | 80 | mist_initiate [Thorned], nightwarden_sable, shade_courier, ihara [Warded] |

## Results
| Stage | Reference win % (round-cap losses), 200 seeds | Pacing: mean repeat clears |
|---|---:|---:|
| 3-1 | 78.0 (10) | 2.92 |
| 3-2 | 75.0 (2) | 2.13 |
| 3-3 | 75.0 (16) | 3.00 |
| 3-4 | 53.0 (0) | 4.04 |
| 3-5 | 72.0 (1) | 4.50 |
| 3-6 | 72.5 (6) | 3.88 |
| 3-7 | 50.5 (11) | 3.96 |
| 3-8 | 77.0 (0) | 2.54 |
| 3-9 | 82.5 (0) | 3.00 |
| 3-10 | 50.5 (6) | 1.58 |

- Chapter 3 pacing mean is **3.15** (bosses 3.19 vs normal 3.14). Chapters 1 and 2 are unchanged (3.96 and 3.13).
- **Why Chapter 3 tunes differently:** pacing accounts reach Chapter 3 at Lv30–60, held back by stars, with 4 Legendary boss troops and tier 4 gear. They barely grow during the chapter, so each stage's repeat count is close to a geometric retry count, (1 − p)/p, where p is their per-attempt win rate. Stage level moves p far less than in Chapter 2.
- **Rough edges (all deterministic, so nothing flakes, but they're the first things to watch when content changes):** 3-7 and 3-10 sit at the reference floor (50.5%). 3-10 is just over the pacing floor (1.58). Bosses lead normal stages by only 0.05.
- `python tools/playtest.py`: **79/80** accounts clear all three chapters. One greedy account (seed 16) hit the attempt limit on 3-10. Greedy is the policy Update 011 left alone on purpose. 3-10 bot win rate is 22%, near 2-10's 25%.

## Changes
- **New scripts:** `scripts/resources/affix_data.gd` (`AffixData`). `omen_data.gd` now `extends AffixData` and keeps only `condition`.
- **Engine:** `battle_unit.gd` (`affix`), `battle_sim.gd` (`p_affixes` by defender slot, affix bonuses, affix passive in `_passives`), `stage_data.gd` (`affixes`), `skill_text.gd` (`affix()`; `omen()` and `affix()` share `_rule()`).
- **Sim call sites pass `stage.affixes`:** `stage_flow.gd`, `battle.gd`, `tools/playtest_bot.gd`, `tools/sim_run.gd`, `tools/tune_run.gd` (×2), `stage_balance_test.gd`.
- **Meta:** `catalog.gd` (`CHAPTERS` + chapter 3). `data/balance.tres`: `max_stars = 7`, `star_costs` + 3.
- **Display:** `troop_card.gd` (`set_elite()` chip; star row via `GameIcon.add_stars`), `troops.gd` (detail star row), `game_icon.gd` (`STAR_SLOTS`, `star_tier()`, `add_stars()`, `color_2` gradient star), `palette.gd` (`ELITE`, `STAR_TIERS`), `stages.gd` (affix chips), `battle.gd` (elite chips, quick affix tags).
- **Data:** `data/affixes/` (7), `data/troops/stormlord_kestrel.tres`, `elder_morrow.tres`, `nightwarden_sable.tres`, `data/stages/chapter_3.tres` + `stage_3_01…10.tres`.
- **Art (subagent):** `assets/cards/portraits/stormlord_kestrel.svg`, `elder_morrow.svg`, `nightwarden_sable.svg`. All original, nothing to credit.
- **Tests:** new `tests/battle/affix_test.gd` (4: bonuses only on the elite defender, HP affix scales max HP, the passive fires only for the elite with itself as owner, text). `battle_screen_test.gd` adds the star-tier rule and the 7★ card. `content_test.gd`: 46 troops (extra bosses counted across chapters), final levels 30/60/80, omens only in Chapter 2 and affixes only in Chapter 3, tier 4 from Chapter 2 bosses and every Chapter 3 stage. `upgrades_test.gd` reads `star_costs` / `max_stars` instead of hard-coded 6★ numbers.
- **Verification:** `python tools/check.py` passes (import ok, **213/213** tests, gdlint and gdformat clean). `python tools/playtest.py smoke` exit 0. `python tools/playtest.py` 79/80 (exit 100 for the one greedy stall above). Screenshots of the Troops screen (7★ tier star), Stages (Chapter 3 rows with affix chips) and the 3-7 / 3-10 battles (elite chips, boss portraits) look right.
