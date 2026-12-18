# 059: Auto-improve feature run

- **Date:** 2026-12-18
- **Status:** in progress
- **Asked by the user:** Follow `loop/loop-v2.md` and improve the game in ways I like, branching off `main`.

## Decisions

- Branch `auto-improve` off `main` at `9c187da` in a separate git worktree so the concurrent `balance-pass` branch stays untouched.
- No subagents.
- Baseline: `python tools/verify.py --fast` passed in 14s after cold worktree import (content, gdlint, gdformat, 22 tool tests).

## Changes

### Iteration 1: Battle History & Replays

- Before: once a player clicked Continue after a stage, Spire floor, Ascent fight, Rival Duel, or Colossus Trial, the fight was gone forever. Players couldn't rewatch clutch wins, study losses, or revisit Trial runs.
- Sources: Reddit turn-based gacha RPG discussions on battle replays and combat rotation review (players repeatedly ask for built-in replays to re-watch boss fights and analyze rotations) and `IMPROVE_LOG.md` (pitched in Updates 036 and 040).
- Pitches:
  - Users can now rewatch their recent battles from a Battle History tab in Index and from the battle results screen.
  - Users can now test any team against custom enemy squads in a Skirmish Sandbox.
  - Users can now click any troop card during battle to inspect live stats, statuses, and skills.
- Picked Battle History & Replays: highest cross-mode impact and clears the longest-standing open feature in `IMPROVE_LOG.md`.
- Default (mine): `BattleHistory` (`scripts/meta/battle_history.gd`, pure) snapshots both teams' built 8-stat blocks, skill levels, battle seed, tactic, omen, affixes, Ascent boons, chapter arena, outcome, round count, and Trial score into `PlayerSave.battle_history` (capped at 12 entries, backwards-compatible with older saves).
- Default (mine): `BattleReplay` (`scenes/battle/battle_replay.gd`) runs saved replays on `BattleScreen` with a `REPLAY ·` header, `Exit` button, `Watch Again` button, and zero save mutations or reward payouts. Results screens of live fights also offer an immediate `Replay` button.
- Default (mine): `IndexHistoryTab` (`scenes/index/history_tab.gd`) adds a `History` tab to `Index` listing recent battles newest-first with mode and outcome badges, both teams' portraits, and a `Watch` button that returns to the History tab on exit.
- Tests: `tests/meta/battle_history_test.gd` (4) and `tests/scenes/battle_history_screen_test.gd` (1). Verified live flow with `tools/drive.py` and `tools/ui_audit.py`.

### Iteration 2: Live Battle Unit Inspector

- Before: during a fight or replay, troop cards on the battlefield were non-interactive (`clickable = false`), so players couldn't check an enemy's elite affix, active buffs/debuffs, exact combat stats, or skill cooldowns without leaving battle.
- Sources: turn-based RPG and auto-battler UX patterns for unit inspection (docked contextual side panel on the opposite side of the clicked unit so it never covers the subject, showing vitals, stats, status pills, and skill cooldowns in under a second).
- Pitches:
  - Users can now click any troop card during battle to inspect live HP, stats, active statuses, elite affix, skills, and cooldowns.
  - Users can now test any team against custom enemy squads in a Skirmish Sandbox.
  - Users can now claim all completed Daily Missions and the bonus chest in one click.
- Picked Live Battle Unit Inspector: works in every battle and every Replay, turning passive playback into an interactive tactical readout.
- Default (mine): `UnitInspector` (`scenes/battle/unit_inspector.gd`) attaches to `BattleScreen` and docks on the right edge when inspecting an ally or the left edge when inspecting an enemy. It updates live on `DAMAGE`, `HEAL`, `STATUS_APPLIED`, `STATUS_EXPIRED`, `SKILL_USED`, and `DEATH` events, highlights the selected `TroopCard`, toggles off on re-click or `×`, and dismisses automatically when results appear.
- Moved `round_callout` to `ArenaLayout` to keep `battle.gd` under the 1,000-line lint limit.
- Tests: `tests/scenes/unit_inspector_test.gd` (1). Verified live pointer taps on ally/enemy cards and close button via `tools/drive.py`.
