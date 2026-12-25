# scenes/

Screens and their UI code. Main scene: `hub/hub.tscn` (GL Compatibility renderer, 1280×720).
Scenes only display state from `scripts/` and play back battle event logs; game rules don't
belong here. [scripts/](../scripts/README.md)

| Folder | Screen |
|---|---|
| `hub/` | Entry point, laid out as a round card table (`hub_table`) with a tarot deck per room. Links to Stages, The Spire, Missions, Summon, Troops, Team, Index and Settings, with "ready to do" lines from `Notices` |
| `stages/` | Road map per chapter (`RoadMap`, `StageMedal`), side panel for the picked stage (`StagePanel`), stained-glass chapter windows (`RoseWindow`), gear drop filter, stage previews (enemies, chapter rules, element matchups, rewards), and the Campaign Recruits checklist |
| `battle/` | `battle.gd` runs the fight and decides what each battle event shows. `battle_fx` draws it (casts, hits, floating text, shake) using `troop_card`, `attack_effect` and `skill_banner`; `turn_bar` is the turn order. `order_bar` gives battle orders: each one reruns the seeded sim with the order added, so playback carries on from the same event. Clicking a card or turn chip opens `unit_inspector`. The gear (or Esc) opens `battle_menu`: Resume, settings and Retreat. The top-right controls are `hud_button`s: icons that keep their `text` as a hidden name. The `combat_log_panel` filters by round and text. `battle_results` is the screen after the fight, using `battle_rewards`, `battle_report` (Your Team / Enemies toggle), `battle_replay` and the title ribbon `result_banner`. The knockout that ends a battle plays `finishing_blow` |
| `summon/` | Banner list, the picked banner's troops as one big card with the rest fanned behind it (`card_fan.gd`) inside brass rings whose ticks count toward the guarantee (`summon_wheel`), family focus, odds and searchable Summon History with a rarity filter |
| `team/` | A war table (`war_table`) with four formation slots in the battle diamond, on sideways `TroopCard`s; a drawer (`troop_drawer`) of searchable roster tiles, and swaps. Hover a troop for its skills. The marching orders (`orders_sheet`) have win chance, family bonuses (click one to filter the roster), tactic, three saved teams and Equip best gear with Undo |
| `troops/` | A card album (`album`) with quick filters that combine, a side panel headed by the troop under an arch (`troop_hero`) for levels, stars, skills and gear, favorites, and side-by-side compare (`troop_comparison.gd`) |
| `index/` | An open book (`open_book`) in a library, with a ribbon (`bookmark`) per tab: Troops, Gear (one row per slot, stage-code buttons for drops), Families (one per spread), Status, Records, Achievements (`medal`s), History (replays) and Chronicle tabs |
| `spire/` | A drawn, clickable tower (`spire_tower`) under the dusk sky; the side panel holds the floor's enemies, rewards, win chance and Climb. Also Ascent boon cards (`boon_card`), the weekly Colossus Trial tab (`trial_panel`, with the Colossus as a giant card) and Suggest Team |
| `story/` | `story_player`: a story scene over any screen. `StoryPlayer.start_fight` opens a campaign fight with its scene; the Index Chronicle tab rereads them |
| `duel/` | Rival Duels, a hall (`duel_hall`) with a banner (`hall_banner`) per daily rival, a rank plaque and a candle per duel left, plus the Practice Skirmish sandbox (`skirmish_panel`) and the Draft Gauntlet (`draft_panel`) |
| `missions/` | Daily Missions: one tarot card per mission (`mission_card`), and below them the locks (`mission_track`) on the all-done chest (`mission_chest`). Claim / Claim All |
| `settings/` | A control plate in front of turning cogs (`clockwork`): overall, music and effects volume as dials (`volume_dial`, still an `HSlider`), default battle speed, Reduce Effects, credits (keep in step with `CREDITS.md`), reset save |
| `ui/` | Shared pieces: `TeamSuggestion` (the Suggest Team dialog), `Screen` (base class for menu screens: backdrop, side menu, top bar, `content`), `DuskSky` (moon, stars and hills behind the Spire and stories), `RoomChange` (the transition between screens; change screens with `GameState.change_screen` so it plays), `Engraving`, `EngravedStyle`, `CardBack`, `WaxSeal`, `Sparks` and `Candle` (the engraved gold look), `Parchment` (ink on paper; `Parchment.ink` recolors controls built for dark panels), `SideMenu` (the tower: the links between screens, shared with the Hub), `LazyCards` (builds long card lists as they scroll into view), `Palette`, `GameIcon`, `StatusSeal` (status effect emblem), `SettingRows` (settings shared with the battle menu), and `theme.tres` |

## Rules

- Menu screens extend `Screen` and rebuild `content` in `refresh()`, which reruns when the save changes.
- Colors come from `Palette`. Don't edit `ui/theme.tres` by hand: change `tools/build_theme.py` and run it.
- Scene tests are in `tests/scenes/` and also run in `python tools/playtest.py smoke`. [tests/](../tests/README.md)
