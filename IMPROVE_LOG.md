# Improvement log

Ideas the auto-improve loop (`loop.md`) carries from one run to the next. The
record of each run is its numbered file in `Updates/`.

## Needs user decision
- **Greedy bot stall on 3-10** (seed 16, attempt limit), so `playtest.py` exits 100 at 79/80. Update 013 accepted it on purpose. Decide whether to keep it or ease 3-10 for greedy players (a balance change).

## Ideas for later
- **Stages screen overflows at 1280 px** (from the 014 visual run): each row's third button and the top-right currency bar are cut off at the right edge. Game Designer lane.
- Full per-troop battle breakdown (damage, healing, taken, KOs) behind a button on the results panel. `BattleStats` already has the data.
- Show family names in the Team picker without crowding it (Game Designer).
- Open the next fight from the Hub hint while keeping the stage preview (Game Designer).
- A stage power estimate (your team versus the stage) on the Stages screen.
