# Game Designer notes

Initial inventory for Random Troops, 2026-11-29. The [Updates index](../Updates/README.md) records approved design decisions through Update 013.

## Levels

- `data/stages/` holds 30 encounter resources across three chapters, with 10 stages per chapter and bosses on stages 4, 7, and 10. The chapter finales are level 30, 60, and 80.
- Chapter 2, The Saltglass Coast, uses stage omens that apply to qualifying troops on either side. Chapter 3, The Windmoor Wilds, uses enemy-only elite affixes and offers tier 4 gear on every stage.
- [Update 013](../Updates/013-chapter-3-and-elites.md) records 79 of 80 automated accounts clearing all three chapters. One greedy account reached the attempt limit at 3-10. The 3-7 and 3-10 reference teams each cleared 50.5% of simulated battles, near the 50% tuning floor.

## UI

- `scenes/hub/` is the entry point and links to Stages, Summon, Troops, Team, Index, and Settings. Stages leads into battle and shows chapter rules as omen or affix chips.
- `scenes/ui/` holds the shared theme, palette, and icons. Battle cards show elite affixes and use six star slots, with the first slot recolored at 7 stars. Settings includes Reduce Effects for battle playback.

## Assets

- `assets/cards/` contains 46 original SVG troop portraits and four rarity frames. Troop resources reference the portraits, and cards fall back to a monogram when framed art is unavailable.
- `assets/fonts/` contains Grenze for titles and Barlow Semi Condensed for UI text. `assets/shaders/`, `assets/vfx/`, and `assets/sfx/` hold the backdrop and portrait shaders, battle effects, and Kenney sound effects. See [Credits](../CREDITS.md) for licensing.
