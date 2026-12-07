# 039: Astral Conclave archetype and its featured banner

- **Date:** 2026-12-07
- **Status:** approved (2026-12-07)
- **Asked by the user:** Add a new archetype to the game, and a new banner dedicated to that archetype.

## Decisions
- **Archetype (user):** star-reading mages. **Astral Conclave** (`astral_conclave`, tag `Astral`). After the balance pass: 2: +15% Effectiveness · 4: +15% ATK, +15% Crit DMG. First draft: 2: +12% ATK · 4: +15% Effectiveness, +10% Crit DMG.
- **Troops (user):** 5, the Update 008 shape: 1 Common, 2 Rare, 1 Epic, 1 Legendary, one per element.
- **Banner pool (user):** the full Standard pool plus the 5 new troops, with a fixed rate-up on Astral Conclave.
- **Pity and exclusivity (user):** each banner keeps its own pity counter. The new troops are **not** added to the Standard Banner.
- **Rate-up strength (me, default):** the featured family gets weight ×8 within its rarity tier. Standard has 8 Legendaries and 8 Epics, so a featured Legendary or Epic is about 50% of that tier, and the featured Rares take about 55% of the Rare tier. The banner's cost, rates and pity (50, Legendary) match Standard.
- **Featured banners ignore the player's focus pick (me, default):** the focus picker only shows on the Standard Banner. The featured banner's family is fixed.
- **Save format (me, default):** `pity` becomes a dictionary keyed by banner id. An old save's single number becomes the Standard Banner's pity.
- **Kits (me, default):** the 5 troops reuse the Ash Choir troops' stat lines and skill shapes (already balanced in Update 008), with new names, elements, conditions and portraits. Portraits were recoloured Ash Choir SVGs at first. The user asked for different portraits, so each troop now has its own hand-drawn SVG in the Moonlit Arcana style, keeping the violet palette.
- **Banner switcher (me, default):** one button per banner above the banner panel on the Summon screen.

## Changes
- **Content:** `data/families/astral_conclave.tres` (registered in `data/balance.tres`), 5 troops in `data/troops/astral_*.tres` (Tide Stargazer, Common, water · Dawn Seer, Rare, light · Flare Orrerist, Rare, fire, healer · Grove Augur, Epic, nature · Eclipse Hierarch, Legendary, dark), 5 portraits in `assets/cards/portraits/astral_*.svg`, and `data/banners/astral_conclave.tres`.
- **Banners:** `BannerData.featured_family`. `Catalog.banners` lists Standard first, then every other banner in `data/banners/` by id. `Catalog.banner` is still the Standard Banner. `Summon.pull` takes an optional banner, and `Summon.focus_of` picks the featured family over the player's focus.
- **Save:** `PlayerSave.pity` is now banner id -> count, with the migration for old saves in `_load_pity`.
- **Screens:** the Summon screen has banner tabs and hides the focus picker on featured banners. The Index lists every banner that offers a troop. The family colour is in `Palette.FAMILIES`, and the star-and-orbit sigil is in `GameIcon`.
- **Tools:** `validate_run.gd` checks every banner and its featured family.
- **Tests:** counts are now 51 troops and 9 families. Added `summon_test` coverage for the featured rate-up, separate pity and the exclusive pool, and `player_save_test` coverage for legacy pity migration and bad pity values. Added `tests/scenes/summon_banners_test.gd` for the tab switch, the hidden focus picker and pulls landing in the featured banner's history.
- **Docs:** README, `data/`, `scenes/` and `assets/` READMEs, and CREDITS.
- **Balance pass (user asked):** a family round-robin with each family's Common + first Rare + Epic + Legendary, every family playing both sides, no gear (the Update 008 method), using a scratch script that wasn't committed.
  - **First draft, Lv 15, 100 seeds:** Astral 42.8% (Orrerist team) and 41.1% (Seer team), with the field mean at 50%.
  - **Final bonus, Lv 15, 200 seeds:** Astral **50.0%** (Orrerist team) and **45.5%** (Seer team). Field: Ash Choir 69.1, Gale Riders 61.7, Verdant Pact 59.7, Iron Oath 53.2, Tide Syndicate 44.7, Hollowborn 43.9, Crown Academy 41.5, Veil Clan 26.4.
  - **Final bonus, Lv 40, 150 seeds:** Astral 39.6% (32.5% before the change). That is 7th of 9, above Veil Clan (17.6%) and near Crown Academy (42.9%).
  - Only the family bonus changed. Troop kits are unchanged.
  - **Seen, not fixed (outside this update):** the older families are far apart (Veil Clan about 18–28% vs Ash Choir about 66–69%). Worth its own balance update.
- **Portraits (user asked):** 5 new SVGs, each a different scene:
  - **Stargazer:** a telescope by the sea under a crescent moon.
  - **Seer:** blindfolded, with a sunrise halo and an eye orb.
  - **Orrerist:** goggles, a floating orrery and an observatory dome.
  - **Augur:** an antler-branch crown, a star staff and a constellation grove.
  - **Hierarch:** an eclipse corona, a star mitre and a night-sky cape.
