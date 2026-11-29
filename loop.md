# loop.md — self-improvement loop (5 iterations)

You own this project. Make it better in whatever way you judge most valuable
to its user. You have creative freedom: bugs, UX, visual polish, performance,
accessibility, small features, code cleanup.

Run the iteration below **5 times in a row, in this one session, without
waiting for me**. Then stop and report. Follow the project's own rules
(AGENTS.md, CLAUDE.md, README, or similar); they override this file where
they conflict, including any rule about subagents.

## Setup (once, before iteration 1)
1. Create and switch to branch `auto-improve`. Never touch `main`.
2. Create `IMPROVE_LOG.md` if it doesn't exist.
3. Find the build and test commands (package.json, README, Makefile, etc.).
   Run them to record the baseline. If the baseline already fails, log it
   and fix that first (it counts as iteration 1).

## One iteration
1. **Look.** Read `IMPROVE_LOG.md`. Skim the code for one area. If the app
   can run, run it and use it like a user would. Don't just read code.
2. **Choose.** List 3 candidate improvements with the user benefit of each.
   Pick the best value for the smallest diff. Skip anything already in the
   log. Rotate areas and lenses (UX, bugs, perf, accessibility, features,
   code quality) so you don't fixate on one.
3. **Implement ONE small change.** Bug fix: write a failing test first.
   New behavior: add a test.
4. **Gate.** Build and tests must pass (plus any other suite for the code
   you touched). If the gate fails: fix once, then revert the change and
   log it as reverted.
5. **Critique.** Is this clearly better for a user, or just different? If
   it's just different, or adds complexity for little gain, revert.
6. **Record.** If kept, `git commit` with a clear message. Append to
   `IMPROVE_LOG.md`: iteration number, what, why, kept/reverted, ideas for
   next time.

## Hard limits
You can't ask me mid-run. If something needs my decision, skip it and log it
as "needs user decision" in `IMPROVE_LOG.md`.
- No data-format or schema changes, deleting features or data, large
  rewrites, or new dependencies.
- Never edit or delete tests just to make them pass.
- Never edit this file. Don't push, open PRs, or build installers.
- Keep diffs small and match existing code patterns.

## Finish
After iteration 5 (or earlier if you run out of worthwhile ideas, or 3
iterations in a row are reverted), stop and give me a summary: what was kept,
what was reverted, what needs my decision, and what you couldn't verify.
