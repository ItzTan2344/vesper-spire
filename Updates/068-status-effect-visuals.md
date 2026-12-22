# 068: Status effect visuals

- **Date:** 2026-12-22
- **Status:** approved (2026-12-22)
- **Asked by the user:** Overhaul how status effects look (fire, stats up and down). They felt awkward, basic and soulless. Keep the mechanics as they are.

## Decisions

All defaults are mine; the user asked for the finished look with before and after shots. This replaces the visuals from Update 035.

- **One look per status.** Before, all stat changes shared the same chevrons in different colors.
  - Burn: the card's rim chars and real flames climb it. The fire smoulders low, then roars when it lands and on every burn tick.
  - Stun: a halo of stars circles the card's top edge, passing behind it. The portrait dims and sparks crawl over it.
  - ATK Up: blades rise beside the card. ATK Down: snapped blades tumble past it.
  - DEF Up: a hex-woven ward floats off the card's edge. DEF Down: the frame cracks and loses chips.
  - SPD Up: wind races round the card's feet. SPD Down: frost climbs the lower rim and hangs in icicles.
- **Nothing covers the HP bar**, and most of each effect sits outside the card.
- **Status seals** replace the small pills. Shape carries the meaning, so color is not needed: buffs point up, debuffs point down, Burn and Stun are round. Battle cards, the unit inspector and the Index share them. Stun has its own spiral icon, because the star already means star rank.
- **Landing a status** stamps its seal on the portrait. The floating text takes the status color instead of always being purple.
- Reduce Effects still shows only the seals.

## Changes

- New: `scenes/ui/status_seal.gd`, `assets/shaders/status_aura.gdshader`. Rewrote `scenes/battle/status_aura.gd`. All drawn in code, no external art.
- `troop_card.gd`, `battle.gd`, `unit_inspector.gd`, `index.gd` and `game_icon.gd` use them.
- `tools/vfx_capture.gd --statuses` now shows ATK Down on a card of its own.
- `tests/scenes/skill_vfx_test.gd` checks that all eight seals fit on a card and that the aura stops once it has faded.
- Frame time in `tools/bench.py frames` is unchanged (6.94 ms average before and after, capped by the display's refresh rate).
