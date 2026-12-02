# 035: Skill effects overhaul

- **Date:** 2026-12-02
- **Status:** in progress
- **Asked by the user:** Follow `loop/loop-v2.md` and improve the game. Troop ability effects (VFX) look lackluster and stale, so focus the loop on them.

## Decisions

- Branch `auto-improve` from `7d6a368`. All five iterations go in this update, as in earlier loop runs.
- Baseline `python tools/verify.py` on `7d6a368`: 331 test cases, import, lint, content and smoke passed. The only failure was formatting on the new uncommitted capture tool, fixed before the first commit.
- Update 034 is still awaiting approval. It only changed the GitHub overview, so this run doesn't touch it.
- New dev tool `tools/vfx_capture.tscn` renders troop active skills in the real battle screen and saves five frames per cast. Every iteration's visual check uses it.

## Changes

### Iteration 1 · Skills take the shape of what they hit

- Played and captured every troop's active skills. Effects were picked only by element, so every Water skill looked alike. "Squall Barrage" (all enemies) and "Vortex Piercer" (lowest HP) both fired the same fan of bolts. Multi-target skills just repeated the single-target bolt once per target.
- Sources: Riot's [Clarity in League](https://www.leagueoflegends.com/en-gb/news/dev/clarity-in-league/) and the [Faction Packed autobattler effects case study](https://justiceshultz.pages.dev/portfolio-FactionPackedCombatPresentation). Both say a skill should read by shape, with its area shown on the ground. Recolours alone don't work.
- Pitches
  - Users can now tell what a skill targets from how its effect travels.
  - Users can now see each status on a troop as a lasting effect on its card.
  - Users can now see a signature finisher when a Legendary troop casts Skill 2.
- Picked the first. It changes every active skill in every battle.
- Default (mine): the delivery comes from the skill's target type, with no new data field. Single enemy keeps the existing element strike. Lowest-HP enemy locks a reticle on during the windup, then fires one piercing line with an X cut. Random enemies get three staggered shots per target, each on its own arc. All enemies get a ground ring under every target, then a blow on each target that doesn't come from the caster: Fire meteor, Water geyser, Nature cyclone, Light sky pillar, Dark rift with spikes. Hits ripple target by target. Row skills send a tall crescent wave from the caster through the column.
- Default (mine): cast time now depends on the delivery so wide skills read at 1x. Strike 0.54 s (unchanged), execute 0.62 s, row 0.66 s, barrage 0.7 s, storm 0.78 s. The cut-in banner uses the same time. Sky effects start below the top HUD. Reduce Effects behaves as before: no effects drawn.
- `scenes/battle/attack_effect.gd`: `Delivery`, `delivery_for`, `cast_time` and the five delivery draws. `scenes/battle/battle.gd`: picks the delivery and target order per cast. New `tests/scenes/skill_vfx_test.gd` covers the mapping, cast time and per-target order. (`battle_screen_test.gd` is at the 20-test lint cap.)
- Visually checked meteor, geyser, cyclone, pillar, execute, barrage and column casts in rendered captures.

### Iteration 2 · Statuses you can see from across the arena

- In a running battle, a burning, stunned or buffed troop looked the same as a healthy one. The only sign was a 13 px badge at the portrait's corner, so Stun and Burn landings were easy to miss.
- Source: the same Riot clarity guidance. Lasting states need a readable silhouette on the unit, with the exact numbers in the UI.
- Pitches
  - Users can now see each status on a troop as a lasting animated effect on its card.
  - Users can now see a signature finisher when a Legendary troop casts Skill 2.
  - Users can now see passives fire with their own effect, not a shared gold pulse.
- Picked lasting statuses. They shape how the player reads every turn after a status lands.
- Default (mine): a new `StatusAura` layer on battle cards. Burn: flames lick up both side edges with a warm rim and rising embers, leaving the stats and HP bar clear. Stun: three stars orbit over the head. Buffs: rising chevrons on the left edge, tinted by stat (ATK orange, DEF blue, SPD green). Debuffs: sinking chevrons on the right edge. DEF Up adds a pulsing shield rim, and DEF Down adds frame cracks. The badges stay as the exact readout. Reduce Effects keeps the badges only.
- First try put the flames along the bottom edge. They covered the HP bar, so they moved to the sides.
- `scenes/battle/status_aura.gd` (new), `scenes/battle/troop_card.gd`. The test is in `tests/scenes/skill_vfx_test.gd`. `tools/vfx_capture.tscn -- <dir> --statuses` renders every status.
