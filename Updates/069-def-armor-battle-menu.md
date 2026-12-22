# 069: DEF armor and battle menu

- **Date:** 2026-12-22
- **Status:** approved (2026-12-22)
- **Asked by the user:** After playtesting Update 068: free the shield look, which is reserved for a future Shield effect, and add a menu button during battle.

## Decisions

- **Shield look is reserved (user).** A future Shield effect will let units give or receive a shield that blocks some damage. Nothing else may use a barrier around the card or a shield icon.
- **DEF Up is armor.** Riveted steel plates slide in and clamp onto the card's corners and sides. This replaces the hex ward from Update 068.
- **The DEF icon is a chestplate (user)** everywhere it appears: stats, armor gear, the Tank role, status seals and the Hub's Team link.
- **Battle menu (user):** Resume, volume, default speed, Reduce Effects and Retreat, which still counts as a loss. Retreat moved from the top strip into the menu. No Restart, because a free restart would let players re-roll a losing fight.
- Defaults (mine): a gear button takes Retreat's old place. The menu holds playback and leaves the Pause button as it was. Picking a default speed also changes the current one, and Reduce Effects applies at once to statuses already on the cards. Esc first closes an open log or inspector, then opens the menu. In replays, Retreat reads Exit.

## Changes

- New: `scenes/battle/battle_menu.gd`, `scenes/ui/setting_rows.gd` (the rows were moved out of `settings.gd`, and both screens use them), `tests/scenes/battle_menu_test.gd`.
- `status_aura.gdshader` paints the plates. `game_icon.gd` draws the chestplate. `hud_button.gd` swaps the leave glyph for a gear.
- The navigation smoke opens the menu to reach Retreat.
