# 061: Troop and comp balance pass

- **Date:** 2026-12-18
- **Status:** approved (2026-12-18)
- **Asked by the user:** Check game balance for individual troops and comps. It doesn't need to be perfect, but aim for 50-50 or 45-55 matchups. Work on a new branch off `main`; another agent works on a separate branch.

## Decisions

Defaults I picked (the user set only the 45–55% target):

- **How a troop is measured.** I used its mean win rate in random teams with one troop of each rarity (common, rare, epic, legendary), any family, against other random teams. Each troop is compared only with troops of its own rarity, because a rarity fills one team slot. One-on-one duels are reported, but I didn't tune to them: supports and healers lose duels by design.
- **How a comp is measured.** A comp is a four-troop team from one family with one troop per rarity. Every comp plays every comp of the other families. The target is each family's overall win rate. Head-to-head family pairs still range widely (about 10–90%), which leaves room for counters. I didn't try to flatten those.
- Every pairing is played with each team as attacker and as defender, so the round-cap rule (the attacker loses) cancels out. Everything runs at Lv20 with no gear. The front slot holds the troop with the most HP, as in rival duel teams.
- **Troop lever.** I scaled HP and ATK by the same factor and left kits alone. This gave three damped rounds. ATK also scales heals and burns.
- **Comp lever.** I tuned the 4-member family bonuses only. Two-member bonuses stayed the same, so mixed teams barely move. Crown Academy's 4-member +15% ATK was removed: at the tuned value it would have read as "+3% ATK".

## Results (tools/matchup_sim.py)

| Measure | Before | After |
|---|---|---|
| Troops, mixed teams (74 troops) | 19.7–72.2%, 32 outside 45–55 | 45.8–53.9%, 0 outside |
| Family comps, overall (10 families) | 13.7–77.8%, 10 outside | 47.6–51.9%, 0 outside |

The after column uses the default mixed and comps runs at merge time. Thornveil Matriarch scored 44.97%, which the tool rounds to 45.0% and marks LOW. I left stats unchanged given the small difference from the target.

## Changes

- New tool `tools/matchup_sim.py` (+ `matchup_sim_run.gd`). It has three modes: `solo`, `mixed` and `comps`. It runs on the shared engine workers and prints marked rows outside 45–55.
- `data/troops/*.tres`: HP and ATK scaled together for 63 of 74 troops over three damped rounds.
- `data/families/*.tres`, 4-member bonuses:
  - Ash ATK 0.20→0.19
  - Astral ATK 0.15→0.14
  - Crown: ATK 0.15 removed, EFF 0.15→0.12
  - Gale CRIT 0.20→0.26
  - Hollowborn ATK 0.15→0.19
  - Iron: new ATK 0.10
  - Prism: HP 0.10→0.15, new ATK 0.17
  - Tide ATK 0.20→0.28
  - Veil DODGE 0.15→0.14
  - Verdant ATK 0.18→0.11
- `tests/battle/family_bonus_test.gd`: the four-Hollowborn ATK total is now 0.29.

- `tools/stages/tune_run.gd`: `--search` skips empty enemy slots. It used to crash on three-enemy stages such as 1-7.
- `tests/battle/family_bonus_test.gd`: the expected values for the new family bonuses changed to match: Iron, Ash, Gale, Tide, Verdant and Veil.
- `tools/README.md`: added a row for `matchup_sim.py`.

## Stage retune

The troop changes moved 28 of 30 stages out of their reference band, and two fresh pacing accounts stalled. **The user chose to retune the stages in this update.** I fixed them in three steps:

1. I re-picked reference teams with `find_ref.py`. Reference teams are only test fixtures and contain no Legendaries.
2. I fixed pacing with the tuner's enemy swaps, one failing stage at a time and in campaign order, because each stage's farming feeds the next.
3. I re-picked the four reference teams the swaps had pushed out of band.

Defaults I picked:

- A swap never raises a stage's Legendary count. Normal Chapter 1 stages stay free of Legendaries, and a Legendary is only ever swapped for another Legendary.
- Boss troops are never swapped.
- Boss 1-7 had only three enemies and became trivial. Its empty back slot now holds a Common (Ash Acolyte).
- Stage 1-1 still mirrors the starter team's commons. Two of its enemies changed to keep the starter-win test (at least 16/20) and the reference band.

Stages changed (enemy swaps are old→new):

- `stage_01`: enemies greenbook_freshman→astral_novice, cinder_ghoul→gale_scout
- `stage_02`: new reference team
- `stage_03`: enemies mist_initiate→veil_whisper
- `stage_04`: enemies drowned_maw→verdant_sentinel
- `stage_05`: enemies mist_initiate→hexwright_corvin; new reference team
- `stage_06`: enemies greenbook_freshman→gale_outrider
- `stage_07`: enemies empty→ash_acolyte; new reference team
- `stage_08`: enemies ember_seal_weaver→tide_bosun; new reference team
- `stage_09`: enemies hexwright_corvin→ember_seal_weaver; new reference team
- `stage_10`: enemies gale_lancer→veil_whisper; new reference team
- `stage_2_01`: new reference team
- `stage_2_02`: enemies gale_herald→ash_prelate; new reference team
- `stage_2_03`: enemies gale_tempest→ash_seraph, ash_cantor→gale_scout, iron_squire→greenbook_freshman; new reference team
- `stage_2_04`: enemies tide_beacon→gale_lancer; new reference team
- `stage_2_05`: new reference team
- `stage_2_06`: enemies tide_deckhand→gale_scout; new reference team
- `stage_2_07`: enemies solenne→prism_surveyor; new reference team
- `stage_2_08`: enemies ash_bellringer→astral_stargazer, ash_canticle→gale_tempest, tide_admiral→gale_reaver, verdant_stag→veil_blade; new reference team
- `stage_2_09`: enemies ash_seraph→iron_justicar
- `stage_2_10`: enemies drowned_maw→veil_blade, verdant_acolyte→iron_chaplain; new reference team
- `stage_3_01`: enemies gale_lancer→shade_courier, gale_herald→ember_seal_weaver; new reference team
- `stage_3_02`: enemies tide_beacon→iron_chaplain, gale_lancer→tide_broker; new reference team
- `stage_3_03`: enemies mist_initiate→bone_lantern, tide_beacon→crown_marshal; new reference team
- `stage_3_04`, `stage_3_06`, `stage_3_07`, `stage_3_08`, `stage_3_09`, `stage_3_10`: new reference team (3_06 also swaps rotroot_stalker→tide_deckhand)

Pacing after the retune, as mean repeat clears: Chapter 1 is 4.08, Chapter 2 3.80 and Chapter 3 3.97. No account stalls.

## Verification

`python tools/verify.py` passed on the merged tree with 436 Godot tests and 22 Python tests, including stage balance, pacing, content, smoke, lint and format.

## Not done

- Head-to-head family pairs still range from about 10% to 90%. Only each family's overall rate is in band.
- Kits were not changed, only HP and ATK. Some troops reach the band by stats alone even though their kit is the real outlier: Ihara needed about +40%, Tide Bosun about −30%.
- Spire floors, rival duels and boon values weren't re-checked. They use the same troops, so their difficulty has shifted.
