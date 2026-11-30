# 019: Playthrough Polish, Balance & UX

- **Date:** 2026-11-29
- **Status:** approved (2026-11-30)
- **Asked by the user:** Register all playthrough findings (2 bugs, game design & balance improvements, and features/UX improvements) into one update. Tackle the 2 bugs first, then game design and balance, before advancing to features/UX.

## Plan (3 phases)

### Phase 1: Bug fixes (do first)
1. **Battle TurnBar z-order overlap:** `_turn_bar` renders on top of the Victory/Defeat results overlay (`scenes/battle/battle.gd`).
2. **Exit ObjectDB/resource leak:** `playtest.py visual` exits with `4 ObjectDB instances were leaked at exit` / `2 resources still in use at exit`.

### Phase 2: Game design & balance (settle design choices with user before implementing)
1. **Family synergy vs. 4-Boss Legendary soup:** Late-game teams converge on 4 boss Legendaries from 4 different families (0 family bonuses).
2. **Economy balance (XP Potions vs. Gold):** Accounts finish Chapter 3 with 51–67% of XP potions unused while spending 98–99% of Gold.
3. **Chapter 3 progression & growth axis:** Late-game relies heavily on RNG retries at star caps rather than meaningful growth.
4. **Banner dilution across 8 families:** Single Standard Banner pools 46 troops, diluting non-boss duplicate acquisition.
5. **Gear buildcrafting identity:** Linear T1–T4 fixed stats lack set bonuses or role trade-offs.

### Phase 3: Features & UX / QoL (approved 2026-11-30)
1. **Stages screen:** Chapter tabs or auto-scroll to frontier; pre-battle stage preview (formation, skills/affixes, drops); Repeat popup naming dropped gear pieces.
2. **Post-battle flow & results:** Direct `Next Stage` / `Retry` / `Troops` / `Team` buttons; structured Combat Report vs. Rewards layout.
3. **Battle readability:** Clearer turn-order bar (active highlight, dimmed acted units, mini portraits/element tints); visible skill cooldown pips and Omen/family synergy text without requiring hover.
4. **Troops & Team QoL:** Multi-level (`×5` / `Max to cap`) button; filtering/sorting by family/element/role/level + active-team badge; team presets; detail scroll persistence across upgrades.

## Decisions

### Phase 1 (my defaults, small bug fixes)
- **TurnBar z-order:** Move `_turn_bar` before `%Results` in `BattleScreen._ready()` (`move_child(_turn_bar, _results.get_index())`) so the results modal and dim backdrop always render above it.
- **Exit leak (`AudioStreamPlaybackOggVorbis` / `OggPacketSequence`):** In `scripts/autoload/sfx.gd`, `silent` only checked `DisplayServer.get_name() == "headless"`, so rendered runs using `--audio-driver Dummy` (such as `playtest.py visual`) still called `AudioStreamPlayer.play()`, whose Ogg playbacks are never drained by Godot's Dummy audio driver and leak on exit. Fix: treat `AudioServer.get_driver_name() == "Dummy"` as silent too (still preloading `.ogg` streams to catch broken paths) and stop/clear players in `Sfx._exit_tree()`.

### Phase 2 (settled with the user, 2026-11-29)
- **Family synergy vs. 4-Boss Legendary soup:** Buffed 2-member and 4-member bonuses across all 8 families (`data/families/*.tres`), tuning Veil Clan / Crown Academy / Iron Oath / Verdant Pact carefully so all 30 stage reference bands remain in target while cohesive archetype teams are significantly stronger.
- **Economy (XP Potions vs. Gold):** Rebalanced `data/balance.tres` leveling costs (`level_potions_base` 1→2, `level_potions_step` 7→5, `level_gold` kept at 45) so XP potions tighten alongside Gold instead of accumulating a 55%+ surplus.
- **Summoning banner dilution:** Added selectable Family Focus (`focus_family` in `PlayerSave`, `focus_weight = 2.0` in `BannerData`, weighted troop roll in `Summon`, and Focus dropdown in `scenes/summon/summon.gd`) giving 2× relative weight to one chosen family within the rolled rarity.
- **Gear buildcrafting & Chapter 3 growth:** Added `GearSetData` (`scripts/resources/gear_set_data.gd`) and 4 role-leaning 2pc/3pc sets (`data/gear_sets/`: Ironbound T1, Crimson Edge T2, Aegis Ward T3, Astral Sovereign T4), keeping baseline T1–T4 flat stats intact. Retuned campaign stage levels across Chapters 1–3 (`1-4`: 11; Chapter 2 up to Lv64; Chapter 3 up to Lv87; `FINAL_LEVELS = [30, 64, 87]` in `content_test.gd`) so pacing stays cleanly in band (`3.84`, `3.28`, `3.11`, all bosses ≥ normal, 0 stalls) alongside the new Gear Set power (Option 1, user-approved).

