# 049: Defeat-to-rematch flow and encounter art

- **Date:** 2026-12-16
- **Status:** approved (2026-12-16)
- **Asked by the user:** Improve the defeat-to-rematch flow first. Delegate encounter art and design to Gemini 4 Neon at medium effort on a separate branch in the same update.

## Decisions

- Show the first allied knockout, its formation slot, and the round on retryable defeats. Report an observation from the fight instead of inferring the cause of the defeat.
- Use the existing team advisor for the current stage. Name formation slots and explain a change to Front when applicable. Preview the win estimates and apply the suggested team only when the player confirms the rematch.
- Keep a plain Retry option. Use the existing mode restrictions for retrying.

## Changes

- On a retryable defeat, the combat report identifies the first allied knockout and offers Suggest Team alongside Retry.
- The rematch dialog names the stage and proposed formation, compares estimated win chances, and explains who takes Front when that slot changes. Use team & retry saves the lineup and starts the same stage.
- The Misty Ford scene test covers opening and cancelling the suggestion, confirming it, and starting a rematch with the saved team. Reviewed muted screenshots of both screens at 1280×720.
- The rematch changes passed `python tools/verify.py` with 416 tests, clean lint and formatting, content validation, and navigation smoke.

## Encounter art branch

- Gemini 4 Neon completed the art pass on `t3/pale-saint-art` at `1dc7744`. The user approved it for merge.
- Pale Saint's portrait now frames the halo with moonlit chapel arches and stained glass. Boss rows and previews show the recruitable troop and first-clear reward. The troop can be inspected from that preview, including its stats and full skill kit.
- Each of the 12 Ascent boons has its own icon, including crossed swords for Duelist and an eye for Keen Eye. Boon effects and encounter balance are unchanged.
- The art branch passed its full gate with 417 tests and six Stages and Spire layout checks across three aspect ratios.
- During merge review, off-screen rendering found that the stage and troop previews competed for modal focus, clipping the troop dialog's Close button. The stage preview now hides while the scrollable troop details are open and reappears when they close. Verified the open and close flow off-screen at 1280×720, 1280×960, and 1706×720.
- Chapter arena silhouettes and Colossus battle-card sizing were deferred.
