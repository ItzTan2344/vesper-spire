# Vesper Spire

A 2D single-player auto-battler for PC, made in **Godot 4.7.2**. Summon and upgrade troops, then build a squad of four around family bonuses, element matchups and gear sets. Your formation fights automatically, and two well-timed orders per battle can turn it.

![Two four-troop formations in battle, with the round order and playback controls above the arena](docs/images/battle.png)

## What you can play

- **Campaign.** Fight through 40 stages across four chapters, with bosses, Stage Omens and Elite affixes. Preview enemy formations and element matchups, find stages by gear drop, and repeat cleared stages for rewards.
- **The Spire.** Clear stage **1-10** to unlock three modes. **Tower** is an endless climb with a boss every five floors and direct access to unlocked floors. In **Ascent**, start at floor one and choose a boon after every third floor. Some floors add a **Dark Stair**: stronger enemies for an extra boon. A defeat ends the run. The **Colossus Trial** is a weekly score challenge against one oversized Legendary boss.
- **Story.** Sixteen short scenes around the campaign tell who silenced the Spire's evening bell. Skip any of them and read them later in Index, Chronicle.
- **Rival Duels.** Clear five stages to unlock. Five rival teams a day, each stronger, for crystals, gold and a rating that sets your rank. Five attempts a day. The **Draft** tab is always open: pick four troops one-of-three from the whole roster, then try for 7 wins before 3 losses.
- **Idle cache.** Gold and XP potions pile up while you are away (up to 8 hours) and wait on the Hub.
- **Daily Missions.** Earn crystals, gold and XP potions by completing daily objectives.
- **Achievements.** 30 long-term milestones across every mode, tracked in the Index.

## Building and testing a squad

- **Collect and upgrade.** The game has 82 original troops across eleven families and five elements. You can summon 70 of them; the other 12 are stage bosses. The Standard Banner offers family focus, and the Astral Conclave, Prism Wardens and Anima banners rate up their own exclusive troops. Each banner shows individual pull odds and summon history and keeps its own pity. Raise troops to 7★, upgrade skills and equip 12 gear pieces across four sets. Preview stat changes before confirming an equipment move. Every currency is earned in game.
- **Battle Tactics.** Pick Vanguard, Execute (weakest first, at a damage cost) or Raid (back row first) on the Team screen. Odds and Suggest Team follow the choice.
- **Battle Orders.** Step in twice per fight: Focus Fire on a chosen enemy, Hold the Line for DEF, or Press On to ready skills sooner. Replays keep your orders.
- **Gear Forge.** Spend Gold to enhance worn gear up to +5 from the Troops screen.
- **Beasts.** Anima masters call a smaller beast that fights beside them. Each master has two, and they alternate as they fall.
- **Territories.** Prism Wardens skills claim the battlefield for a few rounds, strengthening their side. Only one Territory holds at a time, so a new cast replaces the old one.
- **Plan your formation.** Field two or four troops from a family to gain its bonuses. Search your roster, compare troops side by side, and save three team presets. **Suggest Team** simulates lineups against the selected stage or floor. The Index shows troop recruitment sources, gear drops, status effects, and lifetime records.
- **Review the fight.** Pause, skip, or play battles at 1×, 2× or 3× speed. Filter the Combat Log by round and text, then check individual troop contributions in the results screen.

| Hub | Troops | Spire Tower |
|---|---|---|
| ![Hub with the next battle, idle cache, current team and links to every mode](docs/images/hub.png) | ![Ash Choir Seraph's portrait, stats and upgrades on the Troops screen](docs/images/troops.png) | ![Tower floor 10 showing the tower, boss formation, rewards and floor jump control](docs/images/spire-tower.png) |

## Run from source on Windows

1. Install the standard build of [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/).
2. Clone this repo and run `tools/play.bat` (or open `project.godot` in Godot and press **F5**).

## Development

- Battle and meta logic is pure GDScript (`RefCounted`) and runs headless. Scenes only show the state and play back battle event logs.
- Troops, skills, gear, stages, banners and balance values live in Godot `.tres` resources under `data/`.
- Headless gdUnit4 tests cover combat, progression and screen flows. Bot playtests check campaign pacing and Spire progression.

Install Python 3 and `gdtoolkit==4.5.0`, then set `GODOT_PATH` to the Godot console executable if your installation differs from the project's default path. [Tool guide](tools/README.md)

```sh
python tools/verify.py
```

## Project layout

Each folder has a README with details.

| Path | What's in it |
|---|---|
| [`scripts/`](scripts/README.md) | Battle and meta logic, resource definitions and autoloads |
| [`scenes/`](scenes/README.md) | Game screens and shared UI |
| [`data/`](data/README.md) | Troops, families, skills, gear, stages, banners and balance |
| [`assets/`](assets/README.md) | Card art, fonts, shaders, VFX and SFX |
| [`tests/`](tests/README.md) | gdUnit4 suites |
| [`tools/`](tools/README.md) | Verify, playtest, sim and tuning scripts |
| [`.agents/`](.agents/README.md) | Godot skill guides for AI coding agents |
| [`Updates/`](Updates/README.md) | Design log. Each numbered update overrides the ones before it |
| [`IMPROVE_LOG.md`](IMPROVE_LOG.md) | Ideas the self-improvement loop carries between runs |
| `docs/images/` | README screenshots |

## Credits

All characters and names are original. Third-party assets are CC0, MIT or SIL OFL; see [CREDITS.md](CREDITS.md).
