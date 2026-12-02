# Vesper Spire

A 2D single-player auto-battle collector game made in **Godot 4.7.2**. You summon troops, level them up, build a team of four and watch them fight through three campaign chapters.

![Battle](docs/images/battle.png)

**Grind → summon and upgrade → build a team of 4 → watch the auto battle → grind more.**

## Features

- **46 original troops** in **8 families**: Hollowborn, Veil Clan, Crown Academy, Iron Oath, Ash Choir, Verdant Pact, Tide Syndicate and Gale Riders. Fielding 2 or 4 troops from the same family gives a team bonus.
- **5 elements** (Fire, Nature, Water, Light, Dark) that counter each other, so you have to weigh element matchups against family bonuses.
- **30 stages over 3 chapters**, with bosses, Stage Omens and Elite affixes. Preview enemy formations, element matchups and rewards, or filter stages by gear drop.
- **The Spire** is an endless tower of ever-stronger floors. Jump to an unlocked floor by number, or try **Ascent**, where you pick boons and one defeat ends the run. **Suggest Team** simulates your best four for any stage or floor. **Daily Missions** reward a few goals each day.
- The **Standard Banner** offers family focus, individual next-pull odds and Summon History with rarity totals.
- Raise troops to 7★, upgrade damage and healing skills, and equip 12 gear pieces across four sets. Preview how equipment and set bonuses will change a troop's stats before confirming. Search owned troops while building a team, save three presets, swap deployed troops, and compare troops side by side.
- Turn-based auto battles at 1×, 2× or 3× speed, with Pause, Skip, a Combat Log you can filter by round and text, and a per-troop results breakdown.
- An in-game Index with troop recruitment links, gear drop sources, families, status effects and lifetime Records.
- No real money. Every currency is earned in the game.

| Troops | Results |
|---|---|
| ![Troops](docs/images/troops.png) | ![Victory](docs/images/victory.png) |

## Running it

1. Install the standard build of [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/).
2. Clone this repo and open `project.godot` in Godot.
3. Press **F5**.

## How it's built

- Battle and meta logic is pure GDScript (`RefCounted`) and runs headless. Scenes only show the state and play back battle event logs.
- All content (troops, skills, gear, stages, banners and balance numbers) is `.tres` Resources under `data/`.
- **Tests:** headless gdUnit4 suites, gdtoolkit lint and format checks. [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4)
- **Bot playtests:** scripted accounts play the whole campaign to check pacing and difficulty. [Tool guide](tools/README.md)

```
python tools/verify.py   # full gate: tests, lint, content checks, smoke playtest
```

## Project layout

Each folder has a README with details.

| Path | What's in it |
|---|---|
| [`scripts/`](scripts/README.md) | Battle and meta logic, resource definitions and autoloads |
| [`scenes/`](scenes/README.md) | Hub, battle, summon, team, troops, stages, index and settings screens |
| [`data/`](data/README.md) | Troops, families, skills, gear, stages, banners and balance |
| [`assets/`](assets/README.md) | Card art, fonts, shaders, VFX and SFX |
| [`tests/`](tests/README.md) | gdUnit4 suites |
| [`tools/`](tools/README.md) | Verify, playtest, sim and tuning scripts |
| [`Updates/`](Updates/README.md) | Design log. Each numbered update overrides the ones before it |
| [`IMPROVE_LOG.md`](IMPROVE_LOG.md) | Ideas the self-improvement loop carries between runs |
| `docs/images/` | README screenshots |

## Credits

All characters and names are original. Third-party assets are CC0, MIT or SIL OFL; see [CREDITS.md](CREDITS.md).
