# Improvement log

Ideas the auto-improve loop (`loop.md`) carries from one run to the next. The
record of each run is its numbered file in `Updates/`.

## Needs user decision
- **Greedy bot stall on 3-10** (seed 16, attempt limit), so `playtest.py` exits 100 at 79/80. Update 013 accepted it on purpose. Decide whether to keep it or ease 3-10 for greedy players (a balance change).

## Ideas for later
- ~~**Stages screen overflows at 1280 px** (from the 014 visual run): each row's third button and the top-right currency bar are cut off at the right edge. Game Designer lane.~~ **Done** in 95b59d0.
- ~~Full per-troop battle breakdown on the results panel.~~ **Done** in 015 (shown directly under the MVP line).
- Show family names in the Team picker without crowding it (Game Designer).
- Open the next fight from the Hub hint while keeping the stage preview (Game Designer).
- ~~A stage power estimate on the Stages screen.~~ **Done** in 015 as a Win ~N% chip on the next stage. It could also show on cleared stages for Repeat, but that needs a cache (an estimate costs ~70 ms per stage).
- ~~**Settings speed buttons** (Bug Fixer, confirmed): 2x and 3x can both look pressed because they have no shared `ButtonGroup`. The fix is about 2 lines in `scenes/settings/settings.gd`. Waiting for Game Designer's OK.~~ **Done** in 95b59d0.
- **Stop tracking `tools/__pycache__/`:** `git rm --cached` it and add `__pycache__/` to `.gitignore`. That's a shared file, so it needs the team's OK. The tools no longer rewrite the `.pyc` either way.
- **Point AGENTS.md at `tools/verify.py`** as the one-command gate, and at `tools/README.md` (shared file, so it needs the user's OK).
- A "suggest best team" button on the Team screen (015 candidate). It changes how players choose teams, so it may be a gameplay decision.
- A Repeat summary that says how many fights were lost (015 candidate).
- Mark which troops are on the active team in the Troops list, and keep the detail scroll position after an upgrade (Game Designer, 015).

