# scripts/

Game logic and content classes. Battle and meta logic here is pure GDScript: `RefCounted`
or `Resource`, never `Node`, so it runs and tests headless. Scenes only show state and play
back battle event logs.

| Folder | What it holds |
|---|---|
| `battle/` | Seeded battle simulation. `BattleSim` runs a fight and emits a `BattleLog` of `BattleEvent`s; `targeting`, `damage_calc`, `battle_unit` and `battle_stats` (per-troop totals for the results screen) feed it |
| `meta/` | Everything outside a fight: `Catalog` (all content by id), `PlayerSave` (JSON-safe save data), `Summon`, `Leveling`, `Upgrades`, `StageFlow`, `StageReward`, `Records`, `Notices` (Hub badges), `SkillText`, `Spire` (endless tower floors built from a floor number), `Ascent` (the boon-pick run), `Missions` (daily goals derived from save counters), `TeamAdvisor` (simulates owned four-troop teams), `Idle` (away rewards), `Duel` (daily rival teams and rating), `Draft` (the one-of-three squad run), `Skirmish` (custom practice sandbox and multi-fight sim), `BattleHistory` (rewatchable battle snapshots), `Tactics` (target-rule names), `Story` (which chapter scenes are due or readable), `Achievements` (lifetime badges read from the save), `Trial` (the weekly Colossus Trial boss and scores), `Clock` (the only reader of the system clock and time zone) |
| `resources/` | `Resource` classes behind the `.tres` files in `data/`: troop, skill, effect, condition, stage, chapter, gear, gear set, banner, family, omen, affix, domain, balance, spire, boon, mission, achievement, beast, order, story scene |
| `autoload/` | The only Node code here. `GameState` owns the catalog, the save (`user://save.json`, with a Retry Save notice when a write fails) and screen handoffs. `Sfx` plays sounds and crossfades music |

## Rules

- No balance numbers in scripts. Numbers live in `data/` (most in `data/balance.tres`). [data/](../data/README.md)
- Battles must stay deterministic for a given seed. Bots, sims and tests depend on it.
- Static typing everywhere, official GDScript style. Run `python tools/check.py` after a new `class_name` (it re-imports).
- New logic gets a headless test in the matching `tests/` folder. [tests/](../tests/README.md)
