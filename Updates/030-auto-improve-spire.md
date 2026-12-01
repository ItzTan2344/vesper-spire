# 030: Auto-improve feature run (v2)

- **Date:** 2026-12-01
- **Status:** done, awaiting user approval
- **Asked by the user:** Follow `loop/loop-v2.md` and improve the game. Another agent works on a separate branch, so this run uses branch `auto-improve-v2-a` to avoid collisions. If the other branch also took number 030, renumber one of them on merge.

## Decisions

- Branch `auto-improve-v2-a` from `main` (3d096e8). Not pushed.
- Each iteration ships a headline feature with a test. All five iterations are logged here (the precedent from 022 and 023).

## Changes

### 1. The Spire (endless tower)

- The campaign ends after 30 stages; late-game players have nothing to climb. Pitches: users can now climb an endless tower; users can now get a "suggest best team" for a stage; users can now earn daily missions.
- Picked the Spire: the game is named for it, it is a headline mode, and it builds on the existing battle, omen and elite systems. Genre precedent from memory (AFK Arena's towers, Epic Seven's Abyss); I did not look these up this run.
- Floors are built from the floor number (`Spire.stage_for`), seeded, so the same floor is the same fight. Every fifth floor is a boss floor (one legendary enemy, +1 level, one elite; see iteration 5 for why); omens every third floor from 3; one elite per floor from 6. Enemy level is 20 + 3 per floor.
- Numbers live in `data/spire.tres` (`SpireData`). The Spire opens after Stage 1-10. Winning a new floor pays crystals once (more on boss floors, a universal shard every tenth); replays pay gold and potions only.
- Save gains `spire_best` (older saves read as 0). Floors reuse the battle screen; a result on a Spire floor is paid by `Spire.resolve` and "Next Floor" continues the climb. Arenas cycle through the chapters every five floors.
- Tests: `tests/meta/spire_test.gd`, `tests/scenes/spire_screen_test.gd`, Hub link test.

### 2. Suggest Team

- Players with 40+ troops can't tell which four to bring against a given stage. Pitches: users can now get the team most likely to win a stage; users can now earn daily missions; users can now see a replay of their last battle.
- Picked Suggest Team: the biggest friction between "I summoned more troops" and "I win", and it builds on the win-chance simulator. It was a decision-pending item in the 020 log ("suggest team"); I took the small default (apply only after confirmation).
- `TeamAdvisor.suggest` takes the eight strongest owned troops by built stats (HP + 4·ATK + 3·DEF), simulates all 70 four-troop combinations for six fixed seeds on the stage's enemies, omen and elites, and returns the best by win share, then by surviving HP. Slot order reuses the new `StageFlow.formation` (highest HP in Front), which `place_team` now calls too.
- UI: a **Suggest Team** button on the Stages preview and on each Spire floor opens a dialog with the team and "Win chance X% (now Y%)". Nothing changes until "Use this team".
- Tests: `tests/meta/team_advisor_test.gd`, a scene test on the Spire.

### 3. Daily Missions

- Nothing gives a reason to open the game on a given day. Pitches: users can now collect daily missions for crystals, gold and potions; users can now see a replay of their last battle; users can now rename and lock team presets.
- Picked Daily Missions: it turns every other system (fights, summons, leveling, the Spire) into a daily goal, and it needs no new art.
- Missions are `MissionData` resources in `data/missions/` (7 of them: win 3/10, fight 5, summon 1/5, level up 3 times, climb 2 Spire floors). Each local day three are drawn, seeded by the day number, so the set is stable within a day. The Spire mission only appears once the Spire is open. Finishing all three gives a bonus (`daily_count` and `daily_bonus_crystals` in `balance.tres`).
- Progress is derived, not hooked: the save stores the lifetime counters (wins, fights, pulls, summed levels minus one per troop, Spire floor) when a day starts, and progress is the difference. No existing battle, summon or upgrade code changed. `GameState.commit` rolls the day over. Default: days are local days; changing the system clock can skip a day, which is acceptable for a single-player game.
- Save gains `daily_day`, `daily_base`, `daily_claimed`, `daily_bonus` (older saves load with defaults). The Hub gets a Missions tile with a badge for rewards waiting.
- Tests: `tests/meta/missions_test.gd`, `tests/scenes/missions_screen_test.gd`.

