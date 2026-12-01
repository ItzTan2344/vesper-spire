# Game Maker notes

Gameplay mechanics, systems code and engine integration for Vesper Spire.

## The game
Summon troops from the Standard Banner, build a four-slot team (Front, Middle A,
Middle B, Back), and fight auto battles across three chapters of ten stages. Troops
can reach 7★ and level 80. All names and characters are original.

## Engine and tooling
- **Godot 4.7.2**, GL Compatibility renderer, 1280x720. Main scene: `scenes/hub/hub.tscn`.
- `GameState` owns the content catalog, screen handoffs and local autosave at `user://save.json`. Failed writes leave the current progress in memory and show a Retry Save notice. `Sfx` handles sound playback. [Autosave changes](../Updates/024-code-review.md#changes)
- Tests: gdUnit4 6.2.3 in `addons/gdUnit4`, run headless. Lint and format: gdtoolkit 4.5 through Python.
- `python tools/verify.py` runs the full pre-commit gate, including `check.py`, content validation and the smoke playtest. [Tool guide](../tools/README.md)
- `tools/playtest.py` runs bot accounts, navigation smoke or a silent rendered replay. Stage simulation and pacing tools live under `tools/stage_tuning&creation/`. [Stage tuning guide](../tools/stage_tuning%26creation/README.md)
- The project instructions list the local Godot executable paths. [Agent instructions](../AGENTS.md)

## Structure
| Path | What it holds | Lane |
|---|---|---|
| `scripts/battle/` | Seeded battle simulation, targeting, damage, combat log and per-troop statistics | Game Maker |
| `scripts/meta/` | Meta systems: `player_save`, `summon`, `leveling`, `upgrades`, `stage_flow`, `stage_reward`, `catalog`, `skill_text` | Game Maker |
| `scripts/resources/` | Resource classes: troop, skill, effect, condition, stage, chapter, gear, banner, family, omen, affix, balance | Game Maker |
| `scripts/autoload/` | `game_state.gd`, `sfx.gd` | Game Maker |
| `scenes/` | Screens: hub, battle (it plays back the event log), stages, summon, team, troops, index, settings; `scenes/ui/` theme and palette | Game Designer (UI). Battle playback code is shared; ask first |
| `data/` | Content `.tres`: 46 troops, 8 families, 12 gear pieces, 4 gear sets, 7 affixes, 10 omens, 30 stages, 3 chapters, the Standard Banner and `balance.tres` | Game Designer for stages. Balance and mechanics data are shared |
| `assets/` | Portraits, card frames, fonts, sound, shaders and effects ([credits and licences](../CREDITS.md)) | Game Designer |
| `tests/` | Battle, content, meta and scene suites | Each lane covers its own changes |
| `tools/` | Check, playtest, sim and tune scripts | Game Maker (build setup) |
| `Updates/` | Design history, the source of truth. `000` is the frozen spec, and each newer file overrides older ones | Everyone; one update in progress at a time |

## Key architecture rules (from AGENTS.md)
- Battle and meta logic stay pure `RefCounted` GDScript, with no Node code, so they test headless. Scenes only display state.
- No balance numbers in scripts: content and numbers go in `res://data/` `.tres` files.
- Every piece of work gets a numbered `Updates/NNN-*.md` file and an index entry. Don't start the next update until the user approves the current one.
- Static typing everywhere, official GDScript style. No subagents unless the user asks.
- Done means: tests pass headless, gdlint is clean, and the project opens without errors.

## Project history

- The design log records current approvals and changes. [Updates index](../Updates/README.md)
- The improvement log tracks shipped features, pending decisions and future ideas. [Improvement log](../IMPROVE_LOG.md)
