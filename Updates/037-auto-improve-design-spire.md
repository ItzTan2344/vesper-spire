# 037: Auto-improve design run

- **Date:** 2026-12-06
- **Status:** done, awaiting user approval
- **Asked by the user:** Follow `loop/loop-v2.md` and improve the game. Focus on design: find where the game looks lacking or weak and paint it with creativity.

## Decisions

- Branch `auto-improve` from `90f6a4e` (`main`). All five iterations go in this update, like 025, 029 and 036.
- No subagents. Every iteration is a presentation change inside an existing screen. No rules, balance numbers or save formats change, so each one is a small task with my defaults recorded here.
- Baseline: `python tools/verify.py` passed (368 tests, lint, format, content, smoke). A rendered capture (`tools/capture.tscn`, muted) of every screen gave the list of weak spots:
  1. The Spire screen has no spire. Floors are a number and two arrows, and the sealed screen is two lines of text in a void.
  2. Ascent boon choices are three plain text buttons floating in empty space.
  3. Daily Missions is a bare list: no icons, a large empty band above it.
  4. Hub menu icons repeat (Stages and Rival Duels share a sword, Missions and Index share a check mark, The Spire is a grey skull).
  5. The results panel title is a single word with no flourish.

## Changes

### Iteration 1: a climbable tower on the Spire screen (bold change #1)