### 4. Spire Ascent (roguelike boons)

- The tower is a fixed ladder; once you know it nothing surprises you. Pitches: users can now run a roguelike climb where each run builds a different team buff set; users can now watch a replay of their last battle; users can now trade duplicates for gear.
- Picked the Ascent. It reuses the tower's floors and the battle screen and adds the one thing a gacha team-builder lacks: choices during a run.
- A run starts at floor 1 with no boons. After every third floor you pick one of three boons (12 in `data/boons/`: ATK, DEF, HP, SPD, crit rate/damage, lifesteal, dodge, effectiveness, resistance, and two combos). A boon already owned isn't offered again. One defeat ends the run and drops the boons; the best floor reached is kept. Crystals pay only for floors beyond the best Ascent floor, so the tower's `spire_best` can't be skipped. The Ascent offer is seeded by a per-run seed.
- Boons reuse the family bonus types and attach to the player's side only through a new `BattleSim` argument (`p_boons`), so win-chance and Suggest Team estimates include them. The sim stays deterministic.
- The Spire screen has Tower and Ascent tabs. The battle screen hides Retry after an Ascent defeat and Next Floor while a boon is waiting.
- Save gains `ascent_floor`, `ascent_boons`, `ascent_offer`, `ascent_seed`, `ascent_best` (older saves load with defaults). `StageFlow.resolve_fight` and `StageFlow.next_stage` now dispatch campaign, tower and Ascent fights, which also kept `battle.gd` under the lint line cap.
- Tests: `tests/meta/ascent_test.gd`, Spire scene tests for the intro, offer and battle flow.

### 5. Stability pass: tuning, docs

- Used the tower with simulated teams instead of adding a fifth feature. An all-troops team at level 70 (7★) cleared normal floors easily but lost 0% on boss floors 15 and 20 (two legendaries, +4 levels, two elites), then won 100% on the floor after. A tower can't be skipped, so that was a hard wall at every fifth floor.
- Tuned in `data/spire.tres`: boss floors now have one legendary enemy (`boss_legends`, moved out of the script into data), +1 level and one elite. After the change a level-70 team clears about 29 floors and a level-80 team (the cap for 7★) about 35 to 40; a level-30 team clears about 4. Floors 14 to 16 and 19 to 21 now play as a smooth curve.
- Updated folder guides (`scripts/`, `scenes/`, `data/`, `tests/`) and the README for the Spire, Missions, Ascent and Suggest Team.
- `tools/capture.gd` also screenshots Missions, the Spire (sealed, boss floor, suggestion, Ascent intro, offer and run) and a Spire arena.

### 6. Ascent extras (follow-up after the user's decisions)

- Boon rarities: `BoonData.rarity` (common, rare, epic). Effects are unchanged, so rarity only changes how often a boon is offered: weights 6/3/1 in `data/spire.tres`. The choice screen and the boon chips are tinted by rarity. First guess was by eye; after the Codex playtest (below) they were reassigned by measured single-boon win-point gain: epic (30+ points) Ember Heart, Warlord's Banner; rare (8 to 14) Duelist, Vital Bloom, Heavy Blows, Keen Eye; common (under 6) Mirage Veil, Stone Skin, Hexbreaker, Vampiric Pact, Ironwill, Gale Step. Note this makes the strongest boons the rarest, so runs rarely see them; the weakest common ones still need the Codex buff trials.
- Weekly bonus: the first Ascent run each week to clear floor 12 pays 100 crystals once (`weekly_floor`, `weekly_crystals`). A week is a block of 7 local days (`Ascent.week_now`); the save stores `ascent_week_paid` (old saves read 0). The Ascent intro shows whether it is collected. `Ascent.resolve` takes the week as a defaulted parameter so tests pass it explicitly.
- Defaults I picked without asking (small): rarity changes offer odds, not strength; the week starts on the epoch's 7-day grid, not a calendar Monday. Rarity assignments are a first guess; the Codex playtest may show which boons are dominant.
- Tests: weekly pay once per week, rarer boons offered less often (300 seeded offers).

