# 056: Archetype roster expansion (18 new troops)

- **Date:** 2026-12-18
- **Status:** approved (2026-12-18)
- **Asked by the user:** Branch off `main` and design + add at least 2 new troops for every existing archetype except Prism Wardens (any rarities), matching each family's style and identity.

## Decisions
- **Scope (user):** 2 new troops for each of the 9 non-Prism archetypes (`hollowborn`, `veil_clan`, `crown_academy`, `iron_oath`, `ash_choir`, `gale_riders`, `tide_syndicate`, `verdant_pact`, `astral_conclave`), adding 18 troops total (roster grows from 56 to 74). `prism_wardens` is skipped.
- **Rarity mix (me, default):** 7 Common, 6 Rare, 4 Epic, 1 Legendary. Standard-banner additions use a pyramid mix (6 Common, 6 Rare, 4 Epic, keeping 1 summonable Legendary per Standard family) so duplicate rates and Chapter 1–3 campaign pacing stay balanced; Astral Conclave receives 1 Common and 1 Legendary.
- **Element balance (me, default):** +2 Fire, +4 Water, +4 Nature, +4 Light, +4 Dark, keeping all 5 elements within 1 troop of each other (14 Fire, 15 each of Water, Nature, Light, Dark).
- **Banner pools (me, default):** The 16 new Standard-family troops are added to `standard.tres` (37 → 53) and to the base pools of `astral_conclave.tres` and `prism_wardens.tres`. The 2 new `astral_conclave` troops are added exclusively to `astral_conclave.tres` (42 → 60; `prism_wardens.tres` becomes 42 → 58).
- **Portraits (me, default):** 18 original Moonlit Arcana SVG portraits (`568×416`, `viewBox="0 0 284 208"`) under `assets/cards/portraits/`, using each family's palette and motifs.

## New Troops
- **Hollowborn:** `bone_lantern` (Hollowborn Bone Lantern, Rare, Light, Support), `mire_reaper` (Hollowborn Mire Reaper, Epic, Dark, Attacker)
- **Veil Clan:** `veil_whisper` (Veil Reed Whisper, Rare, Nature, Support), `veil_blade` (Veil Moon Blade, Epic, Water, Attacker)
- **Crown Academy:** `crown_archivist` (Crown Ink Archivist, Common, Water, Controller), `crown_marshal` (Crown Spire Marshal, Rare, Light, Tank)
- **Iron Oath:** `iron_pikeman` (Iron Gate Pikeman, Common, Water, Tank), `iron_chaplain` (Iron Vow Chaplain, Rare, Light, Healer)
- **Ash Choir:** `ash_acolyte` (Ash Censer Acolyte, Common, Dark, Controller), `ash_prelate` (Ash Pyre Prelate, Epic, Nature, Controller)
- **Gale Riders:** `gale_falconer` (Gale Spire Falconer, Common, Nature, Attacker), `gale_outrider` (Gale Dawn Outrider, Rare, Light, Attacker)
- **Tide Syndicate:** `tide_gunner` (Tide Powder Gunner, Common, Fire, Attacker), `tide_bosun` (Tide Kraken Bosun, Epic, Water, Tank)
- **Verdant Pact:** `verdant_sentinel` (Verdant Briar Sentinel, Common, Nature, Tank), `verdant_lynx` (Verdant Nightshade Lynx, Rare, Dark, Attacker)
- **Astral Conclave:** `astral_novice` (Astral Comet Novice, Common, Fire, Attacker), `astral_chronicler` (Astral Void Chronicler, Legendary, Dark, Support)

## Changes
- `data/troops/`: 18 new troop `.tres` files.
- `assets/cards/portraits/`: 18 new SVG portraits.
- `data/banners/standard.tres`, `data/banners/astral_conclave.tres`, `data/banners/prism_wardens.tres`: updated pools.
- `tests/content/content_test.gd`, `tests/meta/summon_test.gd`: updated roster counts and featured-banner pool assertions.
- `data/README.md`, `assets/README.md`, `CREDITS.md`, `Updates/README.md`: updated counts and documentation.
