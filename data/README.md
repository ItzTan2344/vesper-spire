# data/

All game content and balance numbers, as `.tres` Resources. The classes behind them are in
`scripts/resources/`, and `Catalog` (`scripts/meta/catalog.gd`) loads them. Never hard-code
these numbers in scripts.

| Path | What it holds | How it's loaded |
|---|---|---|
| `balance.tres` | Global numbers: damage formula, element chart, leveling and upgrade costs, starting resources | Directly |
| `troops/` | 56 troops. Skills are sub-resources inside each troop file | Every file in the folder |
| `gear/` | 12 pieces (weapon, armor, charm × tiers 1–4) | Every file in the folder |
| `gear_sets/` | 4 tier sets with 2- and 3-piece bonuses | Through gear |
| `families/` | 10 families and their 2- and 4-troop bonuses | Listed in `balance.tres` |
| `stages/` | `chapter_N.tres` plus 30 stages, 10 per chapter, bosses on 4, 7 and 10 | Chapters found by file name, played in number order |
| `omens/` | Chapter 2 Stage Omens (hit qualifying troops on both sides) | Through stages |
| `domains/` | Battlefield Domains deployed by skills (one active at a time, stack with Omens) | Through skills |
| `affixes/` | Chapter 3 Elite affixes (enemy only) | Through stages |
| `spire.tres` | Spire tuning: floor levels, boss floors, omens, elites, rewards, boon cadence and rarity weights, weekly Ascent bonus | Directly |
| `boons/` | 12 Ascent boons (team-wide bonuses for one run, each common, rare or epic) | Every file in the folder |
| `missions/` | 7 daily missions | Every file in the folder |
| `achievements/` | 30 lifetime achievements (badges, no rewards) | Every file in the folder |
| `banners/` | The Standard Banner, plus featured banners (`featured_family` set) such as Astral Conclave | Standard directly, the rest from the folder |
| `skills/` | `strike.tres`, the shared basic attack | Through troops |

## Changing content

- **Stages and chapters:** read the stage guide first and use its tools (`scaffold_stage.py`, `edit_stage.py`, `tune.py`) instead of hand-editing. Every stage must pass the reference-band and pacing tests. [Stage guide](../tools/stages/README.md)
- A new chapter is picked up from its `chapter_N.tres` file name. No list to update.
- After any change, run `python tools/validate.py content` (~1 s), then the gate. [Tool guide](../tools/README.md)
- All troop names and characters are original. Never copy a specific anime or game.