- Before: the Tower mode showed "Floor 10" between two arrow buttons. Nothing said "tower", and there was no sense of height, of boss floors ahead, or of what was cleared.
- Sources: the [Zenith comments on itch.io](https://solipsistgames.itch.io/zenith/comments) (players single out floors that visibly stack up, giving the climb perspective) and [Thousand Floors on Steam](https://store.steampowered.com/app/4794380/Thousand_Floors/) (click the tower itself to pick the floor to start from).
- Pitches
  - Users can now see the Spire as a drawn tower and click any open floor on it.
  - Users can now pick Ascent boons from illustrated, rarity-framed cards.
  - Users can now see a daily mission board with icons and a reward track.
- Picked the tower: it is the screen's namesake and the most empty one.
- Default (mine): `SpireTower` (`scenes/spire/spire_tower.gd`) draws eight floors that taper upward, with the selected floor two rows from the bottom so the player sees more of what is ahead. Cleared floors are warm stone with gold windows, the next floor glows violet, locked floors fade into mist the higher they are. Boss floors (every `boss_every`) fly red banners. The peak sits in cloud, since the tower never ends. Dots under the base mean more floors below the window. A tooltip names each floor's state.
- Default (mine): in Tower mode a click on any open floor selects it (the arrows and the number field stay). In an Ascent the tower follows the run and can't be clicked, and every boon floor carries a violet gem. The sealed screen shows the same tower dark with a lock.
- The floor card narrowed from 400 to 360 px to make room.
- Tests: `spire_screen_test.gd` checks the floor window, `floor_at`, open floors, that a pick changes the floor, the tooltip, and the sealed tower.

### Iteration 2: illustrated boon cards and an Ascent route

- Before: a boon offer was three grey buttons of colored text ("Duelist (rare)") in an empty screen, and the Ascent intro was a paragraph of rules. The run's main decision looked like a settings dialog.
- Sources: a [Slay the Spire visual design analysis](https://halabaojia.pages.dev/collection/20260112-slay-the-spire-visual-design-analysis) (cost top, illustration center, effect at the bottom, rarity in the border, so a card reads in seconds) and a [fan breakdown of Hades boons](https://saschb2b.github.io/game-mechanics/games/hades/boons-and-gods) (rarity is told by color first: white common, blue rare, purple epic).
- Pitches
  - Users can now pick Ascent boons from tall rarity-framed cards with a stat medallion.
  - Users can now see a daily mission board with icons and a reward track.
  - Users can now tell Hub destinations apart by their own icons.
- Picked the boon cards: the Ascent is the game's roguelike mode and its one recurring choice had no presentation at all.
- Default (mine): `BoonCard` (`scenes/spire/boon_card.gd`) is a 232×268 button: a rarity ribbon, a rayed medallion with the icon of the boon's first bonus (ATK sword, HP heart, crit star, DEF shield, speed bolt, cooldown cog), the name in the display font and the description. The border, glow and tint use the existing rarity colors, and epic cards glow stronger. The icon mapping is display only and lives in the card. The held-boon chips under the cards and in a running Ascent use the same icons.
- Default (mine): the Ascent intro shows the tower from floor 1 with the player's best Ascent lit and a violet gem on every boon floor, so "a boon every 3 floors" is visible before reading it. The running Ascent's tower follows the current floor and can't be clicked.
- The tower's peak became a pitched roof with a gold edge, a beacon at the tip and a flat cloud band (the first version's round clouds read as bubbles).
- Test: `spire_screen_test.gd > test_boon_offer_shows_rarity_cards_and_the_ascent_tower` checks the ribbon text, the medallion icon, the icon mapping, that pressing a card adds the boon, and the Ascent tower's floor and boon gems.

### Iteration 3: a daily mission board

- Before: Daily Missions was three text rows and a bonus row under a grey "New missions in about 7 h." line, with an empty band above. Nothing showed how far through the day the player was, and the bonus was a plain line of text.
- Sources: the [Idle Angels quest guide](https://www.appgamer.com/idle-angels/quests-guide) (an activity track at the top of the list fills as tasks are done and ends in bonus chests) and the [Scrabble GO daily point chest](https://scopely.helpshift.com/hc/en/28-scrabble-go/faq/8206-daily-point-chest/) (a chest the player can see filling and then claims).
- Pitches
  - Users can now see the day's progress on a track that ends in the bonus chest, with an icon per mission.
  - Users can now tell Hub destinations apart by their own icons.
  - Users can now see a victory banner with rays on the results screen.
- Picked the mission board: it is visited every day and was the plainest screen left.
- Default (mine): a header panel holds the reset time (hourglass chip), a `MissionTrack` with one node per mission (dark while in progress, gold ring when ready, filled with a check once claimed; the gold line fills up to the last claimed node), and a chest icon that dims until the bonus is ready and fades after it is collected. Each row starts with a medallion icon for its kind: crossed swords for wins, a sword for fights, a crystal for summons, a potion for level-ups, a tower for Spire floors. A finished bar turns green. Claimed rows fade to 55%. No mission rules or rewards change.
- Default (mine): `GameIcon` gained six drawn icons for places and goals: `chest`, `tower`, `swords`, `scroll`, `book` and `hourglass`. Like the rest, they are vector shapes in code, so no art files or licences are added.
- Test: `missions_screen_test.gd > test_track_and_medallions_follow_mission_state` checks one node per mission, ready and claimed states, and that each row's icon matches its kind.

### Iteration 4: a victory ribbon on the results panel

- Before: the end of every battle, the most repeated moment in the game, was the word "Victory!" or "Defeat" on a plain panel. Only the text color changed.
- Sources: [Outlook Respawn on game UI and feedback](https://respawn.outlookindia.com/amp/story/gaming/gaming-guides/ui-and-ux-in-games-building-menus-huds-and-feedback-systems) (the result sits on a stark banner at the top, juice goes on once the layout is stable, and motion needs a reduced option) and the [8bit Victory Screen component](https://21st.dev/@theorcdev/components/8bit-victory-screen) (a banner title above the stat panels).
- Pitches
  - Users can now see a victory ribbon with turning light rays and sparkles, and a darker cracked ribbon on defeat.
  - Users can now tell Hub destinations apart by their own icons.
  - Users can now see a reward chest burst open on the results screen.
- Picked the ribbon: every battle ends on it.
- Default (mine): `ResultBanner` (`scenes/battle/result_banner.gd`) is a child of the results title, drawn behind the text. A victory gets a dark gold ribbon with folded tails and gold edges, fourteen soft rays that turn slowly, and four twinkling sparkles. A defeat (and a retreat) gets a crimson ribbon whose tails droop, with a crack across each tail and no rays. With Reduce Effects on, the rays and sparkles stay still.
- `battle.gd` is at the 1,000-line lint cap, so the title is now set through `ResultBanner.show_result(title, won)` in place of the old line. No line was added there.
- Test: `battle_screen_test.gd` checks that the banner follows the outcome and only a victory animates.

### Iteration 5: Hub icons, docs and checks

- Before: four Hub tiles shared icons (two swords, two check marks) and The Spire used a grey skull.
- Default (mine): the Hub uses the new drawn icons. The Spire is a tower, Rival Duels crossed swords, Missions a scroll and Index an open book. Stages keeps its sword. Every tile now has its own icon. `hub_test.gd > test_every_hub_destination_has_its_own_drawn_icon` checks that no icon repeats.
- `scenes/README.md`, `IMPROVE_LOG.md` and the Updates index cover the run.
- Not verified: the 4:3 and 21:9 layouts of the new Spire tower row were checked only by the existing aspect test, not by eye. The cards and tower have not been tried with a gamepad or keyboard focus beyond the boon cards being Buttons.

## Ideas for next time

- The Spire's enemy rows still leave most of their width empty; they could show the enemy's level and main stats.
- A short climb animation when a Tower floor is cleared (the selected floor's marker rising one band).
- The results chest: open a chest icon with the gained rewards on a first clear.
- The Rival Duels screen was not in the capture tool; add it and give its ladder the same treatment.
