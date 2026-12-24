# 079: The gilded tower

- **Date:** 2026-12-24
- **Status:** approved (2026-12-24)
- **Asked by the user:** improve the whole UI and breathe life into it; everything looked like the same purple tab.

## Decisions
- **User:** picked the tarot and tower-room mockups out of six, then their mix ("The gilded tower"). From six transitions, picked a mix of dealt card, card wall and sealed doors.
- **Mine:**
  - Dealt card plays between the Hub and a room, and going Home puts the card back on its deck. Card wall plays between rooms. Sealed doors play into battle, and the same doors without the seal on the way out.
  - Input waits while a transition covers the screen. A second choice made before the old screen is hidden replaces the first. A battle starts once the doors are open.
  - Reduce effects turns off the transitions, sparks, flips and ring motion.
  - Each room has its own color and icon in `Palette.ROOMS`, used by the tower window, the Hub deck, the card back and the backdrop glow.
  - Square engraved plates replace the round buttons and panels. The tower menu stays 80 px wide.
  - Summon: pressing a card behind brings it forward, pressing the front one inspects it. The rings race for 0.55 s before a pull from the banner; "again" from the results is instant. The progress bar became ticks on the ring.
  - Banners stay a list with their full names. The mockup's hanging pennants were too narrow for them.
  - No new sounds.
- **Left for a later update:** Stages, The Spire, stories and the battle arena keep their dusk-purple scenery. Team, Troops, Index, Duels and Settings have the new theme but their old layouts.

## Changes
- `scenes/ui/`: `room_change.gd` (transitions, owned by `GameState`), `engraving.gd`, `engraved_style.gd`, `card_back.gd`, `wax_seal.gd`, `sparks.gd`; `side_menu.gd` is drawn as a tower; new `palette.gd` colors and a rebuilt theme.
- `assets/shaders/card_flip.gdshader` and `card_wall.gdshader`.
- `scenes/hub/hub_table.gd`: plank floor, round table, turning chart, candlelight. Decks are tarot card backs.
- `scenes/missions/`: `mission_card.gd`, `mission_chest.gd`, `mission_room.gd`; the track is now a row of locks.
- `scenes/summon/`: `summon_wheel.gd`, and `card_fan.gd` rewritten.
- Tests: transition per kind of move, a color for every room, front card in the Summon fan.
- Checked by eye at 1280x720, 1706x720 and 1280x960, with the transitions filmed frame by frame and with several rooms requested at once.
