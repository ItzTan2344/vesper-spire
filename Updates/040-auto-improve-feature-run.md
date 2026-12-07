# 040: Auto-improve feature run

- **Date:** 2026-12-07
- **Status:** in progress
- **Asked by the user:** Follow `loop/loop-v2.md` and improve the game in ways I like.

## Decisions

- Branch `auto-improve`, reset to `main` at `76e06be` (it held no unmerged work). All iterations go in this update, like 036 and 037.
- No subagents.
- Baseline: `python tools/verify.py` (see Changes for the result).

## Changes

### Iteration 1: Achievements

- Before: the Records tab listed lifetime numbers, but nothing marked a milestone or gave a long-term goal outside the campaign. The 020 run logged achievements as "needs user decision" only because of their rewards.
- Sources: [Reverse: 1999 auto battle guide](https://www.gamezebo.com/walkthroughs/reverse-1999-auto-battle/) (auto-battle players spend most of their time on repeat content, so long-term goals have to come from outside the fight) and the [HostedGG essay on gacha auto-battle](https://hostedgg.com/blog/gacha-auto-battle-second-screen-culture) (players treat these games as a second screen, so progress they can check at a glance matters).
- Pitches
  - Users can now earn achievements with progress bars and see new ones flagged.
  - Users can now rewatch their recent battles.
  - Users can now fight a weekly boss for a damage record.
- Picked achievements: the most-requested open idea, and it touches every mode.
- Default (mine): **badges only, no rewards.** Rewards add income, which stays a user decision (see Needs user decision).
- Default (mine): 28 achievements in `data/achievements/` (`AchievementData`): wins, summons, troops owned, campaign stages, stars, top level, gear owned, Tower floor, Ascent floor, duel rating, complete families, Legendaries owned. A goal of 0 means "all of them" for troops and stages, so new content raises it.
- Default (mine): progress is read from the save (`Achievements`, pure), so nothing new is tracked during play. The save gains one field, `achievements_seen` (ids already shown). Older saves load with it empty, so a returning player sees everything they already earned flagged NEW once.
- Default (mine): a new Index tab "Achievements": earned count and bar, then a 3-column grid of medallion cards with a progress bar. New ones carry a NEW tag and the Index opens on this tab while any are unseen. The Hub's Index tile shows a badge with the count.
- `validate.py content` checks achievement ids and goals.
- Tests: `tests/meta/achievements_test.gd` (6) and `tests/scenes/achievements_screen_test.gd` (2).

## Needs user decision

- **Achievement rewards:** crystals or a title per achievement. Adds income.
