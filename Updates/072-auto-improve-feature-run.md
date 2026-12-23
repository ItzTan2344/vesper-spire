# 072: Auto-improve feature run

- **Date:** 2026-12-23
- **Status:** approved (2026-12-23)
- **Asked by the user:** Follow `loop/loop-v2.md`, fire off game-improving iterations, and own the loop.

Branch `auto-improve` from `7840977`. All five iterations go in this update. Baseline: `verify.py` passed (454 game tests, 23 tool tests).

## Decisions

All decisions here are mine; the user gave the loop creative control. No feature adds a new reward. The Dark Stair can indirectly raise Ascent income (see iteration 5).

## Iteration 1: Battle Orders

**Why:** a battle was only something to watch. Passivity is a common complaint about auto-battlers, and Mechabellum answers it with a few commander calls instead of unit control. [PC Gamer on Mechabellum](https://www.pcgamer.com/i-cant-stop-playing-this-autobattling-strategy-masterpiece), [Seer's Gambit review](https://turnbasedlovers.com/review/seers-gambit-review-a-tippin-good-time/)

**Pitches:** users can now give orders mid-battle (picked); users can now draft a team from random troops; users can now read a story between chapters.

- Two orders per battle, each kind once, by button or keys 1 to 3:
  - **Focus Fire:** choose an enemy. Single-target attacks hit it this round and the next, at 125% damage while someone stands in front of it. Playback holds while you choose, and Esc cancels.
  - **Hold the Line:** +30% DEF for 2 turns.
  - **Press On:** skills are ready 1 turn sooner, but -40% DEF for 2 turns.
- An order lands before the next turn. The screen reruns the same seeded sim with the order added, so everything already shown stays the same. Replays store the orders. Older history entries still load.
- Orders work in every live fight, including Practice. Replays hide the bar. Odds, Suggest Team, bots and stage gates still assume no orders, so shown odds are a floor for a player who uses them well.
- **Balance:** 1,200 reference-team fights across 12 stages, with orders at fixed turns. No orders won 68%. Focus Fire on the last enemy won 68%, Hold the Line 77%, Press On 82%, and Hold the Line plus Press On 86%. Press On first won 87% alone, so it got the DEF cost.
- **Rechecked on review:** all 40 stages, 40 fights each, reference teams. No orders won 73% (bosses 57%), Hold the Line on turn 1 plus Press On on turn 9 won 87% (bosses 80%). That matches about 2 extra levels. Press On on turn 1 (60%) and Focus Fire on the lowest-HP enemy (67%) lost more than giving no order.
- **Decided by the user on review:** orders stay at this strength, and Focus Fire goes from 10% less to 25% more damage while others stand in front of the target. Same 40-stage check, on the lowest-HP enemy: 74% used on turn 1 and 75% on turn 9, against 73% with no order.
- Tests: `order_test.gd`, `battle_orders_test.gd`. `capture.py screens --only battle_orders` shows both states.

## Iteration 2: Draft Gauntlet

**Why:** every mode tested the account, so a new player could never try most of the 77 troops. Hearthstone's Arena shows the appeal of an equal-footing draft, and its Underground version ends at 3 losses with a redraft along the way. Players disliked Arena's forced synergy picks, so ours only nudge. [Arena Underground](https://hearthstone.blizzard.com/en-us/news/24208800), [PC Gamer on synergy picks](https://pcgamer.com/hearthstone-players-arent-happy-with-the-arena-modes-forced-synergy-picks)

**Pitches:** users can now draft a squad from the whole roster and see how far it goes (picked); users can now earn stage stars; users can now choose their path through the Ascent.

- New **Draft** tab in Rival Duels, open from the start. It pays nothing (confirmed by the user) and tracks the best run.
- Pick one of three, four times. The three share a rarity. From the second pick, one comes from a family already in the squad when that rarity has one.
- After each fight that doesn't end the run, win or lose, one troop may be swapped for one of three. Pressing two squad troops swaps their places.
- 7 wins or 3 losses ends a run. Rivals are drafted by the same rules, and a loss meets the same rival again. Everyone fights without gear or skill levels: the squad at level 20, rivals from 9 levels below to 8 above.
- Picks, offers and rivals come from the run's seed, so closing the game never rerolls them. Leaving a fight by closing the game does not count as a loss. It pays nothing, so this is accepted.
- Draft fights count in total battles won and lost, like duels do.
- **Balance:** 250 simulated runs each. Random picks averaged 3.5 wins and cleared 8%. A simple bot that picks by stats and family averaged 4.9 and cleared 30%. The first curve (-5 to +5) lost the opening fight too often.
- Tests: `draft_test.gd`, `draft_screen_test.gd`. `capture.py screens --only draft` shows all four views.

## Iteration 3: The Silent Bell (campaign story)

**Why:** 40 stages and 77 characters had no story. Players split into readers and skippers, and a skip button works best next to an archive that can always be reread. Forced dialogue drew complaints in Wuthering Waves. [Skip versus read](https://hostedgg.com/blog/gacha-story-skip-vs-read-culture), [Escapist on Wuthering Waves](https://www.escapistmagazine.com/wuthering-waves-story-skip-function-cant-come-soon-enough/)

**Pitches:** users can now follow a story through the campaign (picked); users can now earn stage stars; users can now choose their path through the Ascent.

- 16 scenes, 4 per chapter, 90 lines, all original: the Vesper Spire's evening bell was taken apart, the sun stopped setting, and each chapter boss holds a piece. It also explains why each boss joins you, and why the Spire goes up forever.
- A scene plays once, before the fight or after the win. Click, Space or Enter goes on; Skip or Esc ends it. With Reduce effects on, text appears at once.
- **Index, Chronicle** lists every scene, opens those whose stage is reached or cleared, and marks unread ones. Existing saves can read everything they already passed. A scene they haven't seen also plays when they next fight its stage.
- Scenes are `StorySceneData` in `data/story/`, spoken by existing troops with their own art. The save gains `story_seen`.
- Leaving the results through Team or Troops skips the closing scene. It stays marked New.
- Tests: `story_test.gd`, `story_screen_test.gd`. `capture.py screens --only story`.

## Iteration 4: Stage medals (cut)

Three optional goals per stage, no rewards. **Cut by the user on review:** the game is hard as it is, and the campaign should stay as it was. The code, content, two achievements and save key are gone. Saves that hold `medals` still load; the key is dropped on the next save.

## Iteration 5: The Dark Stair

**Why:** an Ascent run only asked for a boon every third floor; the floors between had no choice. Slay the Spire's elites work because each is a planned risk for a lasting power-up, and guides warn that a route that is always best is no choice. [Slay the Spire notes](https://saschb2b.github.io/game-mechanics/games/slay-the-spire/), [route design](https://www.seeles.ai/resources/blogs/how-to-build-branching-encounter-maps-for-an-original-game-inspired-by-slay-the-spire-with-ai)

**Pitches:** users can now risk a harder stair for an extra boon (picked); users can now share a team as a code; users can now play a weekly rule set.

- Floors 1, 4, 7 and so on (the first after each regular boon, never a boss floor) have two ways up. The **Main Stair** is the usual fight. The **Dark Stair** has enemies 20 levels higher, and a win gives a boon pick at once.
- The level and win chance update when you switch stairs. Losing on either ends the run.
- **Balance:** simulated runs with 3 teams at levels 28 and 40. Never taking it ended at floor 10.8 on average, always taking it at 11.0, and taking it only at 80% odds or better at 14.1. At +6 to +14 levels, always taking it won outright, so those were dropped.
- **Income side effect:** the stair pays nothing extra, but deeper runs reach more one-time first-clear crystals and make the weekly floor-12 bonus easier to earn. The user is fine with this.
- No save change. Tests added to `ascent_test.gd` and `spire_screen_test.gd`. `capture.py screens --only stairs`.
