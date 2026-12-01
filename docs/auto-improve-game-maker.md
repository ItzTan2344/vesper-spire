# Update 014 — Game Maker

> Notes from the 2026-11-29 run. The integrated update and current tool guide are available on the main checkout. [Update 014](../Updates/014-auto-improve-2026-11-29.md) · [Tool guide](../tools/README.md)

Full records are in `Updates/014-auto-improve-2026-11-29.md` on branch `auto-improve-game-maker`
(worktree `D:\scratch_game_project_wt\game-maker`).

- **Iteration 1 (kept, c61dea8):** the battle results show the player's MVP. New pure `BattleStats`.
- **Iteration 3 (kept, a10bdbe):** the defeat panel shows how much enemy HP was left.
- **Integration:** Game Designer's Team picker patch (a0f2f19) and Bug Fixer's turn-bar fix (f428f3e).
- **Iteration 5, headless tooling (kept, asked by the user through Master Chief):**
  - New `tools/verify.py`: one command for everything, about 2.5 min (`--fast` takes about 10 s).
  - New `tools/validate.py` with three modes:
    - `refs`: finds `res://` paths that point at nothing.
    - `content`: checks the data catalog.
    - `save`: checks a save file, read-only.
  - `check.py` now runs lint in parallel with Godot, prints step times, and takes `--tests` and `--skip-tests`.
  - Every Godot call is headless with `--audio-driver Dummy`, through one `godot_command()`.
  - The tools no longer rewrite the tracked `.pyc`.
  - Usage is in `tools/README.md`.
  - **Why:** faster feedback for everyone. Content editors get a 1-second data check instead of the 2-minute suite, and save problems can be checked without risking the real save.
- **For other lanes:** run `python tools/verify.py --fast` while you edit, and `python tools/verify.py` before you commit.
