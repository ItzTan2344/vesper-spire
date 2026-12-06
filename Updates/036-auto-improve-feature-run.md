# 036: Auto-improve feature run

- **Date:** 2026-12-06
- **Status:** done, awaiting user approval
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

### Iteration 3: Gear Forge

- Gear dropped from stages was fixed: a Tier 1 charm stayed a Tier 1 charm forever, and Gold had only troop levels and skills to buy. With the idle cache and duels paying more Gold, it needed another place to go that changes battles.
- Source: [Archero's progression breakdown](https://gamedeveloper.com/design/finding-the-fun-archero-part-2---progression) (equipment grows by levelling it with a flat resource and gold), and a [practitioner note on enhancement loops](https://pl.linkedin.com/in/vovun) that treats random failure as something to soften with safeguards. Enhancing here has no failure at all.
- Pitches
  - Users can now enhance worn gear with Gold.
  - Users can now earn Spire milestone rewards at floors 10, 20 and 30.
  - Users can now save and rewatch their last battles.
- Picked the Forge. It gives every gear piece a growth path and a reason to keep a piece after a better tier drops.
- Default (mine): each piece copy has an enhancement level 0 to 5. Each level adds 15% of the piece's own HP, ATK and DEF (+75% at +5); SPD, crit and resist rolls don't change, and set bonuses are untouched. Enhancing from level L costs 300 × tier × (L + 1) Gold, so one Tier 1 piece to +5 costs 4,500 and a Tier 4 piece 18,000. It always succeeds. Values are in `balance.tres`.
- Default (mine): the level belongs to the gear copy, so it moves with the piece when it changes wearer.
- `PlayerSave.gear_levels` (older saves read as empty, an unknown copy id makes a save invalid), `Upgrades.gear_cost/enhance_gear/gear_piece`, used by `StageFlow.owned_troop`. The Troops gear row shows "+N" in the picker and an **Enhance** button for the worn piece. `tests/meta/gear_forge_test.gd`, one Troops scene test. Not checked visually: the gear section sits below the first screen of the Troops detail pane.

### Iteration 4: Battle Tactics

- The only choices in a fight were made before it: who stands where. In battle, single-target hits always went to a random troop in the front row, so a team that wanted to kill the enemy healer, or finish a wounded troop, had no way to say so.
- Sources: [Jurassic World Alive's ability targeting rules](https://jamcity.helpshift.com/hc/en/61-jurassic-world-alive/faq/6564-what-is-ability-targeting) (basic strikes default to the lowest-HP target, so finishing kills is a known default) and an [itch.io auto-battler thread](https://itch.io/post/16181281) noting that being able to skip the front line usually ends up mandatory. That warning drove the cost below.
- Pitches
  - Users can now pick how their team chooses targets in battle.
  - Users can now earn Spire milestone rewards.
  - Users can now save and rewatch their last battles.
- Picked tactics. It adds a real decision to the Team screen, changes how every stage plays, and the pure battle code can be measured.
- Default (mine): three tactics on the Team screen, saved in the save. **Vanguard** is today's rule and stays the default, so no stage changes unless the player chooses. **Execute** sends every single-target hit at the enemy with the lowest HP percentage. **Raid** sends them at the rearmost living row. Skills that hit everyone, a row, random targets or an ally are not affected. The enemy always uses Vanguard.
- Measured, not guessed: each stage's reference team fought its stage 40 times per tactic. First try had Execute with no cost: it beat Vanguard in 21 of 30 stages and lost in 2, a +16 point average. That is the "mandatory" problem. Execute now deals 82% damage on single-target hits. Result: Vanguard 70% average, Execute 69% (better in 11 stages, worse in 12), Raid 59% (better in 9, worse in 12). Every tactic has stages where it wins and where it loses. Raid costs no damage, since hitting the back row first already leaves the front standing. Values are in `balance.tres`.
- `Tactics`, `Targeting.pick(... tactic)` with `Targeting.rearmost`, `BattleSim.tactic` (set by the player-facing sims: the battle screen, win chance and Suggest Team, so Odds reflect the choice), `PlayerSave.tactic` (unknown ids fall back to Vanguard), a Tactic bar on the Team screen. `StageData.can_retry` replaces a longer condition in `battle.gd`, which was at the 1,000-line lint cap. `tests/battle/tactics_test.gd`, one Team scene test.
- Not done: the tactic isn't shown on the battle screen itself, and the Spire and Stages previews don't say which tactic the Odds assume.

## Iteration 5: docs and polish
- Default (mine): README, folder guides, IMPROVE_LOG and the Updates index now cover iterations 1-4. No new features. The Team screen's tactic buttons sit in the presets row (a separate row overflowed the aspect-ratio test).
- Needs a decision: economy numbers (Idle ~950 Gold/h at 30 stages, duels up to 73 crystals/day, Gold sink for gear) are my defaults. Achievements are still open.
- Not verified: Troops gear section below the fold (not rendered), duel balance with strong teams, bot playtests (they don't use the new features).