### Phase 3 (my defaults for UX/QoL implementation, 2026-11-30)
- **Stages screen:** Added Chapter tabs (`Chapter N (cleared/total)`) defaulting to the chapter containing the current frontier stage (plus auto-scroll to the frontier row); added a `Preview` button per stage opening a scrollable modal with Omen text, Enemy Formation by slot (element/role/family, Elite affix text, Skill 1/2 & Passive descriptions), Drops & Rewards (first-clear + repeat drop table with gear names/sets/stats), and a direct `Fight` action; updated the Repeat results popup to group and name dropped gear pieces (e.g., `Ironbound Blade ×2`).
- **Post-battle flow & results:** Structured the battle results panel into two side-by-side cards (**Combat Report** vs. **Rewards** with currency chips, First Clear, Boss unlock, Boss shards, and named Gear chips) and added direct `Next Stage` (when next stage exists & is unlocked), `Retry`, `Troops`, and `Team` buttons alongside `Continue`.
- **Battle readability:** Upgraded TurnBar chips with mini portraits (falling back to element-tinted monograms), corner element icons, gold active highlight with scale-up, and dimmed acted/dead states; added `S1` / `S2` cooldown pips on `TroopCard` in battle mode tracked live during playback; added a visible Omen banner below TurnBar and active ally/enemy family synergy text in the bottom HUD without requiring hover.
- **Troops & Team QoL:** Added `Upgrades.level_up_preview()` / `Upgrades.level_up_many()` and `×5` / `Max` buttons on `Troops`; added `MenuButton` sort (`Rarity`/`Level`/`Name`) and filter (`Family`/`Element`/`Role` + `Reset`) controls, active-team slot badges (`FRONT`/`MID A`/`MID B`/`BACK`) on `TroopCard`, and detail scroll persistence across upgrades on the same troop; added 3 persistent Team Presets (`PlayerSave.team_presets`, backward-compatible JSON) with Save/Load buttons on `Team`.

## Changes
- **Phase 1 (done):**
  - `scenes/battle/battle.gd`: place `_turn_bar` before `_results`.
  - `scripts/autoload/sfx.gd`: include Dummy audio driver in `silent`, and stop/clear pooled players in `_exit_tree()`.
  - `tests/scenes/battle_screen_test.gd`: assert `TurnBar` stays below `%Results` in sibling order.
- **Phase 2 (done):**
  - `data/families/*.tres`: kept 2pc bonuses at stage-tuned baselines and buffed 4pc archetype bonuses across all player-facing families (`Hollowborn`, `Crown Academy`, `Iron Oath`, `Ash Choir`, `Gale Riders`, `Tide Syndicate`, `Verdant Pact`).
  - `data/balance.tres`: updated `level_potions_step` (7→5) to tighten mid/late XP potion spend without over-grinding Chapter 1.
  - `scripts/resources/banner_data.gd`, `scripts/meta/player_save.gd`, `scripts/autoload/game_state.gd`, `scripts/meta/summon.gd`, `scenes/summon/summon.gd`: added Banner Family Focus (2× rate-up for 1 chosen family, persisted in save).
  - `scripts/resources/gear_set_data.gd` (new), `scripts/resources/gear_data.gd`, `data/gear_sets/*.tres` (4 new), `data/gear/*.tres` (12 linked to sets), `scripts/meta/leveling.gd`, `scenes/ui/screen.gd`, `scenes/troops/troops.gd`, `scenes/index/index.gd`: added 2pc/3pc Gear Set bonuses and UI display.
  - `data/stages/stage_04.tres`, `stage_2_01..2_10.tres`, `stage_3_01..3_10.tres`, `tests/content/content_test.gd`: retuned campaign stage levels (`FINAL_LEVELS = [30, 64, 87]`) to absorb Gear Set power cleanly.
  - `tests/battle/family_bonus_test.gd`, `tests/meta/upgrades_test.gd`, `tests/meta/summon_test.gd`, `tests/meta/leveling_test.gd`: updated and added tests for 4pc family bonuses, potion costs, Family Focus rate-up, and 2pc/3pc gear set bonuses.
  - **Tooling:** moved `tune.py`/`tune_run.gd` and `sim.py`/`sim_run.gd` into `tools/stage_tuning&creation/`, added `find_ref.py`/`find_ref_run.gd`, `scaffold_stage.py`, and `README.md`, and updated references in `AGENTS.md`, `README.md`, `tools/README.md`, and `loop.md`.
  - **Verification (Phases 1 & 2):** `python tools/verify.py` passes (`237/237` tests, `gdlint`, `gdformat`, `refs`, `content`, `smoke` in 171 s); `python "tools/stage_tuning&creation/tune.py" pacing` passes (`chapter_1`: 3.84, `chapter_2`: 3.28, `chapter_3`: 3.11; all bosses ≥ normal, 0 stalls); Dummy audio exit leak probe exits with 0 ObjectDB/resource leaks.
- **Phase 3 (done):**
  - `scenes/stages/stages.gd`: Chapter tabs + frontier auto-scroll, `Preview` modal (formation/affixes/skills/omen/drops), and Repeat popup named gear drops.
  - `scenes/battle/battle.gd`, `scenes/battle/troop_card.gd`: structured Combat Report vs. Rewards results panel, `Next Stage` / `Retry` / `Troops` / `Team` post-battle buttons, upgraded TurnBar (mini portraits, element badges, active highlight, dimmed acted/dead states), live `S1`/`S2` cooldown pips, and visible Omen banner + ally/enemy family synergy HUD.
  - `scripts/meta/upgrades.gd`, `scripts/meta/player_save.gd`, `scenes/troops/troops.gd`, `scenes/team/team.gd`: multi-level (`×5` / `Max`), roster sort/filter bar, active-team slot badges, detail scroll persistence, and 3 persistent Team Presets.
  - `tests/meta/upgrades_test.gd`, `tests/meta/player_save_test.gd`, `tests/scenes/battle_screen_test.gd`, `tests/scenes/phase3_ux_test.gd`: added tests covering multi-level, team presets round-trip & UI, Stages tabs/preview/repeat gear names, Troops filters/team badge, Battle readability HUD, and structured Victory rewards/navigation.
  - **Verification (Phase 3):** `python tools/verify.py` passes (`244/244` tests, `gdlint`, `gdformat`, `refs`, `content`, `smoke` in 236 s).
