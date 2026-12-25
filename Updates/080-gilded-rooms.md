# 080: Gilded rooms

- **Date:** 2026-12-25
- **Status:** approved (2026-12-25)
- **Asked by the user:** start the next update after 079, then: improve the menu tabs. They still feel empty and need more polish and personality.

## Decisions
- **User:** the campaign and battle scenery stays as it is. The tarot look doesn't fit the campaign. This closes the scenery item 079 left for later.
- **User:** approved the mockups, one room per tab (2026-12-25).
- **User:** the cog wheels in Settings spin.
- **Mine:**
  - The Spire and the stories keep their scenery too, since they share the campaign's sky.
  - Split in two: this update does Rival Duels, Index and Team. Update 081 does Troops (card album) and Settings (the tower's clockwork; the cogs mesh, turn slowly, and stand still with Reduce effects).
  - **Rival Duels** is a duelling hall. Each rival is a banner led by its rarest troop. The boss banner is bigger and crimson. One candle burns per duel left and goes out when a duel starts. A beaten rival gets a wax seal.
  - Practice and Draft hang from the same rail. In Practice, the preset buttons joined the level controls and the "Enemy squad" label is gone.
  - **Index** is an open book with a ribbon per tab. Families shows one family per spread and wraps around. Achievements are medals, 12 per spread, and open on the first new one. Records, History, Status effects and Chronicle use one column per page, so nothing runs across the fold.
  - **Team** is a war table with the battle diamond inlaid, a troop drawer, and the side panel as pinned "Marching orders". Tactics and saved teams are round tokens. Saved teams are numbered 1 to 3 and list their troops on hover.
  - Candles flicker, pages turn, a new medal stamps in, and a troop lands on the table with a thud. Reduce effects turns the movement off.
  - One new sound, `place`, built from the CC0 sources already credited.

## Changes
- `scenes/ui/`: `candle.gd`, and `parchment.gd`, which rewrites dark-panel controls in ink so the book and the orders reuse the same builders.
- `scenes/duel/`: `duel_hall.gd`, `hall_banner.gd`, `arch_portrait.gd`; `duel.gd`, `skirmish_panel.gd` and `draft_panel.gd` use them.
- `scenes/index/`: `library.gd`, `open_book.gd`, `bookmark.gd`, `families_tab.gd`, `achievements_tab.gd`, `medal.gd`; `history_tab.gd` and `chronicle_tab.gd` lay out one column per page.
- `scenes/team/`: `war_room.gd`, `war_table.gd`, `troop_drawer.gd`, `orders_sheet.gd`.
- `tools/capture.gd`: captures every Index tab, History with battles in it, and Rival Duels before and after two duels.
- Tests: one lit candle per duel left, the rarest troop leads a banner, family pages wrap around, every medal shows on exactly one spread.
- Checked by eye: every changed screen at 1280x720, and the main ones at 1706x720 and 1280x960.
