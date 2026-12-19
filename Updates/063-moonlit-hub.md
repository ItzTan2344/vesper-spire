# 063: Moonlit Hub

- **Date:** 2026-12-19
- **Status:** approved (2026-12-19)
- **Asked by the user:** Run five loop-v2 iterations on art direction from main, leaving approval until the end.

## Decisions

The user delegated visual choices. I chose one connected pass on the Hub, preserving gameplay, input and saves. The existing auto-improve branch is in use, so this run uses art-direction.

## Changes

See IMPROVE_LOG.md for the five trials and sources.
- 1. Added a drawn Spire entrance and best-floor caption in hub.gd and spire_vista.gd. Added a record and destination test in hub_test.gd.
- 2. Added numbered preview buttons in hub.gd with crossed swords for bosses. Reused pending_stage_preview and the existing locked preview. Tested destinations in hub_test.gd.
  Scoped meta_screens_test.gd to the actual menu after adding route controls.
- 3. Added a crescent track, rounded-up remaining minutes and live rewards in hub.gd. Used the existing cap and claim rules. Added a clock test in hub_test.gd.
- 4. Added an enemy grid to hub.gd using shared portrait art and existing element matchup logic. Scout opens the full preview. Added progression coverage to hub_test.gd.
- 5. Added check, banner and lock symbols in hub.gd, refined the moonlit tower, centered Scout and added symbol coverage in hub_test.gd. Reviewed 4:3, 16:9 and ultrawide captures. All five passes kept for user review.
