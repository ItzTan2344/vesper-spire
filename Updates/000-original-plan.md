# Random troops fighting game project: Plan

> **Retired on 2026-11-20. Frozen: do not edit.** This is the original plan and v1 spec (M1–M9, all approved). It is still the baseline for the game's design. Later changes are tracked in `Updates/`, and a newer update overrides anything here. See `Updates/README.md`.

Status at retirement: **M1–M9 approved.** Decisions come from a design interview held on 2026-11-20.

## 1. Vision

A 2D, single-player PC game for the user's own learning and play. It takes inspiration from:
- **Anime Card Clash**: summoning, troop abilities, upgrade grind
- **Epic Seven**: team battles and formation
- **Pokémon**: elements and counterplay

The loop is **grind → summon and upgrade → build a team of 4 → watch the auto battle → grind more**.
All characters, families and names are original. Archetypes can nod to familiar tropes but must never copy a specific series.

## 2. Fixed decisions

| Area | Decision |
|---|---|
| Engine | Godot **4.7.2 stable, standard build (GDScript)** at `D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. Use `Godot_v4.7.2-stable_win64_console.exe`, next to it, for headless and CLI runs. |
| Dimension / platform | 2D, PC only (Windows). No mobile. |
| Players | Single-player vs bots. LAN is a possible later feature, not in v1. |
| Money | No real money. All currencies are earned in game. |
| Data | Godot custom `Resource` classes saved as `.tres` text files. |
| Art | Placeholder cards (color + element icon + stats) until the game is fun. Art is linked from data only, so swapping it never touches code. |
| Save | One local autosave slot (`user://save.json` or `.tres`). |
| Project settings (M1 defaults, open to change) | Project name "Random Troops". **GL Compatibility** renderer, which is light and fine for placeholder 2D. Window 1280×720. Tool versions pinned: gdUnit4 6.2.3, gdtoolkit 4.5, godot-mcp 0.1.1, GodotPrompter 1.17.0. |

## 3. Game systems (v1 spec)

### 3.1 Troops
- **Stats (8):** HP, ATK, DEF, SPD, Crit Rate, Crit Damage, Effectiveness (chance to land a status effect), Resistance (chance to resist one).
- **Element:** one of Fire, Nature, Water, Light, Dark.
- **Family:** one of the families in §3.2.
- **Rarity:** Common, Rare, Epic or Legendary. Rarity sets **base stats and skill strength only**.
- **Kit:** Skill 1, Skill 2, Basic Attack and **1 Passive**. Most synergy lives in the passive.
- **Stars:** every troop starts at **0★**, whatever its rarity, and the max is **6★**. Keep the max in config so it can be raised.
  - Duplicates needed for each star (0→1 … 5→6): **1, 1, 1, 2, 2, 3**, which is 10 in total.
  - A **universal shard** can replace one duplicate.
  - Each star raises the level cap by 10: **0★ = Lv10 … 6★ = Lv70**.
  - Duplicates pulled after 6★ convert to Crystals.
- **Level:** costs XP potions and Gold.
- **Skill upgrades:** cost Gold. Each skill has a few levels that raise its multiplier or effect values.

### 3.2 Families and synergy
v1 families:

| Family | Archetype nod | Team bonus at 2 / 4 members |
|---|---|---|
| **Hollowborn** | cursed half-monsters (ghoul-ish) | 2: +10% ATK · 4: lifesteal |
| **Veil Clan** | shadow ninja with sealing arts | 2: +10% ATK · 4: extra SPD and dodge |
| **Crown Academy** | elite mage students | 2: +10% ATK · 4: shorter skill cooldowns |

The 2-member bonus values are placeholders that get tuned in balancing. Each family has 5 troops: 4 summonable and 1 boss-only. That's 15 troops in v1.
Families mix elements, so team building trades element counters against family bonuses.

**Archetype naming rule (user, 2026-11-20; details my defaults):** like Yu-Gi-Oh archetypes, every troop's name carries its family's archetype word.
- Each family has a one-word `name_tag` in its `FamilyData` (Hollowborn → "Hollowborn", Veil Clan → "Veil", Crown Academy → "Crown").
- A troop's name is `<tag> <1–2 words>`: the tag comes first, and the whole name is **at most 3 words**. Avoid hyphens, which hide a word.
- New families must define a tag, and new troops follow the rule. `tests/content/content_test.gd` enforces it.
- Effects still check family **ids**, not name text. Troop ids and file names didn't change, so existing saves keep working.

