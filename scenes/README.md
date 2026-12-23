# scenes/

Screens and their UI code. Main scene: `hub/hub.tscn` (GL Compatibility renderer, 1280×720).
Scenes only display state from `scripts/` and play back battle event logs; game rules don't
belong here. [scripts/](../scripts/README.md)

| Folder | Screen |
|---|---|
| `hub/` | Entry point. Links to Stages, The Spire, Missions, Summon, Troops, Team, Index and Settings, with "ready to do" badges from `Notices` |
| `stages/` | Chapter tabs, gear drop filter, stage previews (enemies, chapter rules, element matchups, rewards), and the Campaign Recruits checklist |
| `battle/` | `battle.gd` runs the fight and decides what each battle event shows. `battle_fx` draws it (casts, hits, floating text, shake) using `troop_card`, `attack_effect` and `skill_banner`; `turn_bar` is the turn order. `order_bar` gives battle orders: each one reruns the seeded sim with the order added, so playback carries on from the same event. Clicking a card or turn chip opens `unit_inspector`. The gear (or Esc) opens `battle_menu`: Resume, settings and Retreat. The top-right controls are `hud_button`s: icons that keep their `text` as a hidden name. The `combat_log_panel` filters by round and text. `battle_results` is the screen after the fight, using `battle_rewards`, `battle_report` (Your Team / Enemies toggle), `battle_replay` and the title ribbon `result_banner`. The knockout that ends a battle plays `finishing_blow` |
| `summon/` | Banner tabs (Standard and featured), family focus, odds and searchable Summon History with a rarity filter |
| `team/` | Four formation slots, searchable roster, swaps, Bonuses and Setup (tactics, presets and Auto-Gear with Undo) |
| `troops/` | Collection, filters for affordable upgrades, searchable gear fitting with a stat preview, favorites and side-by-side compare |
| `index/` | Troops, Gear, Families, Status, Records, Achievements and History (replays) tabs |
| `spire/` | Tower floor selection on a drawn, clickable tower (`spire_tower`), enemy formation, Ascent boon cards (`boon_card`), the weekly Colossus Trial tab (`trial_panel`) and Suggest Team |
| `story/` | `story_player`: a story scene over any screen. `StoryPlayer.start_fight` opens a campaign fight with its scene; the Index Chronicle tab rereads them |
| `duel/` | Rival Duels: five daily rivals, rank and attempts, plus the Practice Skirmish sandbox (`skirmish_panel`) and the Draft Gauntlet (`draft_panel`) |
| `missions/` | Daily Missions with a progress track (`mission_track`), Claim / Claim All buttons and the all-done bonus |
| `settings/` | Volume, default battle speed, Reduce Effects, reset save |
| `ui/` | Shared pieces: `TeamSuggestion` (the Suggest Team dialog), `Screen` (base class for menu screens: backdrop, top bar, `content`), `Palette`, `GameIcon`, `StatusSeal` (status effect emblem), `SettingRows` (settings shared with the battle menu), and `theme.tres` |

## Rules

- Menu screens extend `Screen` and rebuild `content` in `refresh()`, which reruns when the save changes.
- Colors come from `Palette`. Don't edit `ui/theme.tres` by hand: change `tools/build_theme.py` and run it.
- Scene tests are in `tests/scenes/` and also run in `python tools/playtest.py smoke`. [tests/](../tests/README.md)
