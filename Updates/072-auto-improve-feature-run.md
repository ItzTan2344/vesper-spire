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
