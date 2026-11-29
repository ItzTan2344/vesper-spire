# 005: Battle attack effects

- **Date:** 2026-11-25
- **Status:** approved (2026-11-25)
- **Asked by the user:** Give attacks and abilities simple, original effects with more impact.

## Decisions

- The user approved the Index and prioritized battle effects while the bot playtest stays queued.
- With creative direction delegated, use a quick blade trail for basics, arcing elemental bolts for offensive skills, and rising ward rings for friendly targets. Passives use the same targeting cues. Follow playback speed and honor Reduce Effects.

## Changes

- Battle playback in `scenes/battle/battle.gd` uses `scenes/battle/attack_effect.gd` for basic strikes, skills and passives. The existing elemental icons and palette supply the art.
- Added a battle scene test for multiple targets, friendly and hostile cues, and Reduce Effects. The headless suite, lint, format and normal startup passed. Inspected rendered footage of hostile and friendly abilities. Forcing the recording to stop mid-battle produced a resource-in-use message at shutdown.

## Active ability refinement

- User feedback limited this pass to active abilities. Each cast opens one six-point seal at its source. At release, each target gets a short elemental flourish: ember shards, water ripples, leaves, light rays, or dark crescents. The extra tenth of a second gives the windup room at normal speed.
- Extended the battle scene test to cover one seal per cast and the exclusion of basics and passives. Visually checked offensive and supportive casting in a rendered exhibition battle.
