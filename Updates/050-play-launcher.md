# 050: Root game launcher, faster startup and UI efficiency

- **Date:** 2026-12-17
- **Status:** approved (2026-12-17)
- **Asked by the user:** Add a shortcut or launcher outside of subfolders to run the game without opening the Godot editor, speed up launch by ~20–30%, and optimize how the game loads assets and runs screens/processes while keeping resource usage low.

## Decisions
- **Direct Windows shortcut in root (agent default for small task):** Created `Play Vesper Spire.lnk` at the project root pointing directly to `Godot_v4.7.2-stable_win64.exe --path "D:\vesper_spire"`, avoiding `cmd.exe` startup overhead (~100–140 ms) and console flash. Ignored `*.lnk` in `.gitignore` since shortcuts hold machine-specific paths, and kept the portable batch launcher at `tools/play.bat`.
- **Lazy troop portrait loading (agent default for small task):** Switched `TroopData` from eager `art` `ExtResource` textures to an exported `art_path` string with a lazy `art` property getter/setter. All 56 `data/troops/*.tres` files now store `art_path`, so startup only decodes the 4 portraits shown on the Hub instead of all 56 (`Catalog.load_default()` dropped from ~294 ms to ~87 ms).
- **Shared UI resources and lightweight collection stats (agent default for small task):** Cached `LabelSettings` and spaced `FontVariation`s in `Palette`, cached the 4 rarity frame textures and `StyleBoxTexture`s in `TroopCard`, and added `Leveling.stats_for()` / `StageFlow.owned_stats()` so `Screen.owned_card()` computes stats without deep-duplicating `TroopData` and `SkillData`.
- **Incremental selection in Troops and Index (agent default for small task):** Kept card references and the details container in `Troops` and `Index` so clicking another troop updates only the selected state and details pane instead of destroying and rebuilding all 56 `TroopCard`s.

## Changes
- Added local shortcut `Play Vesper Spire.lnk` at the project root and ignored `*.lnk` in `.gitignore`.
- Added portable fallback launcher `tools/play.bat` and documented it in `README.md`.
- Updated `scripts/resources/troop_data.gd` and all 56 `data/troops/*.tres` files to lazy-load portraits via `art_path`.
- Updated `scenes/ui/palette.gd`, `scenes/battle/troop_card.gd`, `scenes/battle/battle.gd`, `scenes/battle/signature_cut_in.gd`, and `scenes/battle/skill_banner.gd` to share cached `LabelSettings`, `FontVariation`, and rarity frame styles/textures.
- Added `Leveling.stats_for()` (`scripts/meta/leveling.gd`) and `StageFlow.owned_stats()` (`scripts/meta/stage_flow.gd`) and switched `Screen.owned_card()` (`scenes/ui/screen.gd`) to use it.
- Updated `scenes/troops/troops.gd` and `scenes/index/index.gd` to update troop selection incrementally.
- Added this update to `Updates/README.md`.
