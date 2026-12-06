# 037: Auto-improve design run

- **Date:** 2026-12-06
- **Status:** in progress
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
