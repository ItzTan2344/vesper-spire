# 058: Inspect summon results

- **Date:** 2026-12-18
- **Status:** done, awaiting user approval
- **Asked by the user:** Continue the loop with comparison screenshots.

## Decisions
I chose to make pulled cards behave like featured cards and summarize the batch. Keep the existing preview and reveal order. No changes to pulls or saved history.

## Changes
Summon screen and banner tests.

The results header counts new troops, duplicates and the crystal payout for excess copies. The preview labels base stats because owned cards can include upgrades. A scrolling panel keeps the close button visible. A regression test opens a pulled card and checks skills, dialog height, retained results, balance and pull count.
