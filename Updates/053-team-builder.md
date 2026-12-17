# 053: Team builder

- **Date:** 2026-12-17
- **Status:** done, awaiting user approval
- **Asked by the user:** Make the Team tab clearer and easier to use on a branch from main.

## Decisions
- The user chose a visible searchable roster beside the formation. Pick a position, then a troop.
- My defaults keep the battle layout, swap deployed troops, and group secondary actions under Setup and family bonuses under Bonuses. Changes still save immediately.

- My defaults show portraits, level, stars, role, element and deployed position. Hover for built stats. Search matches name, family, role or element and stays in place when editing.
- Clicking a selected slot again cancels. Remove clears that slot. Selecting a deployed troop for an empty slot moves it there. Switching to Bonuses or Setup clears the selection.

## Changes
- Rebuilt `scenes/team/team.gd` around one roster and four formation cards. Updated the scene guide. Kept save data, battle logic and balance unchanged.
- Updated the Hub, meta screens, Auto-Gear and Phase 3 interaction tests, the navigation smoke walk and the Auto-Gear screenshot step.
- Inspected a 1280?720 render and drove add, search, replace, remove, cancel, Auto-Gear and tab changes through simulated pointer input.
- Full verification passed with 418 Godot tests, 22 tool tests, import, lint, formatting, content validation and both smoke checks.
