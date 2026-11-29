# tools/

Headless helper scripts. Run them from the project root with Python 3. Every Godot run is
headless and silent (`--audio-driver Dummy`) and uses a throwaway user-data folder, so your real
save is never touched. The only exception is `playtest.py visual`, which opens a window, still
with no audio. Set `GODOT_PATH` to use a different Godot console exe. Exit codes: 0 = pass,
100 = a problem was found, 2 = bad input.

| Command | What it does | Time |
|---|---|---|
| `python tools/verify.py` | **The gate before a commit.** Runs check.py, then content validation, then the smoke playtest. Prints one line per step with its time | ~2.5 min |
| `python tools/verify.py --fast` | The same without the test suite and smoke | ~10 s |
| `python tools/check.py` | Import, all gdUnit4 tests, gdlint, gdformat (scripts, tests, scenes, tools). Lint runs in parallel with Godot | ~2.3 min |
| `python tools/check.py --tests res://tests/battle` | Runs only one test folder or file | varies |
| `python tools/check.py --skip-tests` | Import, lint and format only | ~5 s |
| `python tools/validate.py refs` | Finds every `res://` path in `.tres`, `.tscn`, `.gd` and `project.godot` that points at nothing. Pure Python, no Godot | <1 s |
| `python tools/validate.py content` | Runs refs, then Godot loads every `data/` resource and checks catalog references: troop family, rarity, role, art and skills; stage enemies, affix slots, reference team and drops; duplicate ids; banner pool and rates | ~1 s |
| `python tools/validate.py save [PATH]` | Checks a save JSON with the game's own loader rules. With no path it checks the real save in `%APPDATA%\Godot\app_userdata\Random Troops\`. It reads a copy and never changes, renames or backs up the file | ~1 s |
| `python tools/playtest.py` | Bot accounts play the whole game (4 strategies x 20 seeds). The report goes to `reports/playtest.md` | minutes |
| `python tools/playtest.py smoke` | Runs the scene test suites and walks the real Hub, battle, results, Back and Quit | ~20 s |
| `python tools/playtest.py visual --first-seed 0` | Rendered replay with screenshots in `reports/`. Needs a display | minutes |
| `python tools/sim.py stage_10 [--team a,b,c,d] [--swap old=new] [--search]` | Win rates for one stage | seconds |
| `python tools/tune.py pacing` / `tune.py <stage_id> ...` | Stage balance against both difficulty tests (`-h` lists the options) | ~30 s+ |
| `python tools/build_theme.py` | Rebuilds `scenes/ui/theme.tres` | instant |

Run Godot `--import` once in a fresh checkout or worktree before validate.py or smoke.
check.py and verify.py do this for you.

The `*_run.gd`, `playtest_*.gd` and `capture.*` files are the Godot halves of these scripts.
Run them through the Python wrappers, not on their own.
