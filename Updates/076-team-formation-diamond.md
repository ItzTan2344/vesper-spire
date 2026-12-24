# 076: Team formation as the battle diamond

- **Date:** 2026-12-24
- **Status:** approved (2026-12-24)
- **Asked by the user:** Three more helpers for choosing troops were added on the same day (see Choosing troops). First request: the formation on the Team screen stands in an almost straight line. Show the four troops where they stand in battle, while keeping it clear and good-looking.

## Decisions
- **Sideways cards (user, from a mockup):** Back, the two Middles stacked, then Front beside the enemy arrow. Each card has its art on the left and its text on the right, because two upright cards do not fit above the roster.
- **Stats line up (user):** ATK, DEF and SPD sit in three equal columns along the bottom of every card.
- **Slot names (default):** the slot name heads each card and turns gold when chosen. "Hit first" and the other hints are on empty slots and in tooltips.
- **Border (default):** sideways cards have a plain border in the rarity color, because the ornate frames only fit upright cards. Every other screen keeps the upright card.

### Choosing troops
- **Added by the user to this update:** skills on hover, a family icon on each roster tile, and family bonuses that filter the roster.
- **Hover text (default):** name, family, role, stats, then both skills with cooldowns and the passive. Formation cards also give their slot and its hint.
- **Family filter (default):** clicking a family bonus shows only its troops, together with search and the other filters. Clicking it again shows everyone. The filtered family stays listed even when its last member leaves the team; an empty team clears the filter.
- **Left out:** role icons, because the tiles would get crowded, and drag and drop.

## Changes
- `TroopCard.setup_troop` and `Screen.owned_card` take an optional slot name, which lays the card on its side.
- `scenes/team/team.gd`: the formation is the battle diamond.
- Tests: `tests/scenes/phase3_ux_test.gd` compares the Team layout with `ArenaLayout.SLOT_CENTERS` and checks that the stats line up. Another test covers the family filter and hover text.
- `tools/capture.py screens --only team` also captures a full team, the family filter and the hover text.
