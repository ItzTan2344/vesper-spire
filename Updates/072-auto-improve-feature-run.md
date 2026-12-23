# 072: Auto-improve feature run

- **Date:** 2026-12-23
- **Status:** in progress
- **Asked by the user:** Follow `loop/loop-v2.md`, fire off game-improving iterations, and own the loop.

Branch `auto-improve` from `7840977`. All five iterations go in this update. Baseline: `verify.py` passed (454 game tests, 23 tool tests).

## Decisions

All decisions here are mine; the user gave the loop creative control. Nothing in this run adds income.

## Iteration 1: Battle Orders

**Why:** a battle was only something to watch. Passivity is a common complaint about auto-battlers, and Mechabellum answers it with a few commander calls instead of unit control. [PC Gamer on Mechabellum](https://www.pcgamer.com/i-cant-stop-playing-this-autobattling-strategy-masterpiece), [Seer's Gambit review](https://turnbasedlovers.com/review/seers-gambit-review-a-tippin-good-time/)

**Pitches:** users can now give orders mid-battle (picked); users can now draft a team from random troops; users can now read a story between chapters.

- Two orders per battle, each kind once, by button or keys 1 to 3:
  - **Focus Fire:** choose an enemy. Single-target attacks hit it this round and the next, at 90% damage while someone stands in front of it. Playback holds while you choose, and Esc cancels.
  - **Hold the Line:** +30% DEF for 2 turns.
  - **Press On:** skills are ready 1 turn sooner, but -40% DEF for 2 turns.
- An order lands before the next turn. The screen reruns the same seeded sim with the order added, so everything already shown stays the same. Replays store the orders. Older history entries still load.
- Orders work in every live fight, including Practice. Replays hide the bar. Odds, Suggest Team, bots and stage gates still assume no orders, so shown odds are a floor for a player who uses them well.
- **Balance:** 1,200 reference-team fights across 12 stages, with orders at fixed turns. No orders won 68%. Focus Fire on the last enemy won 68%, Hold the Line 77%, Press On 82%, and Hold the Line plus Press On 86%. Press On first won 87% alone, so it got the DEF cost.
- Tests: `order_test.gd`, `battle_orders_test.gd`. `capture.py screens --only battle_orders` shows both states.

## Iteration 2: Draft Gauntlet

**Why:** every mode tested the account, so a new player could never try most of the 77 troops. Hearthstone's Arena shows the appeal of an equal-footing draft, and its Underground version ends at 3 losses with a redraft along the way. Players disliked Arena's forced synergy picks, so ours only nudge. [Arena Underground](https://hearthstone.blizzard.com/en-us/news/24208800), [PC Gamer on synergy picks](https://pcgamer.com/hearthstone-players-arent-happy-with-the-arena-modes-forced-synergy-picks)

**Pitches:** users can now draft a squad from the whole roster and see how far it goes (picked); users can now earn stage stars; users can now choose their path through the Ascent.

- New **Draft** tab in Rival Duels, open from the start. It pays nothing and tracks the best run.
- Pick one of three, four times. The three share a rarity. From the second pick, one comes from a family already in the squad when that rarity has one.
- After each fight that doesn't end the run, win or lose, one troop may be swapped for one of three. Pressing two squad troops swaps their places.
- 7 wins or 3 losses ends a run. Rivals are drafted by the same rules, and a loss meets the same rival again. Everyone fights without gear or skill levels: the squad at level 20, rivals from 9 levels below to 8 above.
- Picks, offers and rivals come from the run's seed, so closing the game never rerolls them. Leaving a fight by closing the game does not count as a loss. It pays nothing, so this is accepted.
- Draft fights count in total battles won and lost, like duels do.
- **Balance:** 250 simulated runs each. Random picks averaged 3.5 wins and cleared 8%. A simple bot that picks by stats and family averaged 4.9 and cleared 30%. The first curve (-5 to +5) lost the opening fight too often.
- Tests: `draft_test.gd`, `draft_screen_test.gd`. `capture.py screens --only draft` shows all four views.
