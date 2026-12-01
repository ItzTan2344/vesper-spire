# 029: Auto-improve design run

- **Date:** 2026-12-01
- **Status:** done, awaiting user approval
- **Asked by the user:** Run `loop/loop-v2.md` with focus on the design aspect — how the game looks and presents itself — filling empty or lackluster parts of the UI with creative freedom.

## Decisions

- Work on `auto-improve` from `eca97fa` (`main`). Following Updates 022, 023 and 025, all five iterations go in this one numbered update.
- Every iteration is a visual/presentation enhancement inside existing screens without changing gameplay rules, balance numbers or save formats, so each is a small-to-contained visual task with defaults recorded here.
- Baseline: rendered capture of all screens (`tools/capture.tscn`, muted) revealed five clear empty/lackluster spots:
  1. Troops and Index detail headers are wide empty dark boxes with zero character artwork/showcase.
  2. The Summon screen before pulling is 68% empty void with only `"Recruits appear here."`.
  3. The Hub has a huge empty sky above the title, no skyline silhouette, and a plain 1-line "Next battle" footer.
  4. The Stages screen has no chapter banner card (only plain text tabs), and Stage Preview enemy cards have no enemy portraits.
  5. Index Status Effects and Records tabs are bare text tables leaving most of the viewport empty.

## Changes

### 1. Hero showcase header on Troops and Index detail panes (bold change #1)

- Before: clicking any troop in Troops or Index opened a wide dark box on the right with only the troop's name, four small chips and buttons — zero character artwork and large empty space on the right.
- Pitches
  - Users can now see a framed hero portrait showcase with rarity gems, element/family badges and element-tinted header on the Troops and Index detail panes.
  - Users can now toggle a full-screen "clean portrait" photo mode for any troop.
  - Users can now see a troop's combat power rating in the detail header.
