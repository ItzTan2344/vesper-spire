# 046: Code structure cleanup

- **Date:** 2026-12-16
- **Status:** done, awaiting user approval
- **Asked by the user:** Make the codebase more structured: remove dead code, reduce hard-coded elements, strengthen structure against bugs, clean up clutter. The user handed every decision to me and asked for no grilling and no HTML report.

## Decisions

All decisions are mine; the user delegated them.

- Kept the scope to changes that remove duplication or a known trap. No gameplay, balance or save-format changes. Long code-built UI functions (`stages.gd` preview, `troop_card.gd` build) stay as they are: splitting them would be churn without less coupling.
- Chapters are discovered from `data/stages/chapter_<n>.tres` in natural number order instead of a hand-written list. A new chapter can no longer be silently left out of the game.
- The Spire's "new arena every five floors" moved from a literal in `Catalog` to `SpireData.floors_per_arena` (5 in `spire.tres`).
- A new `Clock` class is the only reader of the system clock and time zone. `Missions.today()`, `Missions.seconds_left()` and `GameState.now()` are gone; callers use `Clock.today()`, `Clock.seconds_to_midnight()` and `Clock.now()`. Summon history uses `Clock.utc_offset()` in both the logic and the screen.
- `PlayerSave.COUNT_FIELDS` lists every plain whole-number field once. `to_dict`, validation and loading all read from it. Before this, `ascent_week_paid`, `trial_week`, `trial_best` and `trial_record` were loaded with `int()` and never validated. A malformed value now rejects the save like every other counter does. Valid saves load the same as before.
- Empty teams come from `PlayerSave.empty_team()`, sized by `TEAM_SIZE`. Presets are built from `PRESET_COUNT` instead of hand-written literals.
- The win-odds colour (`Screen.odds_color`) and the Spire and Duel odds chip (`Screen.odds_chip`) are shared. The Duel chip now has the same tooltip as the Spire chip. Its 8 simulated fights became the named `ODDS_FIGHTS`.
- Scene tests share `tests/scenes/scene_helpers.gd`, following the existing `troop_factory.gd` pattern. Its static helpers cover test save setup and restore, plus button, label and chip lookups. 16 suites had their own copies.

## Changes

- Dead code removed: `DomainFx.on_round_start` (replaced by `tick_display_round` and never called) and `Screen.troop_title` (never called).
- `scripts/meta/catalog.gd`: `CHAPTERS` removed. `load_dir(path, prefix)` is public, sorted, and reused by `content_test.gd` in place of its own copy.
- `scripts/meta/clock.gd` added. Updated `missions.gd`, `summon.gd`, `ascent.gd`, `trial.gd`, `game_state.gd`, and the Hub, Duel, Missions and Summon screens.
- `scripts/meta/player_save.gd`: `COUNT_FIELDS`, `empty_team()`, `_init()` for presets.
- `scenes/ui/screen.gd`: `odds_color`, `odds_chip`. Duel, Spire and Stages screens use them.
- Tests: content test checks the chapter order by id and that `floors_per_arena > 0`. The save test checks that every count field round-trips and rejects negative, fractional, string and array values. 17 scene suites use the shared helpers.
- Docs: `data/README.md` and `tools/stages/README.md` no longer say to register chapters in `Catalog.CHAPTERS`. `scripts/README.md` lists `Clock`, and `tests/README.md` lists `scene_helpers.gd`.
- Net: about 180 fewer lines.
- `python tools/verify.py` passed: 415 Godot cases, content, smoke navigation, lint, format and 17 tool tests, in 67 s.
- Not done: the long UI builder functions stay as they are (see above). The user's uncommitted `prism_architect` and `fractured_infinite` tuning was present during verification but is not part of this update.
