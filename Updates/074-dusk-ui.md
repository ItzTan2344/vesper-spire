# 074: Dusk UI redesign

- **Date:** 2026-12-23
- **Status:** approved (2026-12-23)
- **Asked by the user:** Make the UI look better and work better. The user chose from four mockup sets, then approved a blend and asked to start building.

## Decisions
- **Direction (user):** the Hub is a card table (enemies across from you, your team as your hand, menus as decks) in dusk purple with cream cards. Stages is a road map with glass medallions. Chapters is a round stained-glass window that lights up as stages are cleared.
- **Lettering and buttons (user):** the Hub mockup's storybook title font and round buttons are used on every screen.
- **Purple, not black (user):** menus, panels and glass outlines use deep purple.
- **Side menu (user, from the approved mockups):** every menu screen except the Hub has a slim menu on the left, which replaces the Back button.
- **Steps (user):** 1 shared look and side menu, 2 Hub, 3 Stages and Chapters, 4 Team, Troops and Summon (mocked up first), 5 everything else and battle controls. The user approves each step. The battle layout does not change.
- **Title font (default):** Almendra Bold (SIL OFL) replaces Grenze, which nothing else used.
- **Side menu dots (default):** a dot means something is ready, using the same `Notices` as the Hub badges. The tooltip lists what.

## Changes

### Step 1: shared look

- `Palette` and `scenes/ui/theme.tres` moved from near-black to purple, with round buttons everywhere. Battle screens share the buttons and title font; their layout and arenas are unchanged.
- Titles use Almendra Bold. Grenze is removed.
- New `SideMenu` on every menu screen except the Hub: links to all screens, highlights the current one and shows a dot where something is ready. It replaces the Back button. The Hub and the menu share one list of links.
- `Screen.apply_menu_sky` tints the chapter sky purple on Stages and the Hub. Battles keep the original sky.
- Default: the menu takes 80 px, so the Summon banner panel, its card gaps and the stat rows in Troops and Index are narrower. Nothing was removed.
- Default: the stage name in battle is 18 px (was 20), because the new font is wider and touched the round banner.
- Tests: `tests/scenes/side_menu_test.gd`.

### Step 2: card table Hub

- The Hub is a card table: next enemies at the top, the next fight in the middle, your team as a fanned hand, and six decks at the sides. Settings, Quit and the idle cache are in the top bar.
- **Cards (user):** both rows use the battle card (`TroopCard`) with its dark face and rarity frame, not the cream cards from the mockup. Enemies show their stats at the stage's level. Only the decks keep a cream edge.
- Clicking an enemy previews the stage; clicking one of your cards opens that troop; an empty slot opens Team.
- Each deck has one line of status from `Notices` (gold when something is ready), or what comes next when nothing is.
- The middle shows the current team's win chance and adds Suggest team, both the same as on Stages.
- Default: "Edit team" and the active family bonuses sit under Fight, because a full team left no other way to Team.
- Default: Fight has the starting focus, so Enter starts the next fight. It used to open Stages.
- Removed from the Hub: the chapter progress bar, the ten stage buttons (both on Stages) and the skyline picture.
- Empty team slots are purple with gold dashes, also on the Team screen.
- **Background (user):** the purple background of every menu screen is 15% less bright (`Screen.BACKDROP_LIGHT`). Panels, buttons and cards are unchanged.

### Step 3: Stages road map and Chapters window

