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

### Iteration 2: Rival Duels

- After the idle cache, the Hub still offered only fights against fixed content. A cleared campaign has no fresh opponent, and the Spire is one endless line. Nothing asks the player to build a team against a changing opponent.
- Sources: the [Invokers arena FAQ](https://hitzone.helpshift.com/hc/en/3-invokers-titan-legacy/faq/125-arena/) (a capped, refilling attempt pool and points that are won or lost per fight) and the [Kingdom Clash matchmaking post](https://azurgames.com/blog/the-nuances-of-matchmaking-in-kingdom-clash-finding-balance-and-fighting-exploits) (leaving a fight must not dodge a loss).
- Pitches
  - Users can now fight five rival teams a day on a rated ladder.
  - Users can now enhance gear pieces.
  - Users can now earn Spire milestone rewards.
- Picked the duels. It is a new daily loop with its own rank, and it reuses the battle, odds and reward code.
- Default (mine): the feature is named **Rival Duels**, because "Arena" already means the battle backdrop in the code. It opens after 5 cleared stages.
- Default (mine): each local day gives five rivals, weakest first, the same all day (seeded by day). Each is built around one family (2 to 4 members), tankiest in front, and the fifth fields a Legendary. Levels are the average of the player's four highest troops plus -4, -2, 0, +2, +5, so the ladder follows the player. A naive mixed 4-troop team without gear wins about 93%, 50%, 9%, 31% and 0% of fights against rivals 1-5. Real teams with synergy and gear do better. Numbers are in `balance.tres`.
- Default (mine): 5 attempts a day. Starting a duel spends an attempt immediately, so leaving or retreating can't dodge a defeat. No Retry in the results screen, for the same reason. A win pays that rival once a day (Gold 300 to 2000, crystals 5 to 30, 73 a day at most) and adds rating (10 to 45). A defeat costs 10 rating, never below 0. Six ranks, one per 100 rating. Rating never resets.
- `scripts/meta/duel.gd`, `StageData.duel_slot`, `PlayerSave.duel_*` (older saves read as zero), `StageFlow.resolve_fight`/`next_stage` branches, `scenes/duel/`, a Hub tile and badge. `tests/meta/duel_test.gd`, `tests/scenes/duel_screen_test.gd`, a Notices test. The Hub menu tiles shrank from 52 to 46 px to fit the ninth tile.
