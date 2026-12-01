# scenes/

Screens and their UI code. Main scene: `hub/hub.tscn` (GL Compatibility renderer, 1280×720).
Scenes only display state from `scripts/` and play back battle event logs; game rules don't
belong here. [scripts/](../scripts/README.md)

| Folder | Screen |
|---|---|
| `hub/` | Entry point. Links to Stages, The Spire, Missions, Summon, Troops, Team, Index and Settings, with "ready to do" badges from `Notices` |
| `stages/` | Chapter tabs, gear drop filter, stage previews (enemies, chapter rules, element matchups, rewards) |
| `battle/` | Plays back a `BattleLog`: `troop_card`, `attack_effect`, `skill_banner`, `combat_log_panel`, then `battle_rewards` and `battle_report` (per-troop results) |
| `summon/` | Standard Banner, family focus, odds and Summon History |
| `team/` | Four slots (Front, Middle A, Middle B, Back), three presets, slot swaps |
| `troops/` | Collection, upgrades, gear, favorites and side-by-side compare |
| `index/` | Troops, Gear, Families, Status and Records tabs |
| `spire/` | The Spire: Tower and Ascent tabs, floor card, enemy formation, boon choice, Suggest Team |
| `missions/` | Daily Missions with claim buttons and the all-done bonus |
| `settings/` | Volume, default battle speed, Reduce Effects, reset save |
| `ui/` | Shared pieces: `TeamSuggestion` (the Suggest Team dialog), `Screen` (base class for menu screens: backdrop, top bar, `content`), `Palette`, `GameIcon`, and `theme.tres` |

## Rules

- Menu screens extend `Screen` and rebuild `content` in `refresh()`, which reruns when the save changes.
- Colors come from `Palette`. Don't edit `ui/theme.tres` by hand: change `tools/build_theme.py` and run it.
- Scene tests are in `tests/scenes/` and also run in `python tools/playtest.py smoke`. [tests/](../tests/README.md)
