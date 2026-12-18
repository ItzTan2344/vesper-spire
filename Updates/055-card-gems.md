# 055: Troop card rarity gems

- **Date:** 2026-12-18
- **Status:** approved (2026-12-18)
- **Asked by the user:** Investigate and fix the black box at the upper left of troop portraits.

## Decisions
I removed the dark backing added in Update 041 because it extended above the rarity gems. The gem count, color and placement stay unchanged.

## Changes
Removed the trapezoid from the common, rare, epic and legendary SVGs in `assets/cards/frames/`.

Verified Team and Troops renders at 1280x720. Import, all 419 tests, lint and formatting passed.

## Visual audit requested after card approval
Reviewed the full screen capture suite and 11 screens at 1917x985 and 1024x768. The first Hub image was transparent, so I also recaptured Hub and Battle at 1280x720. All three targeted Hub renders displayed correctly.

- Hub and Stages show a faint horizontal seam where the chapter skyline ends. In `assets/shaders/backdrop.gdshader`, the ridge stops abruptly at the horizon (52% and 58% of screen height respectively). Confirmed at both aspect ratios. A short fade at the base of the menu skyline would soften it.
- Some gold gems blend into bright highlights on legendary portraits, especially Choir Seraph. A thin outline could help.

## Follow-up fixes
The user requested both fixes in 055. I chose a short fade into the menu sky in `assets/shaders/backdrop.gdshader`, leaving the battle floor unchanged. A thin ink outline follows each gem in `scenes/ui/game_icon.gd`. Only `scenes/battle/troop_card.gd` and `scenes/ui/screen.gd` use the outlined variant for gems over portraits.

Captured Hub, Stages, Troops, Team and Battle at 1280x720, 1917x985 and 1024x768. Compared Choir Seraph before and after. Across the former seam at the left edge of Hub and Stages, the largest channel difference was 1 out of 255. Import, all 419 tests, lint and formatting passed again.
