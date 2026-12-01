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

## Needs user decision

- Spire rewards (gold, potions, crystals per floor) are a first guess and are not part of the bot playtest economy. The campaign bots do not use the Spire, so `python tools/playtest.py` does not cover it.
- Missions rewards (10 to 45 crystals each, 40 bonus) add roughly 100 crystals a day at most. Confirm that fits the intended summon pace.
- Whether the Ascent should also pay a weekly bonus, and whether boons should have rarities, are left open.

## Not verified

- I did not hear the game or play a full rendered run by hand; checks were headless tests plus screenshots.
- I did not search the web for sources in any iteration (the loop asks for 1-2); the genre precedents above are from memory.
- The full bot playtest (`python tools/playtest.py`, minutes) was not rerun. `python tools/verify.py` (tests, lint, format, content, smoke) passed after each iteration.
