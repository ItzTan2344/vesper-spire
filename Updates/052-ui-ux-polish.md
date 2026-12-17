# 052: UI and UX polish across all screens

- **Date:** 2026-12-17
- **Status:** approved (2026-12-17)
- **Asked by the user:** Play through the game, identify every frustrating, unintuitive, or broken UI element across all screens, and fix all of them on a new branch off `main`.

## Decisions
- **Theme dialogs, toggles, and disabled contrast (user-requested pass):** Fix `Window/styles/embedded_border` in `tools/build_theme.py` so `AcceptDialog` / `ConfirmationDialog` titlebars have an opaque header background (`expand_margin_top` + `title_height`), add a dim scrim behind open dialogs in `Screen`, give `CheckButton` a readable pill/surface style so the Settings toggle is clearly visible, and raise `Button/colors/font_disabled_color` contrast.
- **Stages scroll and Preview CTA (user-requested pass):** Fix `_scroll_to_row` in `scenes/stages/stages.gd` so auto-scrolling lands cleanly on the active stage without clipping its top half, and make `Start Fight` the highlighted primary action in Stage Preview.
- **Team screen usability (user-requested pass):** Add direct click-to-swap on team cards (click one card, then click another slot to swap/move) plus clear slot captions, move Swap options to the top of slot pickers as fallback, show inline tactic descriptions for Vanguard/Execute/Raid, and keep the roster search visually tied to slot selection.
- **Troops screen usability (user-requested pass):** Show concise skill descriptions inline by default (keeping the `i` button to collapse/expand), add a name search bar alongside the filters, add dropdown arrows (`▾`) to filter `MenuButton`s, and clean up Star-up button grammar (`1 dupe`, omit `+ 0 shards` when 0).
- **Hub, Missions, Battle, Suggest Team, and Summon polish (user-requested pass):** Cap/distinguish Hub notice badges (use a subtle dot/icon instead of a checkmark on large counts), make filled Hub team cards clickable to open that troop in `Troops`, give `Idle Cache` a neutral border when empty, add a direct `Fight` button on Hub's Next Battle card, fix Daily Missions track ordering (fill completed count left-to-right) and add quick "Go" shortcuts on incomplete missions, hide the duplicate top-bar `Log` button while the battle result modal is open and keep the Combat Log drawer from clipping the report, label `Front`→`Back` slots in `TeamSuggestion`, and guard against overlapping exclusive modals in `Summon`.

## Changes
- `tools/build_theme.py` & `scenes/ui/theme.tres`: Fixed `Window/styles/embedded_border` titlebar fill (`expand_margin_top` + `title_height`), styled `CheckButton` with a visible pill surface, and raised `Button/colors/font_disabled_color` contrast.
- `scenes/ui/screen.gd`: Added automatic dim backdrop scrim (`DialogScrim`) behind open `Window` popups (`z_index = 100`).
- `scenes/stages/stages.gd`: Fixed `_scroll_to_row()` to wait for `HFlowContainer` layout settle before scrolling so the active stage is never clipped; styled `Start Fight` as `AccentButton` and focused it when opening Stage Preview.
- `scenes/team/team.gd`: Added direct click-to-swap on team cards, moved `"Swap with ..."` to the top of slot dropdowns, added inline active Tactic description (`TacticSummary`), and clarified the dropdown filter placeholder (`"Filter slot dropdowns..."`).
- `scenes/troops/troops.gd` & `scripts/autoload/game_state.gd`: Added `TroopSearch` name filter, dropdown arrows (`▾`) on filter `MenuButton`s, inline skill descriptions visible by default (collapsible via `i`), cleaned up Star-up cost phrasing (`1 dupe`, omitting `+ 0 shards`), and added `GameState.pending_troop_id` hand-off.
- `scenes/hub/hub.gd`: Made filled team cards clickable to inspect/upgrade in `Troops`, added a direct `Fight` shortcut on the Next Battle card, removed the green border from `IdleCard` when empty, and switched notice badges to a star icon capped at `9+`.
- `scenes/missions/missions.gd`: Filled the Daily Missions progress track left-to-right (claimed → ready → todo) and added clickable `"Go ›"` shortcuts on incomplete missions.
- `scenes/ui/team_suggestion.gd`: Always label `Front / Middle A / Middle B / Back` slots in suggested teams.
- `scenes/battle/battle.gd` & `scenes/battle/combat_log_panel.gd`: Hid the duplicate top-bar `Log` button while battle results are visible and shifted the results panel clear of the Combat Log drawer when both are open.
- `scenes/summon/summon.gd`: Closed any active popup before opening another so exclusive windows cannot collide.
- `tests/scenes/meta_screens_test.gd` & `tests/scenes/phase3_ux_test.gd`: Updated assertions for Hub `QuickFight` and top-of-dropdown `Swap with ...` placement.
- Verified with `python tools/verify.py` (418 tests, content validation, smoke-nav, gdlint, gdformat, tool tests), `python tools/ui_audit.py`, and off-screen visual captures.
