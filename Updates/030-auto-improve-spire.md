# 030: Auto-improve feature run (v2)

- **Date:** 2026-12-01
- **Status:** in progress
- **Asked by the user:** Follow `loop/loop-v2.md` and improve the game. Another agent works on a separate branch, so this run uses branch `auto-improve-v2-a` to avoid collisions. If the other branch also took number 030, renumber one of them on merge.

## Decisions

- Branch `auto-improve-v2-a` from `main` (3d096e8). Not pushed.
- Each iteration ships a headline feature with a test. All five iterations are logged here (the precedent from 022 and 023).

## Changes

### 1. The Spire (endless tower)

- The campaign ends after 30 stages; late-game players have nothing to climb. Pitches: users can now climb an endless tower; users can now get a "suggest best team" for a stage; users can now earn daily missions.
- Picked the Spire: the game is named for it, it is a headline mode, and it builds on the existing battle, omen and elite systems. Genre precedent from memory (AFK Arena's towers, Epic Seven's Abyss); I did not look these up this run.
- Floors are built from the floor number (`Spire.stage_for`), seeded, so the same floor is the same fight. Every fifth floor is a boss floor (two legendary enemies, +4 levels, two elites); omens every third floor from 3; one elite per floor from 6. Enemy level is 20 + 3 per floor.
- Numbers live in `data/spire.tres` (`SpireData`). The Spire opens after Stage 1-10. Winning a new floor pays crystals once (more on boss floors, a universal shard every tenth); replays pay gold and potions only.
- Save gains `spire_best` (older saves read as 0). Floors reuse the battle screen; a result on a Spire floor is paid by `Spire.resolve` and "Next Floor" continues the climb. Arenas cycle through the chapters every five floors.
- Tests: `tests/meta/spire_test.gd`, `tests/scenes/spire_screen_test.gd`, Hub link test.
