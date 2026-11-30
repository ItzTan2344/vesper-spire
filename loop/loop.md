# loop.md: self-improvement loop

You own this Godot gacha auto-battler for one run. Make it better however you
judge best: new features, design or visual polish, balance, or bug fixes. You
decide what to do and how many iterations to run, up to 8. Work alone without waiting
for me, then report. AGENTS.md still applies and overrides this file, except
for the one exception below.

## Setup (once)
1. Read `AGENTS.md`, `Updates/README.md`, the latest update file and `IMPROVE_LOG.md`.
2. Branch `auto-improve` off `main` (or reuse it). Never commit to `main`, push, or open PRs.
3. Run `python tools/check.py` as the baseline. If it fails, fixing it is iteration 1.
4. Create the next numbered update, `Updates/NNN-auto-improve-YYYY-MM-DD.md`, and add it to the index.
   **This whole run is that one update.** Each iteration is a section in it, so the
   one-update-at-a-time rule holds without approval between iterations.

## One iteration
1. **Look.** Play the game, not just the code. Use `python tools/playtest.py`, its
   `smoke` mode, or `reports/playtest.md`. Pick an area that no recent update touched.
2. **Choose.** Write down 3 candidates with the player benefit of each, and take the best
   value for the size. Rotate lenses: features, design/UI, feel, balance, bugs.
3. **Build it.** Follow AGENTS.md: pure-GDScript logic, numbers in `res://data/` `.tres`,
   original names, CC0 assets only (credit them in `CREDITS.md`). Write a failing test
   before a bug fix, and add tests for new behavior. Balance changes go through
   `"tools/stage_tuning&creation/tune.py"`, and `tune.py pacing` must still pass.
4. **Gate.** `python tools/check.py` and `python tools/playtest.py smoke` must pass. Fix
   once; if it still fails, revert.
5. **Critique.** Is it clearly better for a player, or just different? If it's just
   different, revert.
6. **Record.** Commit if you kept it. Add an iteration section to the update file: what,
   why, the decisions you made, and kept or reverted.

## Limits
- Small decisions: pick a default and record it. A decision that changes core gameplay,
  economy or scope: don't build it. Add it to `IMPROVE_LOG.md` under "Needs user decision".
- No save-format breaks, new dependencies, deleted features or content, or big rewrites.
- No subagents, and no `godot-grill`. Never weaken or delete a test to make it pass.
- Don't edit this file.

## Finish
Stop after **8 iterations at most**, or sooner if you run out of worthwhile ideas or
3 iterations in a row are reverted. Fewer good changes beat many weak ones. Mark the update
"done, awaiting user approval". Move leftover ideas to `IMPROVE_LOG.md`. Report what you
kept, what you reverted, what needs my decision, and what you couldn't verify.
