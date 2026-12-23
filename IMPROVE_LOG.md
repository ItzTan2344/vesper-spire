# Improvement log

Ideas the feature loop carries from one run to the next. Each run has a numbered update.
The loop prompts live in `loop/`, which is local only and git-ignored. [Updates index](Updates/README.md)

## [Update 072](Updates/072-auto-improve-feature-run.md)

Reasons, sources and pitches for each iteration are in the update.

- Baseline: `7840977` on `auto-improve`. `verify.py` passed (454 game tests, 23 tool tests).
- Iteration 1: **Battle Orders**. Two player calls per fight: Focus Fire, Hold the Line, Press On.
- Iteration 2: **Draft Gauntlet**. Draft a squad one-of-three from the whole roster; 7 wins or 3 losses.
- Iteration 3: **The Silent Bell**. 16 skippable story scenes and an Index Chronicle.
- Iteration 4: **Stage medals**. Three optional goals on each of the 40 stages.
- Iteration 5: **The Dark Stair**. An Ascent route with stronger enemies and an extra boon.
- Nothing was reverted.

### Needs user decision
- Rewards for stage medals and Draft Gauntlet runs. Both pay nothing today.
- Whether deeper Ascent runs through the Dark Stair pay too much, and whether orders make the campaign too easy.

### Ideas from 072
- Share a team or a draft as a code.
- A weekly rule set for the Draft Gauntlet.
- Medals from Repeat fights, and a filter for stages with medals missing.
- Portrait expressions and more scenes for the Spire's higher floors.
- Odds that account for orders.

## [Update 059](Updates/059-auto-improve-feature-run.md)

- Baseline: `9c187da` on `auto-improve` worktree off `main`. `verify.py --fast` passed (import, content, gdlint, gdformat, 22 tool tests).
- Iteration 1: **Battle History & Replays**. Rewatch the 12 most recent Campaign, Spire, Ascent, Duel, or Colossus Trial fights from a new `History` tab in Index or right from the battle results screen (`Replay` / `Watch Again`), using faithful team/rule/seed snapshots without mutating the save. Tests: `battle_history_test.gd` (4), `battle_history_screen_test.gd` (1).
- Iteration 2: **Live Battle Unit Inspector**. Click any ally or enemy card during a battle or replay to open a live side panel (docked on the opposite edge) showing live HP, combat stats, active status pills, elite affix, and skills with live cooldowns. Tests: `unit_inspector_test.gd` (1).
- Iteration 3: **Practice Skirmish Sandbox**. New `Practice` tab in Rival Duels (always unlocked) to build any custom 4-troop enemy squad at any level with any Omen, run an instant `Sim ×20` win-rate check, or fight live with zero stakes and zero save mutation. Tests: `skirmish_test.gd` (2), `skirmish_screen_test.gd` (1).
- Iteration 4: **Two-Sided Battle Report & Clickable Turn-Order Chips**. Toggle between `Your Team` and `Enemies` in the post-battle Combat Report (with team totals for damage, healing, and KOs), and click any portrait in the live Turn-Order Bar to open the Unit Inspector. Tests: `battle_report_toggle_test.gd` (1).
- Iteration 5: **Missions Claim All, docs & full verification**. Added `Missions.claim_all` and a one-click `Claim All` button on the Daily Missions header, updated folder guides, and ran full `ui_audit.py` + `verify.py`.

### Ideas from 059
- A Hub "better gear available" badge from a dry run of `Upgrades.auto_gear`.
- Skirmish "New Seed" button on the skirmish results screen (in addition to `Watch Again` on the same seed).
- Export/copy a Battle Replay seed or Combat Log round to clipboard.

## [Update 041](Updates/041-moon-gate.md)

