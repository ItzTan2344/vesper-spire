# 067: GitHub overview refresh and chapter scenery

- **Date:** 2026-12-22
- **Status:** approved (2026-12-22)
- **Asked by the user:** Update the outdated README and description of the GitHub repository. Then hold the update open for more work, and draw a separate battle scene for each chapter.

## Decisions

- Defaults for this small documentation update: keep the README structure, add the missing features, and replace every screenshot. Add the Hub as a fourth image.
- **Chapter scenery (user):** each chapter gets its own scene. The existing palettes may stay, and do.
- Defaults (mine): Chapter 1 keeps the moon gate. Chapter 2 is a sea coast with a lighthouse, a rock arch and saltglass crystals. Chapter 3 is open moor with windmills and standing stones. Chapter 4 is a broken dome around a fallen star, with ruins and glass shards. This replaces the shared city from [Update 041](041-moon-gate.md). **Floors (user):** each chapter also gets its own ground. Defaults (mine): Chapter 1 keeps the stone dais, Chapter 2 has a wet pier deck with a rope ring, Chapter 3 turf with a stone circle, and Chapter 4 shattered glass with orbit inlays. The Spire borrows chapter arenas, so its floors change scenery too.
- **Battle controls (user):** the top-right buttons covered the new art. Defaults (mine): one slim see-through strip. Speeds stay as text; Pause, Skip, Log and Retreat are icons with their names in tooltips. The round counter and the stage title (user) get the same look.

## Changes

- [README](../README.md): added Achievements, Territories and the Rival Duels unlock. Checked the troop, banner, stage and achievement counts against `data/`.
- Recaptured `docs/images/` at 1280×720 with `tools/capture.py`. The old images predated the moon gate arena, current card art, the tower view and the Colossus Trial.
- The GitHub About description now says 40 stages instead of 30 and mentions Rival Duels.
- Drew `assets/saltglass_coast.svg`, `assets/windmoor_wilds.svg` and `assets/starfall_reliquary.svg`. All original, no external art.
- `ChapterData` gained `arena_scenery`, applied in `ArenaLayout.apply_arena`. Empty falls back to the moon gate. `arena_floor_style` picks one of four floors drawn in `assets/shaders/backdrop.gdshader`.
- `tests/scenes/arena_test.gd` checks that every chapter shows a different drawing and floor and that the fallback works.
- Added `scenes/battle/hud_button.gd`. The controls now live in `battle.tscn` instead of being built in `battle.gd`. The hidden button text keeps screen readers, tests and the navigation smoke working.
