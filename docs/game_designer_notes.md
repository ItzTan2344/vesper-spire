# Game Designer notes

Campaign, UI and asset notes for Vesper Spire. [Updates index](../Updates/README.md)

## Levels

- `data/stages/` holds 30 encounter resources across three chapters, with 10 stages per chapter and bosses on stages 4, 7, and 10. The chapter finales are level 30, 64, and 87. [Campaign rebalance](../Updates/019-playthrough-improvements.md#phase-2-settled-with-the-user-2026-11-29)
- Chapter 2, The Saltglass Coast, uses stage omens that apply to qualifying troops on either side. Chapter 3, The Windmoor Wilds, uses enemy-only elite affixes and offers tier 4 gear on every stage.
- Gear has four tier-based sets with 2-piece and 3-piece bonuses. Use the stage tools to check current reference win rates and fresh-account pacing. [Stage tuning guide](../tools/stage_tuning%26creation/README.md)

## UI

- `scenes/hub/` is the entry point and links to Stages, Summon, Troops, Team, Index, and Settings. Stages has chapter tabs, a gear drop filter and previews with enemy formations, chapter rules, element matchups and rewards.
- The Index links to recruitment and gear sources and shows lifetime Records. Troops supports favorites and side-by-side comparisons. Team supports three saved presets and swaps between occupied slots.
- `scenes/ui/` holds the shared theme, palette, and icons. Battle cards show elite affixes and use six star slots, with the first slot recolored at 7 stars. Settings includes Reduce Effects for battle playback.

## Assets

- `assets/cards/` contains 46 original SVG troop portraits and four rarity frames. Troop resources reference the portraits, and cards fall back to a monogram when framed art is unavailable.
- `assets/fonts/` contains Grenze for titles and Barlow Semi Condensed for UI text. `assets/shaders/`, `assets/vfx/`, and `assets/sfx/` hold the backdrop and portrait shaders, battle effects, and Kenney sound effects. See [Credits](../CREDITS.md) for licensing.