| Old name | New name |
|---|---|
| Cinder Ghoul / Rotroot Stalker / Drowned Maw / Matron Vesk / The Pale Saint | Hollowborn Cinder Ghoul / Hollowborn Rotroot Stalker / Hollowborn Drowned Maw / Hollowborn Matron Vesk / Hollowborn Pale Saint |
| Mist Initiate / Shade Courier / Ember Seal-Weaver / Ihara, Lantern Sage / Thornveil Matriarch | Veil Mist Initiate / Veil Shade Courier / Veil Ember Sealweaver / Veil Sage Ihara / Veil Thorn Matriarch |
| Greenbook Freshman / Prefect Lumen / Hexwright Corvin / Solenne, Headmaster's Heir / Dean Marrowtide | Crown Greenbook Freshman / Crown Prefect Lumen / Crown Hexwright Corvin / Crown Heir Solenne / Crown Dean Marrowtide |

Older sections below still use the short names (for example "Cinder Ghoul" means Hollowborn Cinder Ghoul).

**Yu-Gi-Oh-style synergy:** effects can carry **conditions** and **triggers** that check families.
- Condition examples: "+30% damage if another Veil Clan ally is alive", "heal doubled on Hollowborn allies".
- v1 triggers: `battle_start`, `turn_start` (my turn), `ally_death`, `on_kill`, `on_hit` (I'm hit), `family_ally_skill` (an ally of family X uses a skill).
- The trigger and condition lists are **extensible enums**. Adding one means adding a handler, not rewriting anything.

### 3.3 Elements

| Matchup | Damage |
|---|---|
| Advantage: Fire > Nature > Water > Fire | ×1.5 |
| Disadvantage (the reverse of the above) | ×0.8 |
| Light ↔ Dark (each beats the other) | ×1.5 |
| Neutral | ×1.0 |

Each element is tied to status effects, for example Fire → burn and Water → freeze. The exact list is decided when the troops are designed. Elements are data, so more can be added later.

### 3.4 Combat (fully automatic)
- **Rounds:** at the start of each round, sort living troops by SPD, highest first. Ties are broken by coin flip using the battle's seeded RNG. Each troop acts once per round. Re-sort every round so SPD buffs and debuffs matter.
- **Rotation:** on its turn a troop uses Skill 1 if it's ready, otherwise Skill 2 if it's ready, otherwise its Basic Attack. Both skills start ready. A troop's cooldowns count down by 1 at the **end of its own turn**.
- **Formation:** each side has 4 slots: **Front, Middle A, Middle B, Back**.
- **Default targeting (strict):** single-target attacks hit the frontmost living enemy. If Front is dead, pick a Middle by coin flip. If both Middles are dead, hit Back. Skills that name their own targets override this. Target types: one enemy (default rule), all enemies, N random enemies, a specific slot or row, lowest-HP enemy, self, one ally (lowest HP for heals), all allies.
- **Damage:** `ATK × skill_mult × element_mult × crit_mult × DEF_factor`, where `DEF_factor = K / (K + DEF)` and `K = 1000`.
  - All constants live in **one balance file**.
  - Build the formula as a pipeline of modifiers so new terms can be added later.
- **End:** the battle ends when one side is wiped out. If it reaches **20 rounds**, the attacker (the player) loses.
- **Player controls during battle:** speed 1x / 2x / 3x, and Retreat. Nothing else.

**Combat details settled in M2 (defaults, open to change):**
- **Cooldown N** = usable every N of the troop's own turns. The value is set to N on use and ticks down at the end of that same turn.
- **Default targeting** in general form: pick a random living unit from the frontmost occupied row (Front = row 0, both Middles = row 1, Back = row 2). This matches the strict rule above.
- **Row targeting** covers "a specific slot or row". Middle A and Middle B can't be targeted separately. If the named row is empty, the skill falls back to the default rule.
- **N random enemies** are distinct. If fewer than N are alive, it hits all of them.
- **Lowest-HP targeting** (enemy or ally) compares HP percentage. Ties go to the earlier slot.
- **Crit:** each hit rolls against Crit Rate. A crit multiplies damage by Crit Damage (1.5 = +50%).
- **Damage** is rounded to the nearest whole number, with a minimum of `min_damage` (1) from the balance file.
- **Ids:** elements, families and rarities are `StringName` ids (`&"fire"`) for now. The element chart in `data/balance.tres` lists only non-neutral pairs.
- **Stats:** the sim uses each troop's base stats for now. Level, stars, gear and skill levels start feeding in from M6.

### 3.5 Gear
- Three slots: **weapon, armor, charm**. Keep the slot list in data so more can be added later.
- Every piece has **fixed stats**: no random substats, no enhancing, no rerolling, and no set bonuses in v1.
- Pieces drop from stages and bosses, and can be equipped and unequipped freely.

### 3.6 Economy

| Resource | Source | Use |
|---|---|---|
| Gold | stages | leveling, skill upgrades |
| Crystals | stages, first clears, duplicates after 6★ | summoning |
| XP potions | stages | leveling |
| Troop shards (per boss) | boss replays | 50 shards = 1 duplicate of that boss troop |
| Universal shards | boss replays | stands in for any duplicate |

There's no energy or stamina system.

### 3.7 Summoning
- One banner in v1. Rates: **Common 60% / Rare 30% / Epic 9% / Legendary 1%**.
- **Pity:** a guaranteed Legendary by the 50th summon. The counter resets when a Legendary is pulled.
- Players can pull ×1 or ×10.
- More rarities may come later, so keep rarity as data and don't hard-code four tiers.

### 3.8 Stages and progression
- One chapter of about 10 stages, with bosses every few stages (about 3 in total).
- **First clear** of a boss stage gives that boss's troop.
- **Cleared stages** get a **Repeat** button with ×5 / ×10 / until-stopped. It stops early if the team loses.
- **New player:** 3 Common starter troops (one per family) and Crystals for 10 summons. Stage 1 is tuned to be easy with the starters.

### 3.9 Screens
- **Hub:** the main menu that links to everything else.
- **Summon:** the banner and pull results.
- **Troops:** collection, details, level up, star up, skill upgrades and gear.
- **Team:** pick 4 troops and place them in Front / Mid / Mid / Back.
- **Stages:** the chapter list.
- **Battle**
- **Results**
- **Settings:** volume and default battle speed.

## 4. Architecture

Key rule: **battle logic is pure GDScript with no nodes.**
- `BattleSim` (a `RefCounted`) takes two teams and a seed. It runs the whole fight and returns an **event log**: turn started, skill used, damage, status, death, end.
- The battle screen only **plays the log back** with animations.

What this buys:
- Unit tests run headless and can repeat the exact same fight.
- Repeat farming can run fights instantly without animation.
- Balancing can simulate thousands of fights.
- LAN later is easier, because both sides run the same seed.

```
res://
  data/             # .tres content: troops/, skills/, gear/, stages/, families/, banners/, balance.tres
  scripts/
    resources/      # Resource class definitions (TroopData, SkillData, EffectData, ...)
    battle/         # BattleSim, targeting, damage pipeline, effects/triggers (no Node code)
    meta/           # summon, upgrades, economy, save (no Node code where possible)
    autoload/       # GameState (player save, currencies), Balance (constants)
  scenes/           # hub, summon, troops, team, stages, battle, results, ui components
  assets/           # placeholder art, Kenney packs, sfx
  tests/            # gdUnit4 tests
```

**Resource classes (first draft):**

| Class | Fields |
|---|---|
| `TroopData` | id, name, family, element, rarity, base_stats, growth, skill_1, skill_2, basic, passive, art |
| `SkillData` | id, name, cooldown, target_type, effects: Array[EffectData], levels |
| `EffectData` | type (damage / heal / buff / debuff / status …), values, condition (optional), trigger (passives) |
| `FamilyData` | id, name, bonuses by member count |
| `GearData` | id, slot, fixed stats |
| `StageData` | id, enemy team + formation, drops, is_boss, boss_troop |
| `BannerData` | rates by rarity, pity, pool |
| `Balance` | element chart, multipliers, K, round cap, star costs, level caps, pity, conversion rates |

Player-owned state lives in `GameState`: troops owned (level, stars, skill levels, gear), inventory, currencies, cleared stages, team and formation, pity counter.

## 5. Milestones

The user approves each milestone before the next one starts. Every milestone ends with its tests green and `gdlint` clean.

### M1: Setup
- Create the Godot 4.7.2 project in this folder.
- Install the tooling:
  - [Coding-Solo/godot-mcp](https://github.com/Coding-Solo/godot-mcp) (MCP server: run the game, read errors)
  - [jame581/GodotPrompter](https://github.com/jame581/GodotPrompter) (Claude Code skills)
  - [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) (tests)
  - [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) (`gdlint` / `gdformat`)
- Create the folder layout from §4.

**Done when:** the empty project opens, one sample test passes headless, and lint runs.

### M2: Battle core (no UI)
- Resource classes, `BattleSim`, round order and ties, skill rotation and cooldowns, strict targeting, the damage pipeline, the element chart, the 20-round cap and the event log.
- Test troops are defined in code or test data.

**Done when:** tests cover turn order, ties with a fixed seed, rotation, targeting fallback, element multipliers, crit and the round cap.

### M3: Battle screen
- Placeholder cards in formation, playback of the event log (attack movement, damage numbers, death), speed 1x/2x/3x, Retreat and a results popup.

**Done when:** a hard-coded 4v4 fight plays visibly from start to end.

**Built in M3 (temporary choices, open to change):**
- ~~The demo 4v4 uses 8 placeholder troops in `data/demo/`.~~ Since M5 it uses 8 real roster troops at Lv1, and `data/demo/` is deleted.
- ~~`scenes/battle/battle.tscn` is the main scene until the Hub exists (M6).~~ Since M6 the Hub is the main scene. It takes `attackers` and `defenders` as exported troop arrays, so the Stages screen can pass teams in later.
- Speed buttons set `Engine.time_scale`, which is reset to 1 when the battle screen closes.
- Retreat stops playback and counts as a loss. The results popup's "Play again" button is a stand-in until the Results screen in M6.
- Element card colors live in `troop_card.gd`. They're presentation, not balance.

### M4: Synergy and status
- Passives, conditions, the triggers from §3.2, family bonuses at 2 and 4 members, status effects with Effectiveness and Resistance, and lifesteal, dodge and cooldown-reduction hooks.

**Done when:** tests prove each trigger fires and each family bonus applies.

**M4 decisions (user, 2026-11-20):**

| Decision | Choice |
|---|---|
| Status mechanics | **Burn** (damage at the start of the burned troop's turn, = caster ATK × multiplier taken when applied, ignores DEF), **Stun** (skip the turn; Freeze reuses it), **ATK / DEF / SPD up and down**. M5 ties them to elements. |
| Landing a status | Chance = effect's base chance + caster Effectiveness − target Resistance, clamped 0–100%. Only effects on enemies roll; effects on allies always land. |
| Durations | Count the affected troop's own turns and tick at the end of each (same as cooldowns, so a self-buff needs duration ≥ 2 to cover the next turn). Re-applying a status refreshes its duration and value; nothing stacks. |
| Family bonus stacking | The 4-member bonus adds on top of the 2-member bonus. |
| Family bonus scope | Only troops of that family get it. Members are counted at battle start. |
| 4-member bonuses (placeholders in `data/families/`, tuned in M7) | Hollowborn: 20% lifesteal. Veil Clan: +15 SPD and 15% dodge. Crown Academy: skill cooldowns −1 (minimum 1). |
| Heals | Caster ATK × multiplier, capped at max HP. |
| Dodge | Each hit rolls on its own (AoE included). A dodged hit deals no damage, applies none of its statuses and doesn't count as "I'm hit". |
| Passive chains | Damage, kills and deaths caused by a passive never fire further triggers. |
| `family_ally_skill` | Fires when *another* ally uses Skill 1 or Skill 2. The passive's trigger condition picks the family. |

**M4 assumptions (open to change):**
- **Stat modifiers add up:** ATK = base × (1 + family ATK% + ATK up − ATK down). DEF works the same way. SPD = (base + family SPD) × (1 + SPD up − SPD down).
- **Lifesteal** heals that share of the HP actually removed by the troop's hits, passive hits included. Burn doesn't count.
- **Stunned turn:** status durations tick, but cooldowns don't, and `turn_start` passives don't fire.
- **Trigger timing:** `battle_start` and `turn_start` passives resolve at once. `on_hit`, `on_kill`, `ally_death` and `family_ally_skill` queue up and resolve after the current action finishes. Owners that died in the meantime are skipped.
- **Triggers:** `on_hit` fires on non-dodged enemy hits only. A Burn death fires `ally_death` but not `on_kill`.
- **Conditions:** `ally_family_alive` (another living ally of family X), `target_family`, `source_family` (the unit that set off the trigger). An effect can have a gating condition, and separately a bonus condition with a multiplier ("+30% damage if…").
- **New target type:** `trigger_source` (for example, counterattack whoever hit me).

### M5: Content
- 15 troops (5 per family, including 3 bosses), their skills and passives, about 10 stages and gear pieces, all as `.tres` data.

**Done when:** every stage can be beaten with a reasonable team, checked by a simulation script.

**M5 decisions (user, 2026-11-20):**

| Decision | Choice |
|---|---|
| Difficulty scaling | Stage enemies are listed as (troop, level). M5 adds a pure level→stats function: stat = base × (1 + growth × (level − 1)), with `growth` in `balance.tres`. M6 reuses it for player troops. |
| Rarities | Each family has 1 Common, 1 Rare, 1 Epic and 1 Legendary summonable, plus a boss with Legendary-tier stats. The 3 Commons are the starters. |
| Element statuses | Reuse the M4 statuses: Fire→Burn, Water→Freeze (Stun), Nature→DEF down and heals, Light→ATK/DEF up on allies, Dark→ATK down and SPD down. |
| "Beatable" check | Each stage has a fixed reference team (no Legendaries, at the stage's expected player level). It must win ≥80% of 100 seeds. Runs as a gdUnit test. |
| Level curve | Chapter 1 runs Lv1 → about Lv30, so players need a couple of star-ups to finish it. |
| Gear | 9 pieces: 3 tiers × 3 slots. Low tier from early stages, mid from mid stages, high from bosses. |
| Boss stages | 4, 7, 10. |
| Roster | As approved in the M5 draft: 3 families × (C, R, E, L + boss), one troop per element in each family. The 3 Commons are Fire, Water and Nature. |

**Built in M5 (placeholders, tuned in M7):**
- **Leveling:** `Leveling.troop_at(troop, level, balance)` (`scripts/meta/leveling.gd`) returns a copy of the troop with scaled stats, so BattleSim itself is unchanged. Only HP, ATK and DEF scale. `growth` = 0.05 in `balance.tres`.
- **Base stats** = role template × rarity factor (C ×1.0, R ×1.1, E ×1.2, L and bosses ×1.35), applied to HP/ATK/DEF and written straight into each troop `.tres`. Roles: tank, bruiser, striker, caster, support.
- **Status numbers:** Burn ticks for 0.3 × caster ATK over 2 turns. Freeze = Stun for 1 turn. Stat buffs and debuffs last 2–3 turns.
- **New resources:** `GearData` (slot, tier, flat `StatBlock`), `StageData` (one `level` for all enemies, slot-indexed `enemies`, rewards, `reference_team`), `ChapterData` (ordered stages). The basic attack is shared: `data/skills/strike.tres`.
- **Rewards** are stored on each stage but unused until M6: gold 100 + 40 × level, 5 Crystals, 50 first-clear Crystals (150 for bosses), 1 + level/3 XP potions, gear drops, and on bosses 5 troop shards and 1 universal shard.
- **Beatable check:** `tests/content/stage_balance_test.gd`. With reference teams at stage level, stages won 99–100% after M5. M7 retuned them (see Built in M7 (balance)).

### M6: Meta
- `GameState` and saving, the Summon screen with pity, the Troops screen (level, stars, universal shards, skills, gear), the Team screen with formation, the Stages screen with Repeat, the Hub, the new-player start and Settings.

**Done when:** a full loop works: start → summon → build team → clear stages → upgrade → beat boss → get boss troop → save, quit and reload.

**M6 decisions (user, 2026-11-20):**

| Decision | Choice |
|---|---|
| Leveling | Direct cost: each level-up costs XP potions + Gold, both rising with level. No XP bar. |
| Skill upgrades | Lv1 → 5. Each level adds +10% to that skill's damage and heal multipliers. Status chance and duration don't change. |
| Gear copies | Each drop is its own copy in the inventory. The first clear always drops the stage's gear, repeat clears 25% of the time. Each copy is worn by one troop at a time. |
| Repeat | Instant headless sims with a live counter and a rewards summary. Stops early on a loss. |
| Star-up | A Star up button spends that troop's duplicates first, then universal shards for the gap. A confirm shows the exact cost. |
| Boss shards | Every 50 shards of a boss convert to one duplicate automatically when earned. |
| UI style | Plain container-based screens with one shared Theme. Battle cards are reused. |
| Dev cheats | Debug-only panel in Settings (+Crystals, +Gold, +potions, unlock all stages). Hidden in exported builds. |

**M6 assumptions (placeholders in data, open to change):**
- **Costs:** a summon costs 100 Crystals (×10 = 1000, no discount). Level L→L+1 costs 1 + L/10 potions and 50 × L Gold. Skill level S→S+1 costs 200 × S Gold. A duplicate pulled after 6★ gives 50 Crystals.
- **New player:** the 3 Commons at Lv1 0★, 1000 Crystals (10 summons), 500 Gold, 5 potions. The starting team is Cinder Ghoul (Front), Mist Initiate (Middle) and Greenbook Freshman (Back).
- **Banner pool:** the 12 summonable troops. Bosses are excluded. A new troop arrives at Lv1 0★; a troop you already own counts as a duplicate.
- **Stages:** unlock in order, and stage N needs N−1 cleared. First-clear Crystals and the boss troop are given once. A boss troop you already own counts as a duplicate. A loss gives nothing. Opening a stage plays the animated battle; Repeat runs instantly.
- **Player troops in battle:** level scaling, then flat gear stats, then skill levels. All three are baked into a troop copy (the M5 `Leveling` approach), so BattleSim stays unchanged.
- **Team:** 1–4 different troops, placed in Front / Middle A / Middle B / Back.
- **Save:** JSON at `user://save.json` with a version number. Autosaves after every change. Settings (volume, default battle speed) are saved in the same file.
- **Navigation:** a `GameState` autoload holds the save. Screens swap with `change_scene_to_file`. A top bar on every screen shows currencies.

**Built in M6:**
- **Pure meta layer** (`scripts/meta/`, no nodes): `PlayerSave` (data + JSON), `Catalog` (content by id), `Upgrades` (troops, levels, stars, skills, gear), `Summon` (rates + pity), `StageFlow` (unlocks, building the player's team, rewards, headless sims) and `Leveling.build` (level → gear → skill levels on a troop copy). Meta numbers are in `balance.tres` and the banner is in `data/banners/standard.tres`.
- **Skill levels** apply to Skill 1 and Skill 2 only. Basic attacks and passives don't level.
- **`GameState` autoload** (`scripts/autoload/game_state.gd`) only holds state and does file I/O. A corrupt save is renamed to `save.json.bak` before a new game starts.
- **Screens** (`scenes/hub`, `summon`, `troops`, `team`, `stages`, `settings`) all extend `Screen` (`scenes/ui/screen.gd`), which builds the top bar and refreshes on `GameState.changed`. Layouts are built from containers in code because almost everything on them is a list from the save. The shared theme is `scenes/ui/theme.tres`, set project-wide.
- **Battle screen:** opened from Stages, it fights with the player's team, applies rewards when the battle ends (Retreat = loss), and shows them in the results popup. "Continue" goes back to Stages. Opened directly, it still plays the demo fight.
- **Repeat** runs one headless battle per frame and saves after each win.
- **Cheat "Unlock all stages"** marks stages cleared, which skips their first-clear rewards (boss troops included).
- **Tests:** `tests/meta/` (save round trip, upgrades, summon, stage flow, and `full_loop_test.gd` for the "done when" loop) and `tests/scenes/meta_screens_test.gd`. Screen tests point `GameState` at a test save file.

### M7: Feel and balance
- VFX ([Juicee](https://github.com/Kelpekk/Juicee) and/or [GODOT-VFX-LIBRARY](https://github.com/haowg/GODOT-VFX-LIBRARY)), sound effects (Kenney CC0 packs, jsfxr or ChipTone), hit-stop and screen shake.
- A balance pass using bulk simulations.

**M7 decisions (user, 2026-11-20):**

| Decision | Choice |
|---|---|
| Effects source | My own screen shake and hit-stop (no plugin), plus a few element hit particles from GODOT-VFX-LIBRARY (MIT, credited), checked on GL Compatibility. Juicee isn't used. |
| Music | Not in M7. Sound effects only. |
| Intensity | Subtle: light shake on crits and deaths, about 60 ms of hit-stop on crits only. A "Reduce effects" switch in Settings turns shake and hit-stop off. |
| Sound source | Kenney CC0 packs (Impact, Interface, RPG audio), about 15 sounds, listed in `CREDITS.md`. |
| Difficulty target | Reference team (no Legendaries, at the stage level): normal stages win 70–85%, boss stages 50–65%. Tests check both a floor and a ceiling. |
| Tuning knobs | Enemy lineups, stage levels and global numbers (growth, rarity factors, family bonuses). Troop kits stay as approved. |
| Pacing | A fresh account needs about 3–8 repeat clears on average before it can win the next stage, with bosses needing the most. Checked by a sim that plays Chapter 1 from a new save. |

**M7 assumptions (open to change):**
- **Sounds:** hit, crit, heal, status landed, resist/miss, death, skill cast, UI click, level-up/star-up, summon reveal (with a special one for Legendaries), victory and defeat.
- **Audio buses:** an `SFX` bus under `Master`. The existing volume slider stays on `Master`.
- **Hit-stop** pauses the battle playback, not `Engine.time_scale` (which the speed buttons use). "Reduce effects" is saved with the other settings. Particles stay on even when it's set.
- **Assets** go in `res://assets/sfx/` and `res://assets/vfx/`.

**Built in M7 (feel):**
- **Sound:** a `Sfx` autoload with 8 pooled `AudioStreamPlayer`s on the `SFX` bus (`default_bus_layout.tres`). `Sfx.play(&"name")` plays `res://assets/sfx/name.ogg`, with a little pitch variation on repeated battle sounds. Every `BaseButton` gets the click sound through `SceneTree.node_added`, so no screen needs wiring. 14 sounds from the Kenney Interface and RPG Audio packs. The Impact pack wasn't downloadable as a direct file; RPG Audio covers the hit sounds. Sounds were picked by file name, so they still need a listening pass.
- **Particles:** 4 `CPUParticles2D` scenes adapted from GODOT-VFX-LIBRARY (hit, crit, heal, death burst). They use built-in materials only, so they work on GL Compatibility. The battle spawns one per event and frees it on `finished`.
- **Shake:** a short tween of the arena's position (6 px on crits, 4 px on deaths).
- **Hit-stop:** a crit sets the arena's `process_mode` to disabled for 60 ms, which freezes its tweens, particles and floating text. Playback waits the same time. Battle speed scales it.
- **Reduce effects:** `PlayerSave.reduce_effects` (old saves default to off), a switch in Settings. It turns off shake and hit-stop only.
- **Known quirk:** quitting on the same frame a sound plays can print "ObjectDB instances leaked at exit". The audio thread frees playbacks asynchronously. It has no gameplay effect and only shows in the console. Stopping the players in `_exit_tree` didn't reliably fix it. Accepted as is (2026-11-20, left to my judgement); a custom quit flow that waits a frame would fix it if it ever matters.
- **Tests:** `tests/scenes/feel_test.gd` (hit-stop and the switch; every `Sfx.play` name has a file), plus the save round trip and the Settings switch.

**Built in M7 (balance)** (the balance pass was delegated to GPT-6.2-Sol and reviewed):
- **Changed:** only stage data, meaning enemy lineups (every stage), stage levels and five reference teams. Troop kits and `balance.tres` are untouched.

  | Stage | Level | Enemies | Reference wins (200 seeds) | Mean repeats before first clear |
  |---|---|---|---|---|
  | 1 | 1 | 3 | 77% | 0 |
  | 2 | 6 | 4 | 71% | 6.25 |
  | 3 | 8 | 4 | 83% | 5.58 |
  | 4 Boss | 10 | 4 | 53.5% | 6.25 |
  | 5 | 17 | 3 | 76% | 5.54 |
  | 6 | 18 | 4 | 72% | 3.21 |
  | 7 Boss | 23 | 3 | 55.5% | 6.50 |
  | 8 | 28 | 3 | 80% | 4.67 |
  | 9 | 29 | 4 | 72.5% | 3.71 |
  | 10 Boss | 30 | 4 | 54.5% | 7.17 |

- **Reference team swaps:** stage 4 Shade Courier → Prefect Lumen; stage 5 Rotroot Stalker → Ember Seal-Weaver; stage 6 Greenbook Freshman → Mist Initiate; stage 7 Ember Seal-Weaver → Cinder Ghoul; stage 10 Prefect Lumen and Greenbook Freshman → Hexwright Corvin and Shade Courier. Still no Legendaries, which the test now checks.
- **Pacing:** 24 fresh accounts averaged 5.43 repeats per stage (bosses 6.64, normal 4.83). A second cohort averaged 4.97 with no stalls.
- **Pacing policy** (`tests/content/pacing_test.gd`): summon whenever affordable; field the four highest-rarity troops, toughest in front; spend on stars, levels, one skill upgrade per skill and the best gear; after a loss, farm the last cleared stage (back one stage after 12 failed replays); retry the next stage after each farm win.
- **Tests:** `stage_balance_test.gd` uses 200 seeds and checks both a floor and a ceiling (70–85% normal, 50–65% bosses).
- **Accepted as is (2026-11-20, left to my judgement by the user):** the targets are averages and those are met, and per-stage variety is fine. Stage 2 takes as many repeats as boss 4. Stages 6 and 9 can dip under 3 repeats. Stages 2 and 4 have some round-cap losses (13 and 20 of 200).
- **Side effect (kept by user decision, 2026-11-20):** fresh starters lose stage 1 about a quarter of the time, by the 70–85% target. Sounds also stay as picked unless a listening pass changes them. The Repeat screen test overlevels them so it can't flake.

### M8: Code review and bug fixing
Set by the user on 2026-11-20. A visual "make it look like a good game" pass comes later as its own milestone.
- Review the whole codebase and fix confirmed bugs, adding a regression test for each one.
- No design, balance or content changes. A fix that would change gameplay is reported instead of made.
- Split across three GPT-6.2-Sol (medium) delegates, at the user's request, by file ownership: (1) battle core and resources, (2) meta, autoloads and content data, (3) scenes and UI. Claude reviews their results.

**Fixed in M8** (each with a regression test; 163 tests pass, lint and format clean):
- **Battle:** lethal hits and Burn ticks log only the HP removed (lifesteal uses that, per M4); a troop with no basic attack no longer crashes and its cooldowns still tick; simultaneous status expiries log in enum order; a troop killed by an earlier battle-start passive no longer fires its own; a turn-start passive that kills the last enemy ends the battle before the skill.
- **Meta:** negative summon counts and skill indexes are rejected; the stage after the last one never reads as unlocked; saves write to a temp file and keep the previous file until the new one is in place; malformed saves and duplicate or unowned team slots are handled on load; old saves without `next_gear_uid` can't overwrite gear; the Sfx pool reuses idle players first and has its own RNG; Reset Save re-applies the default volume.
- **Scenes:** Repeat can't start twice and Stop is checked before each fight; keyboard volume changes apply and save; an empty Troops collection shows an empty state; leaving or replaying a battle cancels the old playback, hit-stop and floating text.

**Kept as is (existing tests expect it; 2026-11-20, my judgement):**
- A duplicate converts to Crystals once the banked duplicates already cover every star up to 6★, not only at 6★.
- A boss gives troop shards on its first clear too, not only on replays.
- The save loader treats content mismatches (unknown troop or gear, level above cap) as corrupt: the file is kept as `.bak` and a new game starts. Revisit if content changes start breaking real saves.
- Burn ticks show as normal damage and status expiry has no cue (part of the later visual pass). Team-slot rules live in `team.gd` and Troops hard-codes the 3 gear slots: they work, so they move only when a slot or team-size change needs it.

### M9: Archetype names and visual design
Set by the user on 2026-11-20: (1) rename every troop by the archetype naming rule (§3.2), (2) design the whole game "to look as good as possible", with creative decisions left to me and no questions asked. Subagents were allowed but not used: parallel Godot runs would fight over the shared `.godot` import cache and the `user://` test saves.

**Art direction: "Moonlit Arcana"** (my decisions, 2026-11-20). A dark-fantasy trading-card look: deep indigo night, gold trim, each element as a saturated glow.
- **Palette** in `scenes/ui/palette.gd` (`Palette`): ink/panel blues, gold accent, good/warn/bad, plus one color per element, rarity and family. Presentation colors live in code. They are not balance numbers.
- **Fonts** (OFL, in `assets/fonts/`): Grenze Bold (variable, weight 700 via `display.tres`) for titles and monograms; Barlow Semi Condensed Medium/SemiBold/Bold/ExtraBold for UI text and numbers.
- **Icons are drawn in code** (`scenes/ui/game_icon.gd`, `GameIcon`): elements, family sigils, currencies, stats, star, lock, check, skull, arrows and cog. Vector shapes stay sharp at any size and need no licence. I picked this over an icon pack (game-icons.net would need CC BY credit; Kenney's style doesn't match).
- **Shaders:** `assets/shaders/backdrop.gdshader` (gradient night sky, fog, stars, vignette, optional perspective floor for battle) and `portrait.gdshader` (element glow, hatching, rings and a moving foil band whose strength scales with rarity).
- **Theme:** one shared `scenes/ui/theme.tres`, generated by `python tools/build_theme.py`. Edit the script, not the .tres. Type variations: `AccentButton` (gold call to action), `TileButton` (hub menu tiles), `ChipPanel` (pills for currencies, rates and tags).
- **Troop cards** (`TroopCard`, built in code; `troop_card.tscn` deleted): portrait-shader art with an element watermark and a monogram (initials of the name after the tag), rarity gems, element badge, family sigil, the tag in small gold capitals over the short name, stars, ATK/DEF/SPD and an HP bar with a lagging chip. The same card is used in battle, Summon, Troops, Team and the hub. Real portraits can replace the monogram later.
- **Battle:** glowing floor platforms under each slot, a bobbing marker on the active troop, round callouts, skill/passive name pills, outlined pop-in damage numbers, and an animated results panel with reward chips. Boss stages tint the sky red.
- **Statuses on cards** (resolves the M8 "later visual pass" item): status badges appear on `STATUS_APPLIED` and go away on `STATUS_EXPIRED`. Burn ticks show orange.
- **Screens:** every menu screen shares the `Screen` header (Back, title, currency chips) and fades in. Hub: big title, your team as cards, a next-battle hint, menu tiles. Summon: banner art panel with rate chips, a pity bar and priced ×1/×10 buttons; pulls reveal one by one and Epic/Legendary cards flash. Troops: card grid + detail panel. Team: a formation board laid out like the battle, plus a family-bonus panel with active/locked marks. Stages: one row per stage with a medal, enemy elements, a boss chip and a status icon. Settings: grouped panels.
- **Dev tool:** `tools/capture.tscn` saves screenshots of every screen: `Godot --path . res://tools/capture.tscn -- <out_dir>`. It uses a throwaway `user://capture.json` save, never the real one.
- **Test change:** the currency header is now chips, so `meta_screens_test.gd` reads `_currency_labels[&"crystals"]` instead of one Label. All 164 tests pass.
- **Not done (ponytail):** no hand-drawn portraits, no particle backgrounds, no custom CheckButton toggle art. Add them when real art is commissioned.

## 6. Built to grow (do not build these now)
More rarities, elements, families, triggers and conditions, gear slots, a higher star cap, damage-formula terms, more banners and chapters, LAN play, real art.
Each one should be **a data change or one new handler**. If a v1 design would make one of these a rewrite, flag it.

## 7. Resources and licences
- **Code references (MIT):**
  - [godot-open-rpg](https://github.com/gdquest-demos/godot-open-rpg) for turn-based structure (on 4.7.2). Its licence isn't auto-detected, so check its LICENSE before reusing art.
  - [Slay-The-Robot](https://github.com/DesirePathGames/Slay-The-Robot) for data-driven cards and statuses.
  - [LiGameAcademy turn-based combat](https://github.com/LiGameAcademy/godot4_turn_based_combat_system) for skills, buffs and AI components.
- **Assets:** Kenney packs (UI, icons, audio) are **CC0**. Sounds made with jsfxr or ChipTone are ours.
- **Use with care:**
  - game-icons.net is **CC BY 3.0**, so the authors must be credited.
  - gdquest godot-shaders art is **CC-BY-NC-SA**, so don't ship it.
  - db0/godot-card-game-framework and yanhuifair/Godot-MCP are **AGPL**: use them as reference only and never put them in the game.
- Keep a `CREDITS.md` from the first non-CC0 asset onward.