- Each chapter is a road through its own landscape, using the battle scenery of that chapter as the skyline: moonlit bridges, saltglass coast, windmills and the fallen star. Each has its own road and foreground.
- Ten round glass medallions mark the stages. Cleared ones are lit, the next one glows gold, locked ones are dim, and bosses show their portrait.
- Clicking a medallion opens it in the side panel: enemies with element, slot and elite trait, omen, rewards, gear drops and win chance, with Fight, Suggest team and Preview. Cleared stages have Repeat ×5 and ×10; progress and Stop appear above the buttons.
- **Chapters** opens the stained-glass window. Each cleared stage lights a petal, the next one is outlined in gold, and clicking a petal opens that stage on the road. The other chapters are small windows that swap into the large one. This replaces the chapter tabs and banner; its level range and omen and elite counts moved here.
- The gear filter dims the medallions that do not drop the piece, instead of hiding rows.
- Default: the panel opens on the next stage. In a finished chapter it opens on the last boss, in a locked one on the first stage.
- Default: the win chance stays on the next stage only, as before, and now also gives the team's average level and empty slots.
- Default: Fight has the starting focus, as on the Hub.
- `tools/capture.py screens --only chapters` captures all four roads and the windows.
- Fixed from step 2: collecting idle rewards on the Hub logged an engine error, because the button was freed during its own press.
- Tests: `tests/scenes/stages_road_test.gd`, including a check that no medallion or name overlaps another at three window shapes.

### Step 4: Team, Troops and Summon

All three were approved as mockups first. Every feature they had is still there.

**Team**
- No more tabs. The formation is on top, the troops you own are below it, and a side panel holds the win chance, team totals, family bonuses, tactic, saved teams and gear.
- The slots run Back, Middle A, Middle B, Front, with the Front next to the enemy, as in battle.
- Clicking a troop with no slot chosen puts it in the first open slot.
- Default: the three saved teams load with one click, and the Save menu picks which one to overwrite.
- "See all" opens the full list of family bonuses. "Auto-Gear" is now "Equip best gear", still with Undo.

**Troops**
- The collection is a grid of the battle cards. The picked troop's art, stats, level, stars, skills and gear sit in the side panel without tabs.
- Quick filters show how many troops they match, and several can be on at once. "All" clears every filter and replaces Reset.
- Skill text is always visible, so the "i" buttons are gone. Long text scrolls.

**Summon**
- Banners are a list on the left. The picked one fans its troops out over a dusk sky; pointing at a card brings it to the front and clicking inspects it. Troops you lack are tagged "Unowned".
- The guarantee, rates and family focus sit above the two summon buttons, which show their price and how many crystals are missing.
- Results replace the fan. "Back to banner" returns.
- Default: the fan holds at most ten cards, rarest first.

**Tools and tests**
- `tools/capture.py screens --only team,summon` also captures a chosen slot, each banner and the results.
- New tests: a troop fills the first open slot, quick filters combine, and the fan stays inside the window at three shapes.

### Step 5: remaining screens and battle controls

**Everywhere**
- The thin gold line under the top bar is gone from every screen.

**The Spire**
- The tower stands in the dusk sky from Summon. The side panel holds the floor's enemies, first-clear or repeat rewards, win chance, Suggest team and Climb, like Stages.
- Ascent, its two stairs, boons and the intro use the same panel. A boon choice takes the whole screen.
- The Trial shows the week's Colossus as a giant card, with its weaknesses, rules and scores in the panel.
- Default: the panel now lists the full reward of a first clear in one row, instead of the bonus apart.

**Rival Duels**
- Larger rival portraits in rarity frames, and the win chance as a number instead of a word.
- Practice shows the enemy squad as battle cards at the chosen level, each with its picker below.

**Missions**
- One tall card per mission. The track below leads to the bonus chest and its Claim button.

**Index**
- Gear: one row per slot and one column per tier. The old grid ran off the right edge at 1280 px. Drops are short stage-code buttons with the name as tooltip.
- Families: portrait tiles instead of name buttons. Records: quiet frames instead of one color each.

**Story and battle**
- Story scenes play over the dusk sky instead of near-black.
- The battle's stage name, round counter, control bar and result panels are purple. The battle layout is unchanged.

**Tools and tests**
- `tools/capture.py screens --only` also takes `rivals`, `practice`, `trial`, `sealed`, `gear`, `families` and `records`.
- New tests: the Gear and Families tabs stay inside the window, and a boon choice hides the side panel.
