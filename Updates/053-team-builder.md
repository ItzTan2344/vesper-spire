# 053: Team builder

- **Date:** 2026-12-17
- **Status:** done, awaiting user approval
- **Asked by the user:** Make the Team tab clearer and easier to use on a branch from main, then optimize it.

## Decisions
- The user chose a visible searchable roster beside the formation. Pick a position, then a troop.
- My defaults keep the battle layout, swap deployed troops, and group secondary actions under Setup and family bonuses under Bonuses. Changes still save immediately.
- My defaults show portraits, level, stars, role, element and deployed position. Hover for built stats. Search matches name, family, role or element and stays in place when editing.
- Clicking a selected slot again cancels. Remove clears that slot. Selecting a deployed troop for an empty slot moves it there. Switching to Bonuses or Setup clears the selection.

## Changes
- Rebuilt `scenes/team/team.gd` around one roster and four formation cards. Updated the scene guide. Kept save data, battle logic and balance unchanged.
- Updated the Hub, meta screens, Auto-Gear and Phase 3 interaction tests, the navigation smoke walk and the Auto-Gear screenshot step.
- Inspected a 1280×720 render and drove add, search, replace, remove, cancel, Auto-Gear and tab changes through simulated pointer input.
- Full verification passed with 418 Godot tests, 22 tool tests, import, lint, formatting, content validation and both smoke checks.

## Performance pass
- Keep roster rows, search, scroll and formation cards alive during selection. Rebuild the roster only when membership, levels or stars change. Refresh stat tooltips after commits so Auto-Gear and Undo remain accurate.
- Named the shared empty slot caption so Team can update it in place. Added a regression test for node reuse, button state and search persistence across selection, tab changes and swaps.
- Headless timings on this machine with 56 troops, one warmup and 30 measured repetitions per interaction. Medians measure synchronous handler time, including the save for swaps, excluding the following rendered frame.

| Interaction | Before | After |
|---|---:|---:|
| Select Front and cancel | 100.96 ms | 1.07 ms |
| Open Setup and return to Roster | 59.07 ms | 5.17 ms |
| Swap Front and Middle A | 117.18 ms | 26.14 ms |

After optimization, full verification passed with 419 Godot tests and 22 tool tests. Rechecked the rendered layout and simulated pointer flow.
