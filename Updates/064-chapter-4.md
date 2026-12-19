# 064: Chapter 4, The Starfall Reliquary

- **Date:** 2026-12-19
- **Status:** approved (2026-12-19)
- **Asked by the user:** Make a new chapter 4 for the campaign. It should use some less popular team comps and slowly introduce the archetypes added since chapter 3. Work on a branch off `main` to avoid overlap with another agent.

## Decisions

All decisions below are mine, made as defaults. The user said they had no particular preference.

- **Theme.** The new archetypes are Astral Conclave (Update 038) and Prism Wardens (Update 043). Chapters 1–3 field them only three times as enemies. The less popular comps are the families Chapters 2–3 rarely field: Ash Choir, Hollowborn and Crown Academy. Every Chapter 4 enemy comes from those five families. No Iron Oath, Gale Riders, Tide Syndicate, Verdant Pact or Veil Clan.
- **Pacing of the new families.** The chapter starts with one Astral troop (4-1) and then one Prism troop (4-2). Mixed stages come next (4-3, 4-5, 4-6), then Astral- and Prism-led stages (4-8, 4-9). The finale combines both families.
- **Bosses show off the less popular comps as full families.** 4-4 is a full Ash Choir and 4-7 a full Hollowborn. 4-10 is Astral and Prism together.
- **Three new boss-only Legendaries (the user chose this).** Campaign bosses can't be summoned, so regular troops can't be bosses. Chapters 2 and 3 each added three. Each new boss is an original character with a hand-drawn SVG portrait in the existing style:
  - **Ash Cantrix Ysolde** (4-4): fire controller. Last Ember Hymn hits all enemies with Burn and ATK down. Cinder Requiem strikes the weakest enemy hard and slows it. Her passive, Smoldering Psalm, burns whoever hits her.
  - **Hollowborn Gravewarden Osric** (4-7): dark tank. Barrow Toll lowers all enemies' DEF. Grave Bulwark gives all allies DEF up and a heal. His passive, Unquiet Rest, heals him a little when hit. The first version could not be killed (0% reference win rate), so I cut his HP from 4300 to 3300, his DEF from 245 to 210 and all three of his heals and buffs.
  - **Astral Reliquarian Caelith** (4-10): light attacker. Starfall Litany hits all enemies and may stun. Reliquary Lance hits the weakest enemy and lowers its DEF. Her passive, Orbit of Relics, gives her ATK up whenever an Astral ally uses a skill.
- **No new chapter mechanic.** Omens stay Chapter 2's and elite affixes Chapter 3's. Chapter 4's identity is its families. I tried affixes on 4-1: they hurt the reference team without slowing players.
- **Levels jump from 87 to 122 and end at 155.** Pacing accounts leave Chapter 3 with starred, geared Legendaries (Oathkeeper Brann, Thornveil Matriarch, Pale Saint, Dean Marrowtide). At Lv88–100 they cleared every stage first try (0.04 mean repeats). Stage level is the only lever that weakens players without weakening the reference team, because the reference team scales with it.
- **Chapter 4 normal stages drop 1 universal shard per clear.** Bosses already did. Without it, 10 of 24 pacing accounts stalled: they sat at their star level cap (L40–60 at 3–5 stars) with 250k+ gold and thousands of XP potions they could not spend. Shards let farming accounts star up. This is a data-only change (`StageData.universal_shards`).
- **Reference teams were re-picked per stage** with `find_ref.py`, preferring the five theme families where a choice landed in band. Several now include Prism Warden, Prism Binder, Prism Mender, Mire Reaper, Rotroot Stalker, Crown Archivist or Ember Seal Weaver. All of them are non-Legendary.
- **Rewards follow the scaffold curve.** Gold starts at 4660 and rises 160 per stage. Every stage drops Tier 4 gear, and bosses drop two pieces.

