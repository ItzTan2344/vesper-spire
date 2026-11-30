# Vesper Spire

A 2D single-player auto-battle collector game made in **Godot 4.7**. You summon troops, level them up, build a team of four and watch them fight through three campaign chapters.

![Battle](docs/images/battle.png)

**Grind → summon and upgrade → build a team of 4 → watch the auto battle → grind more.**

## Features

- **46 original troops** in **8 families**: Hollowborn, Veil Clan, Crown Academy, Iron Oath, Ash Choir, Verdant Pact, Tide Syndicate and Gale Riders. Fielding 2 or 4 troops from the same family gives a team bonus.
- **5 elements** (Fire, Nature, Water, Light, Dark) that counter each other, so you have to weigh element matchups against family bonuses.
- **30 stages over 3 chapters**, with bosses, Stage Omens and Elite affixes.
- Summon banners with duplicates and universal shards, a 7★ star system, skill upgrades and 12 pieces of gear.
- Turn-based auto battles at 1×, 2× or 3× speed, with a per-troop breakdown after each fight.
- An in-game Index of every troop, gear piece, family and status effect.
- No real money. Every currency is earned in the game.

| Troops | Results |
|---|---|
| ![Troops](docs/images/troops.png) | ![Victory](docs/images/victory.png) |

## Running it

1. Install [Godot 4.7.2](https://godotengine.org/download) (standard build, not .NET).
2. Clone this repo and open `project.godot` in Godot.
3. Press **F5**.

## How it's built

- Battle and meta logic is pure GDScript (`RefCounted`) and runs headless. Scenes only show the state and play back battle event logs.
- All content (troops, skills, gear, stages, banners and balance numbers) is `.tres` Resources under `data/`.
- **Tests:** 200+ headless [gdUnit4](https://github.com/MikeSchulze/gdUnit4) tests, plus gdtoolkit lint and format checks.
- **Bot playtests:** scripted accounts play the whole campaign to check pacing and difficulty (`tools/playtest.py`, `tools/stage_tuning&creation/tune.py`).

```
python tools/verify.py   # full gate: tests, lint, content checks, smoke playtest
```

## Project layout

| Path | What's in it |
|---|---|
| `scripts/` | Battle and meta logic (pure GDScript) |
| `scenes/` | Hub, battle, summon, team, troops, stages, index and settings screens |
| `data/` | Troops, families, skills, gear, stages, banners and balance |
| `assets/` | Card art, fonts, shaders, VFX and SFX |
| `tests/` | gdUnit4 suites |
| `tools/` | Verify, playtest, sim and tuning scripts ([tools/README.md](tools/README.md)) |
| `Updates/` | Design log. Each numbered update overrides the ones before it ([Updates/README.md](Updates/README.md)) |

## Credits

All characters and names are original. Third-party assets are CC0, MIT or SIL OFL; see [CREDITS.md](CREDITS.md).
