# assets/

Only CC0 or permissively licensed assets. Record anything that needs credit in
[CREDITS.md](../CREDITS.md) and keep its licence file next to it.

| Folder | What it holds |
|---|---|
| `cards/portraits/` | 92 original SVG portraits (82 troops, 10 Anima beasts), referenced by the troop and beast `.tres` files. Cards fall back to a monogram without art |
| `cards/frames/` | Four rarity frames |
| `moon_gate.svg` | Default battle scenery, used by Chapter 1 and exhibitions |
| `saltglass_coast.svg`, `windmoor_wilds.svg`, `starfall_reliquary.svg` | Battle scenery for Chapters 2, 3 and 4. A chapter picks its own with `arena_scenery`; draw new ones at 2304×320 with the horizon at the bottom |
| `fonts/` | Almendra (titles), Barlow Semi Condensed (UI), `display.tres`. SIL OFL |
| `shaders/` | `backdrop.gdshader` (screen and arena skies), `portrait.gdshader`, `art_fade.gdshader` (hero art melting into the Troops panel), `status_aura.gdshader` (fire, armor, cracks and frost on battle cards) |
| `vfx/` | Battle hit, crit, heal and burst particles |
| `sfx/` | Sound effects. Built files: change the recipe in `tools/audio/build_sfx.py`, not the `.ogg` |
| `music/` | Menu, battle and boss loops (CC BY 3.0, credit required). The loop point is `loop_offset` in each `.import` |
