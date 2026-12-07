# 040: Auto-improve feature run

- **Date:** 2026-12-07
- **Status:** done, awaiting user approval
- **Asked by the user:** Follow `loop/loop-v2.md` and improve the game in ways I like.

## Decisions

- Branch `auto-improve`, reset to `main` at `76e06be` (it held no unmerged work). All iterations go in this update, like 036 and 037.
- No subagents.
- Baseline: `python tools/verify.py` on `76e06be`: 377 tests passed. (The first baseline run overlapped my first edits, so its content and smoke steps failed on half-written files; the gate was re-run clean after iteration 1.) Each iteration below passed the full gate before its commit; the suite ends at 405 tests.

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

### Iteration 2: the weekly Colossus Trial (bold change #1)

- Before: after the campaign, the Tower and the Ascent were the only endgame, and both are "win or lose". Nothing asked how *strong* a team is, and there was no weekly target.
- Sources: the [Idle Moon Rabbit world boss guide](https://www.appgamer.com/idle-moon-rabbit-afk-rpg/world-boss-guide) (an immortal boss in a timed fight, scored by damage dealt) and [Prydwen on Counter:Side's Danger Close](https://www.prydwen.gg/counter-side/guides/danger-close) (a rotating boss with a seasonal twist). A [critique of rotating score bosses](https://criticalvideogamestudies.com/?p=5226) warns against nerfing the player to make a boss harder, so the Trial keeps the player's team as it is.
- Pitches
  - Users can now fight a new giant boss every week and chase a damage record.
  - Users can now rewatch their recent battles.
  - Users can now see a finishing-blow effect on knockouts.
- Picked the Trial: a new mode with a weekly reason to come back, built from existing parts.
- Default (mine): the **Colossus Trial** is a third tab on The Spire (Tower, Ascent, Trial), so it opens with the Spire. Each week (the Ascent's 7-day week) one Legendary, in id order, fights alone in the Front slot at level 40 with ×15 HP (`trial_level`, `trial_hp_mult` in `data/spire.tres`). The score is the HP it lost before round 20. Calibration: level-60 Legendary teams deal 42-86% of its HP, so felling it is a real goal.
- Default (mine): **no rewards** and unlimited attempts. Rewards would be an economy call. A trial is not counted as a won or lost battle, so it doesn't feed missions or the win rate.
- Default (mine): the tab shows the boss on the troop showcase card with its level, HP and the elements it is weak to, the best score this week, the all-time record and the days until the next boss. The battle ends on "Trial Over" (or "Colossus Felled!") with the damage dealt and whether it is a new weekly best or all-time record. The rewards card is hidden. Continue returns to The Spire.
- Save: `trial_week`, `trial_best`, `trial_record` (older saves load with 0). `StageData` gains `trial_week` and `hp_mult` (runtime only, like `spire_floor`); `StageFlow.enemy_team` applies `hp_mult`, so every caller (battle, retry, sims) gets the same boss.
- `battle.gd` was at the 1,000-line cap: `_mvp_text` moved to `BattleReport.mvp_text`, which made room for the Trial result.
- Two achievements use the record: Giant's Bane (25,000) and Colossus Breaker (100,000).
- Tests: `tests/meta/trial_test.gd` (7) and `tests/scenes/trial_screen_test.gd` (2). `tools/capture.gd` shoots the Trial tab, a Trial battle and its result.

### Iteration 3: Auto-Gear

- Before: every gear drop had to be fitted by hand, troop by troop and slot by slot, in the Troops screen. Swapping a team meant redoing it.
- Sources: [Top Troops' auto-equip help page](https://socialpoint.helpshift.com/hc/en/27-top-troops/faq/4561-how-does-the-auto-equip-feature-work-in-gear) (the Auto button equips the highest rarity and level of each gear type) and the [HostedGG piece on the gacha QoL arms race](https://hostedgg.com/blog/gacha-quality-of-life-arms-race-culture) (re-equipping when switching teams is the chore players complain about). A [SWGOH forum thread](https://forums.ea.com/discussions/swgoh-strategy-and-tips-en/add-an-auto-upgrade-button/4201441) warns that automation can take resources a player was saving, so benched troops are never stripped and there is an Undo.
- Pitches
  - Users can now equip their whole team's best gear in one click, and undo it.
  - Users can now rewatch their recent battles.
  - Users can now see a finishing-blow effect on knockouts.
- Picked Auto-Gear: it removes the most repeated chore in the meta loop.
- Default (mine): `Upgrades.auto_gear` (pure) ranks pieces by tier, then enhancement level (ties keep the worn piece). The highest-level team troop picks first (ties go to the Front), one piece per slot, so a strong troop collects a whole tier and its set bonus. Only free gear and gear already on the team moves; benched troops keep theirs.
- Default (mine): the Team screen has an Auto-Gear box above the family bonuses: the button, Undo (restores each team troop's previous gear) and a note with the number of slots changed and the team's HP, ATK, DEF and SPD change. If nothing would change it says so. Undo lasts until the screen is left.
- Not done: a Hub "better gear available" badge (needs a dry run of the plan; an idea for later).
- Tests: `tests/meta/auto_gear_test.gd` (4) and `tests/scenes/auto_gear_screen_test.gd` (2). `tools/capture.gd` gives the capture save one of each gear piece and shoots the Team screen after Auto-Gear.

### Iteration 4: a finishing blow

- Before: the knockout that won (or lost) a battle looked like any other knockout: a burst, a shake, then the results panel. The climax of every fight passed without a beat.
- Sources: the 035 run's own "ideas for next time" (a finishing-blow effect on KOs) and the [Outlook Respawn piece on game UI feedback](https://respawn.outlookindia.com/amp/story/gaming/gaming-guides/ui-and-ux-in-games-building-menus-huds-and-feedback-systems) (the outcome needs a stark moment, and juice needs a reduced option). [Gacha second-screen culture](https://hostedgg.com/blog/gacha-auto-battle-second-screen-culture) notes players glance back at auto battles for the payoff, so the end should be the loudest beat.
- Pitches
  - Users can now see a finishing blow: the last knockout bursts into speed lines and shards with a FINISH! stamp.
  - Users can now rewatch their recent battles.
  - Users can now see a Hub badge when better gear is available for their team.
- Picked the finishing blow: every battle that ends in a wipe gets it, Trial kills included.
- Default (mine): `FinishingBlow` (`scenes/battle/finishing_blow.gd`). `final_death` finds the DEATH that wiped out the losing side; a battle that ends on the round cap has none. On that knockout the screen flashes, dims, and 22 speed lines and a ring burst from the fallen card, 12 shards fly off and fall, and a tilted stamp drops in: gold FINISH! for a win, red FALLEN for a loss. 1.2 s, then the results. With Reduce Effects on, only the stamp fades in (0.7 s). Skip jumps past it.
- `battle.gd` stays at the 1,000-line cap: the hook is one `if` in the DEATH case, and `FinishingBlow.play` reads the winner and Reduce Effects itself.
- Tests: `tests/scenes/finishing_blow_test.gd` (3): the final knockout of a wipe, none on a round-cap end, and the stamp, shards and the calm variant.

### Iteration 5: stability and discoverability

- Self-review of iterations 1-4 found two issues, both fixed:
  - **Undo after a team change** could strip gear from a troop that joined after the Auto-Gear. Changing a slot or loading a preset now drops the Undo and its note (a swap keeps it; the members are the same). Test: `auto_gear_screen_test.gd > test_changing_the_team_drops_the_undo`.
  - **The Trial was hidden** behind a tab. The Hub's The Spire tile now shows a badge ("A new Colossus waits in the Trial") once the Spire is open and the week's Colossus has not been challenged. Test: `trial_test.gd > test_the_spire_tile_flags_an_unchallenged_colossus`.
- Docs: `scenes/README.md`, `scripts/README.md`, `data/README.md`, `IMPROVE_LOG.md` and the Updates index cover the run.
- Not verified: keyboard and gamepad focus on the new Trial tab and Auto-Gear box; the 4:3 and 21:9 layouts of the Achievements grid and Trial tab were checked only by the existing aspect test, not by eye. The Trial's boss list is the Legendaries in id order, so adding a Legendary mid-week can change that week's boss (scores already saved stay).

## Needs user decision

- **Achievement rewards:** crystals or a title per achievement. Adds income.
- **Colossus Trial rewards:** for example crystals by damage tier, once a week. Adds income.
