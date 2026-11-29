# Improvement log

Ideas the auto-improve loop (`loop.md`) carries from one run to the next. The
record of each run is its numbered file in `Updates/`.

## Needs user decision
- **Greedy bot stall on 3-10** (seed 16, attempt limit), so `playtest.py` exits 100 at 79/80. Update 013 accepted it on purpose. Decide whether to keep it or ease 3-10 for greedy players (a balance change).

## Ideas for later
- ~~**Stages screen overflows at 1280 px** (from the 014 visual run): each row's third button and the top-right currency bar are cut off at the right edge. Game Designer lane.~~ **Done** in 95b59d0.
- Full per-troop battle breakdown (damage, healing, taken, KOs) behind a button on the results panel. `BattleStats` already has the data.
- Show family names in the Team picker without crowding it (Game Designer).
- Open the next fight from the Hub hint while keeping the stage preview (Game Designer).
- A stage power estimate (your team versus the stage) on the Stages screen.
- ~~**Settings speed buttons** (Bug Fixer, confirmed): 2x and 3x can both look pressed because they have no shared `ButtonGroup`. The fix is about 2 lines in `scenes/settings/settings.gd`. Waiting for Game Designer's OK.~~ **Done** in 95b59d0.
- **Stop tracking `tools/__pycache__/`:** `git rm --cached` it and add `__pycache__/` to `.gitignore`. That's a shared file, so it needs the team's OK. The tools no longer rewrite the `.pyc` either way.
- **Point AGENTS.md at `tools/verify.py`** as the one-command gate, and at `tools/README.md` (shared file, so it needs the user's OK).
