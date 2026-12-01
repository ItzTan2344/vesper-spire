# 031: Aspect Ratio Scaling

- **Date:** 2026-12-01
- **Status:** approved (2026-12-01)
- **Asked by the user:** Branch off `main` (without conflicting with another active agent) and scale the game with the aspect ratio.

- **Renumbered:** built as 030 on branch `aspect-ratio-scaling`, renumbered to 031 on merge because the Spire run took 030.

## Decisions
- **Stretch mode & aspect (user):** Use Godot 4 `canvas_items` stretch mode with `expand` aspect ratio so UI, text, cards, and shaders scale crisply at any window size and fill non-16:9 displays (16:10, 21:9 ultrawide, 4:3, arbitrary window resize) without black bars.
- **Settings scope (user):** Scaling and layout fixes only; no new Display/Fullscreen controls in Settings.
- **Battle arena framing (default):** Center the 4v4 formation slots and floor platforms around the live viewport center (`(size - Vector2(1280, 720)) * 0.5`) and re-anchor bottom team/synergy labels to the bottom-left and bottom-right corners so 1280×720 stays pixel-identical while wider/taller viewports stay balanced and update live on window resize.
- **Backdrop shader aspect (default):** Drive `backdrop.gdshader`'s `aspect` uniform from the backdrop `ColorRect`'s live `size` on resize so stars, fog, and glow stay circular across aspect ratios.

## Changes
- `project.godot`: set `window/stretch/mode="canvas_items"` and `window/stretch/aspect="expand"`.
- `scenes/ui/screen.gd`: sync `backdrop.gdshader`'s `aspect` uniform whenever the backdrop `ColorRect` resizes.
- `scenes/battle/arena_layout.gd`, `scenes/battle/battle.tscn`, `scenes/battle/battle.gd`: center battle formation slots and floor platforms in the live viewport, reposition cards/marker/floor on viewport resize, and anchor `YourTeamLabel`, `EnemyLabel`, `AllySynergyLabel`, and `EnemySynergyLabel` to the bottom edges.
- `scenes/team/team.gd`: tighten vertical spacing between the stacked Middle slots so the Team screen fits cleanly within 720px height without vertical overflow.
- `tests/scenes/aspect_scaling_test.gd`: verify project stretch settings, backdrop shader aspect sync, and responsive layout/centering across 16:9 (1280×720), 21:9 ultrawide (1706×720), 16:10 (1280×800), and 4:3 (1280×960) viewports.