- Started at 79a96ae6f833086ea0043aebf801d49676efdb30 on a clean, fast-forwarded auto-improve branch. Fast verify passed in 13s (import, lint, format, content). Muted capture ran through battle, skip, results and Spire with disposable data. Exhibition had a grid and a blank horizon.
- [Riot on visual hierarchy](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/) informed the low contrast under combat effects. [Players on Duskmourn](https://www.reddit.com/r/MagicArena/comments/1fp6i9k) describe competing motion, so keep the new scenery still.
- Users can now spot formation pads more easily, fight under a moonlit citadel, or see the city transform with each knockout. Pick the citadel. A changing city competes with the new finisher.
- Compare the same seeded opening before and after. The gap between teams should frame a recognizable landmark while names, turn cues and skill effects remain easy to pick out.

- Iteration 1, kept. Seed 7 in reports/before041 and reports/after041 frames the gate between formations. Wide and tall captures are in reports/wide041 and reports/tall041. The first render had a hard horizon and crowded the Omen strip. Adjusted the mist and moon position and replayed with effects in reports/live041. Shared architecture gives the game a landmark but chapters still rely on color and terrain for distinction. Stop here to keep the combat layer clear. No reverts.

- Final replay in reports/final041 after moving setup to ArenaLayout to meet the file length limit. Full verify passed, 405 tests and smoke.

### 041 continued, cards

- Baseline 647f4ad passed full verification. The featured Legendary shelf in reports/final041/summon_spotlight.png shows the corner metalwork running through family labels. In battle, bright ready chips dominate the portraits. The same visual hierarchy research applies.
- Users can now read cleaner skill labels, recognize rarity by the silhouette of a jeweled frame, or watch each portrait act out its abilities. Pick the frame and lettering pass, keeping the original illustrations and avoiding competing motion. Compare the same featured shelf and a live battle for uncluttered names and distinct tiers.

- Iteration 2, kept. Reworked all four frame tiers, centered lettering and stats, toned down ready pills and added hover foil for high rarities. Full roster and fallback rendered in a disposable fixture. Adjusted the crest, shortened the nameplate flourishes and corrected the one-pixel overflow. Matched summon_spotlight.png and battle.png in reports/final041 and reports/cards041final. No reverts. Keep existing illustrations for recognition.

- Full verify passed in 326s with 407 tests and smoke.

### 041 continued, illustration trial

- Baseline db4d4eb passed 407 tests. The user requested a five-troop art trial. Compare identical Godot cards at 1× and 1.6×. Test whether the silhouettes still convey the character at 142 × 104 while the larger art rewards inspection. Keep the other 46 unchanged pending feedback.

- Iteration 3, kept. The old poses read at full size but left most of the window empty. Tried closer framing, stronger silhouettes and elemental lighting across five illustrations. The enlarged Maw loses its legs in the surf but the face stays recognizable in the turn bar. Adjusted the Ghoul's claw clearance and the Seraph's mask. No reverts. Review the trial before extending it to the other 46.

- Final illustration gate passed in 328s with 407 tests and smoke.

### 041 continued, remaining roster

- Starting at 07332fd with 407 passing tests. The user approved completing the 46 remaining illustrations. Captured the original collection cards in reports/rosterBefore041. Previously several pairs had nearly identical silhouettes, especially Vael and Seraph, Maresh and Broker, Brann and Halberdier. Compare all three sheets and check the smaller turn bar.
- Iteration 4, kept. Drew the other 46 troops across nine families. Vael conducts bells, Maresh holds a ledger and a blood-red gem, Brann carries an oath shield. Corrected several faces and overlaps on review. Four samples on the shared card shader cleaned up thin edges. No reverts.
- Iteration 5 reserved for integration. Reviewed all 51 cards, checked the five approved source files stayed intact, captured a real battle and built a standalone before/after browser for the 46 changes. No gameplay changes.
- Full verification passed in 318s including 407 tests and smoke.
- User follow-up on cce4a95. Match the gallery's softer portrait colors in Godot. Removed the saturation and brightness boost, kept smoothing and softened hover foil. Across 51 rendered card centers, mean absolute difference from the downsampled artwork fell from 17.70 to 0.56 channel levels out of 255. For game appearance comparisons, use captures from the same renderer.

## Update 040

- Achievements: 30 lifetime badges with progress bars in a new Index tab, NEW tags and a Hub badge. No rewards. [Run notes](Updates/040-auto-improve-feature-run.md)
- The weekly Colossus Trial on The Spire: one oversized Legendary a week, scored by damage in 20 rounds, with a weekly best and an all-time record. No rewards.
- Auto-Gear on the Team screen: the best free gear onto the team in one click, with a stat summary and Undo.
- A finishing blow on the knockout that ends a battle: flash, speed lines, shards and a FINISH!/FALLEN stamp.

### Ideas from 040
- Rewatchable battle history: needs a replay record of both teams as built (gear levels, skill levels, boons) plus the seed. Skipped this run: the Spire, duel and Ascent stages rebuild from a changing save, so a faithful replay needs its own snapshot format.
- A Hub "better gear available" badge from a dry run of `Upgrades.auto_gear`.
- A Trial history: past weeks' bosses and the player's score on each.
- Show the element weakness chips on the Team screen while the Trial is open.

## Update 037

- The Spire is a drawn tower: stacked floors, boss banners, mist above the next climb, click a floor to pick it. [Run notes](Updates/037-auto-improve-design-spire.md)
- Ascent boons are rarity-framed cards with a stat medallion; the Ascent intro shows the route with boon floors marked.
- Daily Missions has a progress track ending in the bonus chest, and an icon per mission kind.
- Battle results open on a ribbon banner: turning gold rays for a victory, a cracked crimson ribbon for a defeat.
- Every Hub tile has its own drawn icon (tower, crossed swords, scroll, book).

## Update 036

- Shipped: Idle cache, Rival Duels, Gear Forge (+5 enhancement), Battle Tactics. [Run notes](Updates/036-auto-improve-feature-run.md)
- Spire milestone rewards (needs an economy call).
- Rewatchable battle history.
- Show the chosen tactic on the battle screen and in Odds previews.
- Duel rewards were only checked with naive teams; re-check against well-built ones.

## Update 035

- Active skills take the shape of their targets: execute lock-on, barrage, per-element storms on every enemy, and a column wave for rows. [Run notes](Updates/035-auto-improve-skill-vfx.md)
- Lasting animated statuses on battle cards: burn flames, stun stars, stat chevrons, shield rim.
- Legendary Skill 2 signature cut-in: dimmed arena, full-width band with art and title.
- Passive echoes: a link from the trigger source and a glyph per trigger type.

### Ideas from 035

- Skill effect previews in the Index skill tooltips, naming each delivery (Storm, Barrage, Execute).
- A finishing-blow effect on KOs (card shatter or slash).

## Update 033

- Search owned troops by name from the Team screen while keeping the current occupants and swaps available. [Run notes](Updates/033-auto-improve-navigation.md)
- Preview stat and set-bonus changes before equipping, transferring or removing a gear piece.
- Jump to an unlocked Tower floor by number and keep that selection while visiting the Ascent tab.
- Filter the Combat Log by any round reached in playback, with text search within that round.
- Keep battle effects behind the open Combat Log.

### Ideas from 033

- Show the stat changes for both troops when previewing a gear transfer.
- Copy the current round and text selection from the Combat Log.

## Update 030

- The Spire: an endless tower of seeded floors (boss every fifth, omens and elites), unlocked after Stage 1-10. [Run notes](Updates/030-auto-improve-spire.md)
- Spire Ascent: a roguelike run with a boon pick every three floors; one defeat ends it.
- Suggest Team simulates every four-troop combination of your strongest eight against a stage or floor.
- Daily Missions: three goals a day from seven, plus an all-done bonus, with a Hub badge.
- Boss floors tuned from a hard wall to a smooth curve using simulated teams.

### Ideas from 030
- Spire floor milestones (gear or shards at floors 10, 20, 30) and a weekly Ascent modifier.
- Boon rarities and boon synergies with troop families.
- A bot-playtest strategy that climbs the Spire, so its rewards join the economy report.
- Mission streaks across days.

## Update 029

- Troops and Index detail panes now display a framed hero showcase header with character art, rarity gems, element/family badges, and element-tinted framing. [Run notes](Updates/029-auto-improve-design.md)
- Summon shows a Featured Legendaries / Focus-family Spotlight stage before pulling, with click-to-inspect troop previews.
- Hub renders the active chapter's twilight skyline, a clickable Campaign & Next Battle progress card, and squad/synergy badges.
- Stages displays a chapter-themed banner card (skyline art, level span, omen/elite counts, boss portraits, progress bar), re-themes the backdrop per chapter, and shows enemy portraits in Stage Preview.
- Index Status Effects (icon-badged Buff vs Debuff cards) and Records (Collection/Campaign progress bars + 3-column KPI cards) are now visual dashboards, and `skill_banner.gd` shares `Screen.portrait`.

### Ideas from 029
- Ambient chapter weather particles in battle arenas (twilight embers, sea spray, drifting autumn leaves) — carried forward from 025.
- Gear icons/rarity frames and set-bonus badges on the Index Gear tab and Troops gear slots.
- Interactive team formation preview on the Team screen showing attack order arrows (Front → Middles → Back).
- Click a Combat Log line to highlight that troop on the board.

## Update 025

- The results screen shows each troop's damage and healing as bars, with portraits and MVP and KO badges. [Run notes](Updates/025-auto-improve-2026-12-01.md)
- Every chapter has its own battle arena sky and skyline.
- Combat Log lines are marked by side and tinted by outcome (crits, heals, statuses, KOs).
- Open formation slots on the Hub and Team are a clickable "Add troop" prompt.
- Summon History rows show the portrait, rarity gems and element of each pull.

### Ideas from 025
- Weather particles per chapter arena (sea spray on the Saltglass Coast, drifting leaves in the Windmoor Wilds). This builds on the arena data from 025.
- A chapter banner card at the top of the Stages screen, in the chapter's arena colors, with its progress.
- An enemy-side tab on the results statistics.
- Click a Combat Log line to highlight that troop on the board.
- Share one portrait helper with `skill_banner.gd`, which still has its own copy with a tinted frame.

## Update 023

- Find where to recruit any troop in the Index. Open the Standard Banner or inspect the boss stage that awards it on first clear. [Run notes](Updates/023-auto-improve-2026-12-01.md)
- See the rarity breakdown for the pulls retained in Summon History.
- Filter the campaign by a specific gear drop, then preview or farm its stages.
- Swap two deployed troops directly from the Team slot picker.
- Search the Combat Log during playback or from the results screen.

## Update 022

- Gear drop sources in the Index open their stage previews. Browse the source chapter and inspect its requirements before starting a fight. [Run notes](Updates/022-auto-improve-2026-11-30.md)
- Summon Rate Details lists the next-pull odds for each troop and accounts for family focus and pity.
- Pause and resume battle playback to inspect the board and Combat Log at your own pace.
- Mark favorite troops and filter the collection down to that shortlist. Marks persist in the save.
- Compare any two owned troops side by side with their current levels and gear.

## Needs user decision
- **Achievement rewards** (040): crystals or titles per achievement. Adds income.
- **Colossus Trial rewards** (040): for example crystals by damage tier, once a week. Adds income.
- **Achievements or milestone rewards** (020): the new Records counters could unlock one-time crystal or shard rewards (for example "Win 50 battles"). That adds income, so it is an economy and balance call.
- **An endless or tower mode** for players who finish Chapter 3 (020): a new system with its own rewards. Medium-to-big scope.
- **"Suggest best team"** on the Team screen (015, still open): it would now be easy to build on the matchup counts from 020, but it changes how players pick teams.

## Decided
- **Greedy bot stall on 3-10:** the 2026-11-29 run cleared 79 of 80 accounts. Greedy seed 16 reached its attempt limit. The user accepted that result and kept 3-10 as tuned at the time. [Playtest history](Updates/013-chapter-3-and-elites.md#results)

## Ideas for later
- Show the matchup counts on the Team screen against the next stage, so team edits show their effect immediately (020 iteration 3 put them only in the stage preview).
- Combat log: tint enemy lines and add a filter (only my team, only KOs). 020 iteration 2 keeps it plain text.
- Make the Hub badges clickable straight to the right troop (020 iteration 1 only links the screen).
- ~~**Stages screen overflows at 1280 px** (from the 014 visual run): each row's third button and the top-right currency bar are cut off at the right edge. Game Designer lane.~~ **Done** in 95b59d0.
- ~~Full per-troop battle breakdown on the results panel.~~ **Done** in 015 (shown directly under the MVP line).
- Show family names in the Team picker without crowding it (Game Designer).
- Open the next fight from the Hub hint while keeping the stage preview (Game Designer).
- ~~A stage power estimate on the Stages screen.~~ **Done** in 015 as a Win ~N% chip on the next stage. It could also show on cleared stages for Repeat, but that needs a cache (an estimate costs ~70 ms per stage).
- ~~**Settings speed buttons** (Bug Fixer, confirmed): 2x and 3x can both look pressed because they have no shared `ButtonGroup`. The fix is about 2 lines in `scenes/settings/settings.gd`. Waiting for Game Designer's OK.~~ **Done** in 95b59d0.
- ~~**Stop tracking `tools/__pycache__/`.**~~ **Done** (user OK, 2026-11-29).
- ~~**Point AGENTS.md at `tools/verify.py`** and `tools/README.md`.~~ **Done** (user OK, 2026-11-29).
- A Repeat summary that says how many fights were lost (015 candidate).
- ~~Mark active-team troops in the Troops list and preserve detail scroll position after upgrades.~~ Done in Update 019. [Troops and Team changes](Updates/019-playthrough-improvements.md#phase-3-my-defaults-for-uxqol-implementation-2026-11-30)

- ~~Show the missing crystal amount for an unaffordable summon.~~ Done in 057.
- Show the summon history retention limit in the History dialog.

## [Update 057](Updates/057-summon-planning.md)

- Started on auto-improve from main 9c19bca. Full baseline passed in 64s. The separate checkout needed a second import for its font cache, then fast verification passed in 7s.
- Drove a fresh ten-pull. Returning to the buttons leaves the player doing arithmetic. [GOV.UK](https://design-system.service.gov.uk/components/button/) warns about confusing disabled buttons. [Player account](https://www.reddit.com/r/WhereWindsMeet/comments/1q99zhd/my_reality_check_in_gacha_draw/) illustrates why the worst case matters.
- Three pitches. Users can now see exactly how far their crystals go, plan a route through missions to fund a guarantee, or preview an entire season of pulls across banners. The last two need user decisions on scope. Choose the first now that three banners have separate counters.
- Compare the same 350-crystal save before and after. Read the remaining cost of ten pulls and of reaching the guarantee without arithmetic.
- Iteration 1. At 350 crystals the old screen showed the 1,000 price and 50-pull guarantee. Now it also reports 650 and 4,650 short respectively. Muted 1280x720 captures in reports/before350 and reports/after350 used the same temporary fixture, since restored. Discarded an inline layout that clipped the rightmost card. The progress bar is shorter to fit the budget. All three Summon audit sizes passed.
- Replayed ten pulls, switched to Astral and back on a disposable save. Tested one crystal short, exact coverage and independent banner counters. Moved the passing test to the dedicated banner suite after lint flagged the general suite method limit.
- Stop here. The selected question is answered on the banner itself. Mission routing and future banner planning need user decisions before expanding scope.
- Full verification passed in 63s with 420 game cases and 22 tool tests.

## [Update 058](Updates/058-summon-results.md)

- Continue from 928a1bc, full verification green (420 game cases and 22 tool tests). A headless click on the first result after a ten-pull did nothing. [NN/g](https://www.nngroup.com/articles/ten-usability-heuristics/) recommends consistent interactions and keeping needed information visible.
- Users can now inspect a pull in place, compare all new recruits against their team, or replay the last battle with every possible new lineup. The latter two need user decisions. Pick inspection and a quick count of what changed.
- Repeat a seed 58 ten-pull on a fresh disposable save. Check that opening and closing the first card preserves all ten results and spends nothing.
- Iteration 2. The same ten pulls showed five new recruits and five duplicates. The result bar now counts both and shows any crystal refunds. The original preview pushed Close below the screen. Kept a scrollable preview with explicit base stats and visible Close. Verified by muted capture and a headless click, Close and return to Featured troops.
- Screenshots are local in reports/058before, reports/058after and reports/058final. Restored the temporary capture fixture. Stop at inspection. Comparing builds would involve team and gear decisions.
- Full verify passed in 96s after formatting. 421 game tests and 22 tool tests passed.

## [Update 060](Updates/060-searchable-gear-fitting.md)

- Started from main at 9c187da in the isolated roster-improve worktree. The cold import initially reported missing font cache files while generating them. All 421 baseline Godot cases, 22 tool tests, content, lint, format and smoke checks passed. Headless play entered Troops on a disposable save and found a flat dropdown for each gear slot.
- Users can now find a gear copy by name, set, stat or wearer. Users could filter the entire troop roster by what it has equipped. Users could save complete equipment loadouts.
- Picked searchable gear fitting. It answers the lookup problem where players equip gear. Roster-wide equipment queries and saved loadouts need user decisions on scope.
- [RAID fitting room](https://forum.plarium.com/en/raid-shadow-legends/843_news/294_update-3-30-highlight/) describes combining filters with a stat preview. [Epic Seven equipment filter](https://epic7x.com/9-1-update-patch-new-exclusive-equipments-qol-changes-and-serene-purity-adin/) describes hiding equipped pieces.
- Iteration 1. Shipped the slot-specific gear picker with case-insensitive search, a filter for unequipped copies, and the existing stat preview and confirmation. Reviewed muted renders at 1280x720 and 1024x768. No feature reverted.
- The headless equip and unequip walkthrough and full verification passed. The full gate ran in 135s with 421 Godot tests and 22 tool tests. The user asked to continue all the remaining iterations in Update 060.

### Iteration 2

- Used Troops on the 74-unit disposable roster. Upgrade costs and eligibility were only visible once a troop was selected.
- Users can now filter by a specific affordable upgrade, queue upgrades across multiple troops, or compare the resource cost of developing two troops to the same level. Pick the filter. Queued spending and a development planner need scope decisions.
- [Clash Royale collection filters](https://support.clashroyale.com/hc/en-us/articles/49484924205595-Cards-Decks) and [player discussion of upgrade indicators](https://www.reddit.com/r/ClashRoyale/comments/18m83rl/) informed the action-based filter.
- Verified and kept. Pointer and keyboard selected Level up. The scene test spends a qualifying duplicate, checks filtering after the last XP potion is unavailable, and restores the full list with Reset. Full verify passed in 125s.

### Iteration 3

- Used a fresh campaign preview. First-clear recruiting and repeat-clear shards were visible only after opening each boss stage.
- Users can now browse all campaign recruits and their shard progress, pin a boss as a Hub goal, or chart the fights and farming needed for a full build. Pick the cross-chapter recruit list. Pinned goals and build-path planning need scope decisions.
- [Grand Hero Battles](https://new-guide.fire-emblem-heroes.com/en-US/feh-3080.html) and [Arknights Record Restoration](https://arknights.wiki.gg/wiki/Record_Restoration) informed putting recruits and their unlock requirements together.
- Shipped the Campaign Recruits checklist. Opened a locked source stage from the running game and checked that its formation was visible with Start Fight disabled. Full verify passed in 148s.

### Iteration 4

- Opened History after a ten-pull. The rarity totals showed what was available, but finding the pulls themselves required scanning the list by hand.
- Users can now search pulls by name and filter by rarity, export their history, or compare rarity results across multiple banners. Pick search and rarity. Export and cross-banner analysis need scope decisions.
- [Gacha Tracker](https://gacha-tracker.com/) and [Pull Tracker](https://gachatracker.app/pull-tracker/) show how name and rarity filters help find pulls within banner-specific histories.
- Shipped banner-local search and rarity filters. The first regression run exposed that programmatic LineEdit insertion in the test did not emit the input signal. Made the test emit the same change as user input, and full verify passed in 114s.

### Iteration 5

- Opened a boss from Campaign Recruits and closed the preview. It took another click to reopen the checklist and the scroll position reset.
- Users can now return to the same spot in the checklist after scouting a stage, keep several recruit previews open for comparison, or pin a boss from the list. Pick the return path for the final polish pass. Parallel previews and pinned goals need scope decisions.
- [NN/g scroll guidance](https://www.nngroup.com/articles/saving-scroll-position/) and [Baymard list navigation](https://baymard.com/research-articles/return-same-place) informed preserving the checklist's scroll position across previews.
- Kept the checklist and its scroll position when returning from a boss preview. Reviewed renders of the three dialogs at 1280x720 and 1024x768. Verified a typed History query in the rendered game. The capture fixture was temporary and restored.
- Final full verify passed in 158s. All five iterations are ready for review. No feature was reverted. The other branches remained separate. A dry-run merge with auto-improve identified competing entries at the end of the Updates index.

## 2026-12-19 - Moonlit Hub (063)

Local art-direction worktree from main 6d1eea2. The auto-improve checkout was occupied. Full baseline and per-commit gate use python tools/verify.py. Muted isolated captures use python tools/capture.py screens --only hub.

### 1. Spire by moonlight

The rendered title left half the header empty. [Players discussing evolving menus](https://www.reddit.com/r/gaming/comments/1cpfd9s) liked seeing their progress reflected on return.
- Users can now enter the Spire through a skyline showing their record. Picked for the vacant header and persistent goal.
- Users can now see their last boss in the sky. Deferred to keep the skyline legible.
- Users can now see a rotating title illustration for each family. Deferred to avoid arbitrary rotation.

- Kept the skyline. Shifted the moon left after the first capture showed a roof under the caption. The cold baseline passed 441 game and 22 tool tests but reported missing imported fonts. A warm --fast rerun passed after Godot populated its cache.

### 2. Chapter route

The filled strip showed four wins but gave no way to scout the boss. [Level selection manual, p. 7](https://www.nintendo.com/eu/media/downloads/games_8/emanuals/game_boy_advance_8/Manual_GameBoyAdvance_MarioVsDonkeyKong_EN_DE_FR_ES_IT.pdf#page=7) suggested giving each fight a distinct target.
- Users can now scout every fight from a numbered route. Picked because it also shows where the boss falls.
- Users can now see an enemy faction flag on the campaign panel. Deferred for mixed encounters.
- Users can now cycle chapter posters on the Hub. Deferred to preserve the current goal.
- Kept. The four-win render marks cleared, current and future encounters and three boss stops. Tested each destination and retained the existing progress value.
- The first gate mistook the new numbered controls for menu entries. Scoped the menu order test to HubMenu, retaining order and focus assertions.

### 3. Cache moon clock

A zero-minute cache looked the same as one that was about to fill, and waiting on the Hub left the row stale. [AFK Journey players asking when rewards stop](https://www.reddit.com/r/AFKJourney/comments/1kiybbk) suggested putting the cap directly on screen.
- Users can now watch the moon advance to the cache limit and see time left. Picked to answer when to collect.
- Users can now preview the next stage's rate increase. Deferred to avoid competing with the route.
- Users can now compare a full cache with current wallet totals. Deferred for space.
- Kept the live clock. Fixed an out-of-scope balance reference during capture. The rendered empty cache reads 8h 00m to full. A simulated tick covers reaching full and enabling collection.

### 4. Opposing formation

The team row left enough space for a second, miniature lineup. The [formation guide](https://gachazone.com/afk-arena-team-building-guide/) highlights how knowing opposing heroes informs placement.
- Users can now see the next enemy portraits beside their own team and inspect the matchup. Picked to inform Quick Fight.
- Users can now see skill ranges over their formation. Deferred because targeting can change mid-battle.
- Users can now see an illustrated family banner behind matching allies. Deferred to avoid obscuring the cards.
- Kept. Capture showed three portraits and an empty fourth slot beside the team. Tested the next encounter and all-clear state.
- Replaced a nested test lambda after formatting triggered a Godot parse error. The replacement checks the actual slot order.

### 5. Route legibility and illustration polish

The render still relied on green, gold and grey for route state. [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/basic/) recommends a second cue.
- Users can now distinguish stops by symbol. Picked to make the route readable without color.
- Users can now enlarge the whole route on hover. Deferred to avoid moving targets.
- Users can now toggle a monochrome Hub. Deferred as a separate settings decision.
- Kept. Corrected icon offsets after the first 4:3 capture. Reviewed final 1024x768, 1280x720 and 1680x720 renders with the three status symbols, revised tower lighting and centered Scout button.

### Review

All five passes approved on 2026-12-19. No new dependencies, content, save changes or balance changes. The full pre-commit gates for passes 1-4 passed 442, 443, 444 and 445 game tests respectively, plus 22 tool tests each. The last pass adds one route symbol test. Local images are under reports/before and reports/final. Rendered checks used a disposable four-win save. No chapter-4 integration or physical controller session. Update 063 was available on main at approval.
Final gate passed in 105 seconds with 446 game tests, 22 tool tests, import, lint, format, content validation, navigation and input smoke checks.
