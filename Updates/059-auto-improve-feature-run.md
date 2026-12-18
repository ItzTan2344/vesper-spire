# 059: Auto-improve feature run

- **Date:** 2026-12-18
- **Status:** approved (2026-12-18)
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

### Iteration 3: Practice Skirmish Sandbox (bold change #1)

- Before: players had no way to test team compositions, tactics, or new troops against custom enemy lineups or stage omens without entering a live stage or spending a daily Rival Duel attempt.
- Sources: Reddit and HoYoLAB turn-based hero-collector discussions on training rooms and mock battles (players praise zero-cost experimentation, customizable enemy lineups/levels/modifiers, and fast simulation benchmarks before risking daily attempts).
- Pitches:
  - Users can now test their team against any custom 4-troop enemy squad, level, and Omen in a Practice Skirmish sandbox with an instant 20-fight simulator and live zero-stakes battles.
  - Users can now claim all completed Daily Missions and the bonus chest in one click.
  - Users can now see a Hub badge when Auto-Gear would upgrade their team's gear.
- Picked Practice Skirmish Sandbox: gives players a full theorycrafting lab built directly on `BattleSim` and the Iteration 1 zero-mutation battle runner.
- Default (mine): `Skirmish` (`scripts/meta/skirmish.gd`, pure) builds custom `StageData`, runs deterministic `Sim ×20` win-rate and average-round benchmarks (`BattleSim.run(false)`), and builds `"skirmish"` entries for `BattleReplay`.
- Default (mine): `SkirmishPanel` (`scenes/duel/skirmish_panel.gd`) adds a `Practice` tab inside `Rival Duels` (`Daily Rivals` | `Practice`) that is always available even before Daily Rivals unlock. Supports level adjustment (`-5/-1/+1/+5/Match Team`), any catalog Omen, `Mirror My Team` and `Random Squad` presets, 4 enemy formation pickers, `Sim ×20`, and `Fight Skirmish` (runs with `SKIRMISH ·` header and returns to the Practice tab).
- Tests: `tests/meta/skirmish_test.gd` (2), `tests/scenes/skirmish_screen_test.gd` (1), plus all 4 existing `duel_screen_test.gd` tests. Verified live flow via `tools/drive.py`.

### Iteration 4: Two-Sided Battle Report & Clickable Turn-Order Chips

- Before: the post-battle Combat Report only displayed the player's team, leaving players guessing which enemy dealt the most damage, healed, or scored KOs after a close loss. Meanwhile, portraits in the top turn-order bar were hover-only.
- Sources: turn-based RPG post-battle analytics QoL discussions (players rely on enemy damage/healing breakdowns to diagnose boss wipes and adjust gear/tactics).
- Pitches:
  - Users can now toggle between Your Team and Enemies in the post-battle Combat Report (with team-wide damage/healing/KO totals) and click any turn-order portrait during battle to open the Unit Inspector.
  - Users can now claim all completed Daily Missions and the all-done bonus in one click.
  - Users can now see a Hub badge on Team when Auto-Gear would upgrade their equipped gear.
- Picked Two-Sided Battle Report & Clickable Turn-Order Chips: upgrades every fight, replay, and skirmish with full enemy analytics and faster mid-battle inspection.
- Default (mine): `BattleReport.attach_side_tabs` adds `Your Team` and `Enemies` toggle buttons above `ReportRows`, and `BattleReport.fill` prepends a `Total: X dmg · Y healed · Z KOs` summary row for the selected side.
- Default (mine): `BattleScreen._turn_chip` now opens `UnitInspector` on left-click. Moved `callout` to `ArenaLayout` to keep `battle.gd` comfortably under the 1,000-line limit.
- Tests: `tests/scenes/battle_report_toggle_test.gd` (1). Verified live `Enemies` / `Your Team` toggling via `tools/drive.py`.

### Iteration 5: Missions Claim All, docs & full verification

- Polish & QoL: added `Missions.claim_all` (`scripts/meta/missions.gd`) and a `Claim All` button on the Daily Missions progress track (`scenes/missions/missions.gd`) when any reward is ready to collect, claiming all finished missions and the all-done bonus in one click.
- Docs: updated `scripts/README.md`, `scenes/README.md`, `IMPROVE_LOG.md`, and `Updates/README.md`.
- Tests: added `test_claim_all_collects_every_ready_mission_and_bonus` in `tests/meta/missions_test.gd`. Ran `tools/ui_audit.py` across `index,battle,duel,missions` and full `python tools/verify.py`.

### Merge review

- Record the replay before resolving the fight so a lost Ascent retains its boons. Added a scene regression test for that case.