| Stage | Lv | Enemies (rarity) | Reference team |
|---|---|---|---|
| 4-1 Cinder Vigil | 122 | Ash Canticle (E), Ash Seraph (L), Astral Seer (R), Bone Lantern (R) | Iron Warden, Prism Warden, Hexwright Corvin, Iron Banneret |
| 4-2 The Glass Barrows | 124 | Astral Stargazer (C), Mire Reaper (E), Prism Surveyor (C), Prism Mender (R) | Rotroot Stalker, Prism Warden, Hexwright Corvin, Crown Archivist |
| 4-3 Lecture of Falling Stars | 126 | Prism Surveyor (C), Solenne (L), Hexwright Corvin (E), Astral Augur (E) | Iron Warden, Prism Warden, Hexwright Corvin, Prism Mender |
| 4-4 Choir of the Last Ember (boss) | 129 | **Ash Cantrix Ysolde** (L), Ash Bellringer (R), Ash Acolyte (C), Ash Chanter (R) | Iron Warden, Ember Seal Weaver, Hexwright Corvin, Iron Banneret |
| 4-5 Lattice in the Mire | 130 | Prism Architect (L), Prism Warden (E), Mire Reaper (E), Bone Lantern (R) | Iron Warden, Prism Warden, Prism Binder, Iron Banneret |
| 4-6 Orrery Steps | 132 | Astral Chronicler (L), Astral Orrerist (R), Prism Warden (E), Prism Binder (R) | Iron Warden, Prism Warden, Veil Blade, Iron Banneret |
| 4-7 The Gravewarden's Barrow (boss) | 134 | **Hollowborn Gravewarden Osric** (L), Cinder Ghoul (C), Bone Lantern (R), Rotroot Stalker (R) | Iron Warden, Prism Warden, Hexwright Corvin, Prism Binder |
| 4-8 Augury Hall | 136 | Astral Augur (E), Astral Seer (R), Dean Marrowtide (L), Solenne (L) | Iron Warden, Mire Reaper, Hexwright Corvin, Iron Banneret |
| 4-9 Prism Bastion | 144 | Prism Warden (E), Prism Binder (R), Prism Mender (R), Astral Chronicler (L) | Tide Bosun, Prism Warden, Hexwright Corvin, Iron Banneret |
| 4-10 The Starfall Reliquary (boss) | 155 | **Astral Reliquarian Caelith** (L), Astral Seer (R), Prism Surveyor (C), Prism Warden (E) | Iron Warden, Prism Warden, Ash Prelate, Iron Banneret |

## Changes

- New `data/stages/chapter_4.tres` (indigo and violet arena) and `stage_4_01.tres` to `stage_4_10.tres`, scaffolded and edited with `tools/stages/`. The catalog picks the chapter up automatically.
- New troops `data/troops/cantrix_ysolde.tres`, `gravewarden_osric.tres` and `reliquarian_caelith.tres`, with portraits in `assets/cards/portraits/`. The summon pool leaves them out automatically because they are stage bosses.
- `tests/content/content_test.gd`: `FINAL_LEVELS` gains 155 and the roster count goes from 74 to 77. The Tier 4 test now requires Tier 4 drops from every stage from Chapter 3 onward.
- `tools/stages/README.md`: lists the current finales.

## Verification

- `tune.py audit`: all 40 stages in band. Chapter 4 reference rates are 76.5–82.5% for normal stages and 51.0–63.0% for bosses.
- `tune.py pacing`: PASS. Chapter 4 mean is 4.03 repeat clears (bosses 4.22, normal 3.95), with 0 stalls. Chapters 1–3 are unchanged.
- `python tools/verify.py`: ok in 92 s, with 441 game tests, 22 tool tests, import, content, both smoke checks, lint and format.
- The three portraits were rendered headlessly to PNG and checked by eye. There was no in-game rendered playthrough.

## Risks and follow-ups

- Four stages sit close to the 1.5 repeat-clear floor: 4-1 (1.88), 4-2 (1.54), 4-4 (1.63) and 4-9 (1.71). A future troop or economy change could push them out. Retune with `tune.py pacing` when that happens.
- Levels above 80 (the player cap) were already normal in Chapter 3. Chapter 4 at 122–155 makes the gap much bigger. A later chapter will need more progression headroom (stars, a level cap or gear) rather than more levels.