- Picked the framed hero showcase header. Built `Screen.hero_header` shared by both `scenes/troops/troops.gd` and `scenes/index/index.gd`: a `138×146` rarity-bordered showcase portrait (with top-left rarity gems, top-right element badge, bottom-left family emblem) beside the title, wrapping identity chips, an `"In team · <Slot>"` badge when deployed (on Troops), and dimming for unowned troops (on Index). The panel subtly tints toward the troop's element while keeping high contrast.
- Default (me): reuse `Screen.portrait` and `Palette.RARITY_GEMS` so all troop portraits stay consistent with cards, results and Summon History.
- Sources: [Gacha character detail UI layout guide](https://sweetprompt.com) and standard portrait-first RPG hero sheets (character art + rarity framing + floating element/role badges).
- Test: `troops_collection_test.gd > test_hero_showcase_header_on_troops_and_index` verifies `HeroShowcase`, `HeroPortrait` art texture, `HeroGems` count, `"In team · Front"` tag on Troops, and showcase rendering on Index.
- Kept. Scene suite (57 tests), lint, and format passed; visually verified in rendered captures.

### 2. Summon Spotlight Stage before pulling

- Before: opening Summon showed the banner on the left and a 68%-wide empty dark void on the right with only the grey caption `"Recruits appear here."`. Switching the Focus family gave no visual preview of who was boosted.
- Pitches
  - Users can now browse featured Legendary or Focus-family troop cards on the Summon screen before pulling, and click any card to inspect its stats and skills.
  - Users can now see a live animated summon portal circle on the right side of the Summon screen.
  - Users can now test-run a featured Legendary in a one-click trial battle from the banner.
- Picked the Featured Spotlight stage. When no pull results are active, the right side shows `"Featured Legendaries"` (or `"<Family> Spotlight"` with a `"×N Rate-Up"` badge when a Focus family is chosen), displaying up to 10 clickable `TroopCard`s with `"Owned"` / `"Unowned"` tags. Clicking any card opens a `TroopPreview` modal reusing `Screen.hero_header`, base stats and skills. Switching Focus resets to the new family's spotlight, and after a pull a `"Featured troops"` button returns to the spotlight.
- Default (me): `tools/capture.gd` now also captures `summon_spotlight.png` before calling `pull(10)`.
- Sources: standard gacha banner showcase patterns (*Genshin Impact*, *Honkai: Star Rail*, *Wuthering Waves*) pairing banner controls with featured character cards and one-click detail inspection before committing currency.
- Test: `tests/scenes/design_polish_test.gd > test_summon_spotlight_shows_featured_and_inspect_dialog` checks the default Legendary spotlight, switching to Veil Clan focus, clicking a card to open `TroopPreview` with `HeroShowcase`, pulling, and returning via `"Featured troops"`.
- Kept. Tests, lint, and format passed; visually verified in rendered captures.

### 3. Atmospheric Hub skyline and featured Campaign Card (bold change #2)

- Before: the Hub had a plain dark purple sky with a large empty space above the title, no skyline silhouette, and only a single plain gold text line (`"Next battle: 1-5 Courier's Road (Lv 17)"`) at the bottom.
- Pitches
  - Users can now see their active chapter's twilight skyline on the Hub backdrop, a clickable Campaign & Next Battle progress card, and live squad count + active family synergy chips above their team.
  - Users can now see a live animated idle battle diorama in the Hub background.
  - Users can now pin a favorite troop as a giant full-height mascot on the Hub.
- Picked the chapter skyline + Campaign Card + synergy bar. Added `Screen.apply_chapter_sky` so the Hub backdrop renders the active chapter's sky palette and spire/cliff/hill skyline from `ChapterData`. Replaced the 1-line footer with a clickable `CampaignCard` styled in the chapter's arena accent (red for boss stages) showing `"NEXT BATTLE"` / `"BOSS BATTLE"` / `"CAMPAIGN CLEAR"`, chapter progress bar, next stage name, level, and enemy element icons. Added a deployed count (`"3 / 4"`) and active family synergy chips beside `"Your team"`.
- Default (me): `CampaignCard` is a clickable `PanelContainer` (with hover highlight and pointing-hand cursor) rather than a `Button` so the right-hand `Stages` tile keeps initial keyboard focus and first-button order.
- Sources: RPG/gacha home hub campaign progress card patterns (chapter landmark backdrop + clickable next-stage progress banner + active squad readiness).
- Test: `tests/scenes/design_polish_test.gd > test_hub_shows_chapter_skyline_and_campaign_card` verifies the Hub backdrop's `ridge_height > 0`, `CampaignCard` next-battle label and stage name, and `ChapterProgress` bar value.
- Kept. Tests, lint, and format passed; visually verified in rendered capture.

### 4. Chapter Banner Card on Stages and Enemy Portraits in Stage Preview

- Before: switching chapters on the Stages screen only changed plain text tabs and the list of stage rows; there was no visual chapter header or chapter-themed backdrop, and enemy entries inside Stage Preview were text-only boxes with no troop art.
- Pitches
  - Users can now see a chapter-themed banner card (with skyline art, level range, omen/elite counts, boss portraits and progress bar) on Stages, plus framed enemy portraits in Stage Preview.
  - Users can now view a node-graph world map for each chapter instead of a stage list.
  - Users can now see a recommended counter-element strip at the top of Stage Preview.
- Picked the Chapter Banner Card + Enemy Portraits. Added `ChapterBanner` above the stage list using `backdrop.gdshader` + `Screen.apply_chapter_sky` in that chapter's arena palette (and re-themed the full Stages screen backdrop per selected chapter). The banner shows chapter name, level span, omen/elite stage chips, framed boss portraits (dimmed once cleared), and a chapter progress bar. In `preview(stage)`, each enemy formation card now leads with a `68×76` rarity/boss/elite-framed portrait.
- Default (me): banner height stays compact (~74 px) so the stage list remains immediately visible without scrolling.
- Sources: mobile RPG chapter select banner and target-intel enemy portrait patterns (chapter atmosphere banner + progress bar + framed boss/enemy intel portraits).
- Test: `tests/scenes/design_polish_test.gd > test_stages_chapter_banner_and_preview_portraits` checks `ChapterBanner`, `ChapterBannerProgress`, chapter-2 backdrop re-theming, and one `EnemyPortrait` per enemy in Stage Preview.
- Kept. Tests, lint, and format passed; visually verified in rendered captures.

### 5. Visual Status Effects codex, Records dashboard, and shared portrait cleanup

- Before: Index's Status Effects tab was a single plain text box with no icons or buff/debuff distinction, and the Records tab was 9 bare text rows squished to the left third of the screen. `skill_banner.gd` also kept its own duplicate portrait builder.
- Pitches
  - Users can now browse Status Effects as icon-badged Buff vs Debuff & Control cards and view their Records as a visual KPI dashboard with Collection and Campaign progress bars.
  - Users can now filter Status Effects by keyword search in the Index.
  - Users can now export or copy their Records summary as text.
- Picked the visual Status Effects & Records overhaul (plus unifying `skill_banner.gd` onto `Screen.portrait`). Status Effects now groups statuses into `Buffs` (green accent) and `Debuffs & Control` (red accent) in a 2-column card grid, each with a bordered icon badge from `TroopCard.STATUS_ICONS`, plus an accented rules card below. Records now opens with side-by-side Collection and Campaign progress cards (with per-chapter cleared breakdown) above a 3-column KPI card grid with icons and large bold values. `skill_banner.gd` now calls `Screen.portrait(troop)` directly.
- Default (me): `RecordsGrid` keeps its name and label/value text order so existing assertions remain intact.
- Sources: RPG codex & player dossier UI conventions (icon-badged buff/debuff taxonomy + completion progress bars + KPI stat cards).
- Test: `tests/scenes/design_polish_test.gd > test_index_status_cards_and_records_dashboard` checks one `StatusBadge` per status, Buffs / Debuffs & Control headings, `RecordsProgress`, and the 3-column `RecordsGrid` card count.
- Kept. Full `python tools/verify.py` (all tests, lint, format, content validation, and smoke) and rendered captures verified.

### Completion

- All five iterations shipped on `auto-improve` and passed full `python tools/verify.py` plus visual verification via `tools/capture.tscn`. Nothing was reverted.
- Iterations 1 and 3 are the run's two bold visual changes.
