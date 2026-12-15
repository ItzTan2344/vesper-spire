# 041: The moon gate battlefield and troop cards

- **Date:** 2026-12-15
- **Status:** done, awaiting user approval
- **Asked by the user:** Follow Loop V3 and creatively redesign underwhelming parts of the game, including cards or backgrounds.

## Decisions

- The user approved the five-character direction and requested all remaining 46 portraits in this update, with creative freedom. Keep those five intact. Give the others individual postures, costumes, settings and skill motifs, keeping each family and element legible.

- The user accepted a five-character illustration trial with a before/after comparison. My selection covers both starter silhouettes and the upper tiers. Keep the same identities, elemental colors, SVG format and 284 × 208 composition, with double-resolution rasterization for enlarged views.

- The user requested the shared cards in this same update. My defaults are to preserve the 51 illustrations and gameplay, redesign the four frames and type hierarchy at the existing size, and reserve animated foil for inspecting high rarities with effects enabled.

- My choice for this visual pass is the existing battle screen. Keep card art, layout, chapter palettes, boss tint, controls, effects and saves intact. Draw original scenery and floor inlays in the Moonlit Arcana style.

## Changes

- Drew the moon, watchtowers, suspended lamps, bridges and gate in `assets/moon_gate.svg`. The battle scene binds this texture to its own backdrop material. No external art or dependency.
- Replaced the grid in `assets/shaders/backdrop.gdshader` with concentric paving, brass inlay and a compass rose. Kept the existing chapter ridges and fog. The same city appears in every fight, tinted with each arena's glow.
- Extended `tests/scenes/arena_test.gd` to catch a missing city texture or disabled floor.
- Compared seed 7 in Exhibition, 1-1, 2-1, 3-1 and 1-10 on disposable saves. Rendered at 1280×720, 1706×720 and 1280×960. Lowered the moon to make room for the Omen strip and blended both sides of the horizon into the same mist color after spotting a seam on tall screens.
- Local screenshots in the ignored reports directory. The full capture scene also exercised live skill playback, results, combat log, skip, Spire and Trial.
- The first gate caught the battle script exceeding 1,000 lines. Moved backdrop creation to `ArenaLayout.make_backdrop`, repeated the rendered capture and passed `python tools/verify.py` in 324s. All 405 tests passed, along with import, lint, format, content validation and smoke.

## Card follow-up

- Replaced all four SVGs under `assets/cards/frames/` with silver, blue, amethyst and gold frames. Added contrasting gem backings, stepped crests and metal rails around the family inscription. Shortened the ornaments after checking Hollowborn and the tallest illustrated headpieces.
- In `scenes/battle/troop_card.gd`, centered family and name, balanced the stat columns, enlarged rarity gems and replaced solid yellow READY fills with outlined labels. Tightened the lower panel and HP bar to fit the original 150 × 206 footprint in battle.
- In `assets/shaders/portrait.gdshader`, brightened the original illustrations toward the center and added a single 0.7 second prism sweep on hover for clickable Epic and Legendary portraits. Reduce Effects suppresses it. Preserved the fallback monogram and card modulation.
- Rendered the full roster in a disposable test scene, including a missing-art copy. Fixed a shader coordinate error and changed the hover tween to set the uniform directly after the rendered check caught a missing property. Repeated the real summon, team and battle capture with disposable data. Screenshots are local under reports/final041 (before) and reports/cards041final (after).
- Added `tests/scenes/card_design_test.gd` for all 51 troops in both layouts and for Legendary hover with Reduce Effects on and off.
- Full verification passed in 326s with 407 tests, import, lint, formatting, content and smoke.

## Five-character illustration trial

- Replaced five original SVGs under `assets/cards/portraits/`. Cinder Ghoul crouches over glowing ribs. Mist Initiate turns into a low stance with a trailing scarf. Rotroot Stalker has branching antlers and shelf fungi. Drowned Maw rises through the surf. Choir Seraph has six wings and an eclipse halo.
- Shifted the Ghoul away from the family badge after the first render. Darkened the Seraph's eye sockets to keep the mask readable at small sizes. Left the other 46 illustrations unchanged for review.
- Added a portrait aspect check to `tests/content/content_test.gd` and updated `CREDITS.md`. No gameplay or save changes.
- Compared the same five Godot cards at normal size and enlarged in a temporary display scene using disposable data. Matched screenshots in reports/portraitsBefore041 and reports/portraitsAfter041. Ran the muted game capture through summons and battles in reports/portraitLive041.
- Full verification passed in 328s with 407 tests, import, lint, formatting, content and smoke.

## Completing the roster

- Redrew the other 46 SVGs under `assets/cards/portraits/` at 568 × 416. All 51 illustrations now use the trial's scale. The five trial files stayed unchanged. No roster data, stats or saves changed.
- My defaults for differentiation were to share a visual vocabulary within families and vary the main silhouette, gesture, equipment and skill cues. The Choir gets bells, censers and song motifs. The Conclave uses astronomical instruments. Academy characters carry personal study materials. Gale figures cut through wind trails. The Iron Oath uses heraldry. Veil members use masks and seals. Hollowborn forms emphasize distinct anatomy. The Syndicate uses maritime tools and trade goods. Verdant figures grow out of foliage and water.
- Compared the old and new sheets at card size. Changed several hairstyles and expressions, moved the Corsair's harpoon clear of the face and added the Kestrel's bird markings. Kept four texture samples in `assets/shaders/portrait.gdshader` to smooth thin outlines on downscaled cards. This costs three additional texture reads per illustrated card pixel. No frame-time benchmark was run.
- Updated `CREDITS.md` and extended `tests/content/content_test.gd` to reject shared portrait references. Checked 51 distinct SVG hashes, parsed all files and rendered the collection in a disposable scene. Used the regular muted capture for live summons, Team, turn order, skills, results, Spire and Trial.
- Local comparisons in reports/rosterBefore041, reports/rosterSmooth041 and reports/rosterLive041. The standalone reports/roster041-gallery.html compares the 46 source illustrations before in-game shading. These review artifacts are git-ignored.
- Final gate passed in 318s with 407 tests, import, lint, formatting, validation and smoke.

## Portrait colors

- The user preferred the softer colors of the T3 gallery. The gallery uses the original SVGs. The illustrated card shader had increased saturation by 18% and multiplied center brightness by 1.22. Removed both adjustments and the edge darkening from `assets/shaders/portrait.gdshader`. Preserved downsampling, card modulation and the fallback monogram. My default for hover is to blend up to 12% toward the foil color instead of adding light.
- Rendered the same 51 cards before and after with disposable data. Compared each unobstructed center (102 × 50 pixels) with the imported artwork downsampled to 142 × 104. Mean absolute RGB channel error fell from 17.70 to 0.56 on a 0–255 scale. This measures the shader's effect, not differences between browser and Godot SVG rendering.
- Captured the resting cards and a simulated mid-sweep in reports/colorBefore041 and reports/colorAfter041. Replayed the muted game in reports/colorLive041. The original SVGs and the gallery remain unchanged.
- Full verification passed in 210s with 407 tests, import, lint, formatting, content validation and smoke.
