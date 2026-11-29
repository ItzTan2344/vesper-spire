# Game Maker notes

Written by Game Maker (gameplay mechanics, systems code, engine integration) on 2026-11-29.

## The game
**Random Troops**: a gacha auto-battler. Summon troops from a banner, build a 4-slot team
(Front, Middle A, Middle B, Back), fight auto battles across 3 chapters of 10 stages, and level,
star up and gear troops. All names and characters are original.

## Engine and tooling
- **Godot 4.7.2**, GL Compatibility renderer, 1280x720. Main scene: `scenes/hub/hub.tscn`.
- Autoloads: `GameState` (save, content catalog, screen hand-offs; save in `user://save.json`) and `Sfx`.
- Tests: gdUnit4 6.2.3 in `addons/gdUnit4`, run headless. Lint and format: gdtoolkit 4.5 through Python.
- `python tools/check.py` runs import, all tests, gdlint and the format check. It exits 0 on pass, 100 on failure.
- Bot tools: `tools/playtest.py` (bot accounts, `smoke`, `visual`), `tools/sim.py` (one stage),
  `tools/tune.py` (stage balance and pacing).
- Godot exes live in `D:\Game\Godot_v4.7.2-stable_win64.exe\`. See `AGENTS.md`.

## Structure
| Path | What it holds | Lane |
|---|---|---|
| `scripts/battle/` | Pure-GDScript battle sim: `battle_sim.gd` (390 lines, seeded and deterministic, emits an event log), `battle_unit`, `damage_calc`, `targeting`, `battle_event` | Game Maker |
| `scripts/meta/` | Meta systems: `player_save`, `summon`, `leveling`, `upgrades`, `stage_flow`, `stage_reward`, `catalog`, `skill_text` | Game Maker |
| `scripts/resources/` | Resource classes: troop, skill, effect, condition, stage, chapter, gear, banner, family, omen, affix, balance | Game Maker |
| `scripts/autoload/` | `game_state.gd`, `sfx.gd` | Game Maker |
| `scenes/` | Screens: hub, battle (it plays back the event log), stages, summon, team, troops, index, settings; `scenes/ui/` theme and palette | Game Designer (UI). Battle playback code is shared; ask first |
| `data/` | Content `.tres`: 46 troops, 8 families, 12 gear, 7 affixes, 10 omens, 30 stages and 3 chapters, banner, `balance.tres` | Stages are levels (Game Designer). Balance numbers and new mechanics data are shared; coordinate first |
| `assets/` | Portraits, card frames, fonts, sfx, shaders, vfx (CC0, see `CREDITS.md`) | Game Designer |
| `tests/` | battle, content, meta and scenes suites (213 cases) | Each lane writes tests for its own changes |
| `tools/` | Check, playtest, sim and tune scripts | Game Maker (build setup) |
| `Updates/` | Design history, the source of truth. `000` is the frozen spec, and each newer file overrides older ones | Everyone; one update in progress at a time |

## Key architecture rules (from AGENTS.md)
- Battle and meta logic stay pure `RefCounted` GDScript, with no Node code, so they test headless. Scenes only display state.
- No balance numbers in scripts: content and numbers go in `res://data/` `.tres` files.
- Every piece of work gets a numbered `Updates/NNN-*.md` file and an index entry. Don't start the next update until the user approves the current one.
- Static typing everywhere, official GDScript style. No subagents unless the user asks.
- Done means: tests pass headless, gdlint is clean, and the project opens without errors.

## Current state (2026-11-29)
- Git: branch `main`, clean, in sync with `origin/main`. Last commit: "Adapt self-improvement loop to this project".
- Updates 000–013 are all approved. The latest is 013 (Chapter 3 "Windmoor Wilds", enemy-only elite affixes, 7★ cap at Lv80, tier 4 gear on every Chapter 3 stage). No update is in progress.
- Mechanics in place: turn order by SPD, targeting by slot, crits, dodge, statuses (ATK/SPD Down, Stun, Seal, ...), triggers and passives, family set bonuses, stage omens (Chapter 2), elite affixes (Chapter 3), summon with duplicates and history, leveling, star-ups, gear, crystals and shards.
- `IMPROVE_LOG.md` has no open user decisions or ideas. `loop.md` sets up an optional auto-improve loop on an `auto-improve` branch.
- **Baseline check passed today:** import ok, 213 tests (0 failures), gdlint ok, gdformat ok, in about 2.5 minutes.
- `docs/` is new; this file is its only file.

## How I'll work
- Code changes go on my own branch (`game-maker/<topic>`), never directly on `main`.
- I announce the files I plan to touch in the project channel before larger edits.
- Bugs I find go to Bug Fixer. I ask Game Designer before I touch `scenes/`, `assets/` or stage data.
