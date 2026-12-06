# 036: Auto-improve feature run

- **Date:** 2026-12-06
- **Status:** in progress
- **Asked by the user:** Follow `loop/loop-v2.md` and improve the game in the ways I find best. Five iterations, each a headline feature.

## Decisions

- Branch `auto-improve` from `dfd7f77`. All five iterations go in this update.
- No subagents. Ideas come from web searches, noted per iteration.

## Changes

### Iteration 1: Idle Cache

- Playing the Hub showed nothing to come back for. Every currency needs a battle, so a short session ends the moment the player is out of things to spend.
- Sources: [AFK Arena's session design](https://gamedeveloper.com/design/flexible-time-session-design-in-afk-arena) (a chest on the main screen fills over time and the player collects it) and the [AFK Journey designer talk](https://blog.prydwen.gg/2025/08/13/afk-journey-talk-with-designers-homestead/) (idle rewards are an expected part of the genre).
- Pitches
  - Users can now collect Gold and XP potions that pile up while they are away.
  - Users can now fight rival teams on a ladder.
  - Users can now enhance gear pieces.
- Picked the idle cache: small to build, and it touches every session.
- Default (mine): the cache fills from the moment the save is first seen, up to 8 hours. Rate: 50 Gold an hour plus 30 per cleared stage, 1 potion an hour plus 1 per 6 cleared stages. At 30 stages that is 950 Gold and 6 potions an hour, below what one late stage pays per battle. No crystals, so summon income is unchanged. Values are in `balance.tres`.
- Default (mine): a clock moving backwards restarts the cache instead of freezing it. A claim under one minute pays nothing and keeps the timer.
- `scripts/meta/idle.gd` (pure, takes `now`), `PlayerSave.idle_since` (missing in older saves reads as 0, then starts), a compact one-row card on the Hub with a Collect button. `tests/meta/idle_test.gd`, two Hub scene tests.