## Needs user decision

- Resolved by the user: Spire rewards go to Codex for a playtest (below); Missions rewards stay as they are; Ascent extras (weekly bonus, boon rarities) built in iteration 6.
- Weekly bonus size (100 crystals) and the 6/3/1 offer weights are first guesses.

## Codex Spire playtest

- Branch `auto-improve-v2-a-codex` (worktree `D:esper_spire-codex`), branched from `auto-improve-v2-a` at 1457e24, before iteration 6. Codex writes a Spire bot under `tools/` and `reports/spire_playtest.md`. It must not change balance data or this file. Nothing is merged or pushed.
- Results (Codex, OpenAI, run through its CLI; report at `D:\vesper_spire-codex\reports\spire_playtest.md`, which is gitignored; tooling `tools/spire_playtest.py` committed on the Codex branch). Tested at 1457e24, so **before** boon rarities and the weekly bonus. 30 campaign-end bot accounts; 0 crashes, errors or warnings; no replay-pay bug (24,540 Tower replays paid zero crystals or shards). Two greedy seeds stalled in the campaign (stages 2-3, 2-4), not in the Spire.
  - Tower: clear depth median 32 (range 29-44). Floor 33 is a wall (23% pooled win, stopped 16 of 30 accounts; Silent Hymn + Iron Oath + Regrowing). Boss floor 35 is 32%; floors 37-40 and 45 are near 0-10%. Suggest Team added 0.43 floors on average. Bosses 5-25 never stopped anyone.
  - Economy: Tower first clears average about 1,057 crystals (about 10.6 pulls) per account. A first Ascent run adds about 1,765 crystals (about 17.6 pulls) on top, because Ascent keeps its own best floor and pays first-clear crystals again. Best Tower replay gold is about 80% of the best campaign gold rate; XP potions about 24%.
  - Ascent: boons add 24 floors on average (median 56 vs 32 without). Ember Heart (+30 win points) and Warlord's Banner (+27.5) dominate; Gale Step (+0.3), Ironwill (+2.9), Hexbreaker and Vampiric Pact (+3.2) barely matter. All 12 boons are collected by floor 36.
  - Fit with iteration 6: the first rarity guess did not match (Ember Heart was rare, Vampiric Pact epic), so rarities were reassigned by measured strength (see iteration 6).
- Codex's proposed trials, **not applied** (balance changes need a decision): floor 33 Regrowing to Hasted or level 112; floor 35 level 121; Ascent first-clear crystals 8 normal / 30 boss (cuts about 1,765 to about 684); `boon_every` 3 to 5; Ember Heart +18% ATK, Banner +10% ATK / +12% HP, Vampiric Pact lifesteal 18%, Gale Step +20 SPD; Tower `potions_per_floor_step` 4 to 2 with +25 gold per floor.
- Caveats from Codex: hourly rates are modelled from turns, accounts do not upgrade from Spire income, a sandbox denied its git index write (I committed its files), and Godot needed a temporary local CA bundle for startup on its run.

## Not verified

- I did not hear the game or play a full rendered run by hand; checks were headless tests plus screenshots.
- I did not search the web for sources in any iteration (the loop asks for 1-2); the genre precedents above are from memory.
- The full bot playtest (`python tools/playtest.py`, minutes) was not rerun. `python tools/verify.py` (tests, lint, format, content, smoke) passed after each iteration.
