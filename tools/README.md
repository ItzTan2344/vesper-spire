# tools/

Run these scripts from the project root with Python 3. Godot runs use disposable user data and
silent audio (`--audio-driver Dummy`). Only `playtest.py visual` opens a window.
Install `gdtoolkit==4.5.0` in the Python environment that runs the lint and format checks.
Set `GODOT_PATH` to override the default Godot 4.7.2 console executable.
[Default paths](../AGENTS.md#tools)

The verification and playtest wrappers return 0 on success and 100 on check failure.
Argument parsing errors return 2. See the stage guide for the individual stage tool exit codes.
[Stage tuning and creation](stage_tuning%26creation/README.md)

| Command | What it does | Time |
|---|---|---|
| `python tools/verify.py` | **The gate before a commit.** Runs check.py, then content validation, then the smoke playtest. Prints one line per step with its time | ~2.5 min |
| `python tools/verify.py --fast` | The same without the test suite and smoke | ~10 s |
| `python tools/check.py` | Import, all gdUnit4 tests, gdlint, gdformat (scripts, tests, scenes, tools). Lint runs in parallel with Godot | ~2.3 min |
| `python tools/check.py --tests res://tests/battle` | Runs only one test folder or file | varies |
| `python tools/check.py --skip-tests` | Import, lint and format only | ~5 s |
| `python tools/validate.py refs` | Checks literal `res://` file references in project GDScript, scene, resource and project files. Generated reports, addons, directories and dynamic paths are excluded. Pure Python | <1 s |
| `python tools/validate.py content` | Runs refs, then Godot loads the content resources and checks catalog links, IDs, stage data and banner rules | ~1 s |
| `python tools/validate.py save [PATH]` | Checks a save JSON with the game's own loader rules. With no path it checks the real save in `%APPDATA%\Godot\app_userdata\Vesper Spire\`. It reads a copy and never changes, renames or backs up the file | ~1 s |
| `python tools/playtest.py` | Bot accounts play the whole campaign (4 strategies × 20 seeds). Writes `reports/playtest.md` and `reports/playtest.json`. Use `--first-seed 7 --seeds 1` to replay seed 7 across the four strategies | minutes |
| `python tools/playtest.py smoke` | Runs the scene test suites and walks the real Hub, battle, results, Back and Quit | ~20 s |
| `python tools/playtest.py visual --first-seed 0` | Rendered replay with screenshots in `reports/`. Needs a display | minutes |
| `python "tools/stage_tuning&creation/sim.py" stage_10 [--team a,b,c,d] [--ref ...] [--swap old=new] [--search] [--json]` | Win rates for one stage | seconds |
| `python "tools/stage_tuning&creation/tune.py" audit\|pacing\|<stage_id> ...` | Audit reference bands, check pacing, or tune one stage ([stage guide](stage_tuning%26creation/README.md)) | ~2 s–30 s+ |
| `python "tools/stage_tuning&creation/find_ref.py" <stage_id> [--level N] [--swap ...] [--pool ...] [--json]` | Finds in-band non-Legendary reference teams for a stage | seconds |
| `python "tools/stage_tuning&creation/scaffold_stage.py" stage\|chapter ...` | Generates valid stage `.tres` or 10-stage chapter skeletons | instant |
| `python "tools/stage_tuning&creation/edit_stage.py" <stage_id> [--level N] [--swap ...] [--ref ...] [--dry-run]` | Safely edits an existing stage `.tres` with resource validation | instant |
| `python tools/build_theme.py` | Rebuilds `scenes/ui/theme.tres` | instant |

Run Godot `--import` once in a fresh checkout or worktree before validate.py or smoke.
check.py and verify.py do this for you.

The `*_run.gd`, `playtest_*.gd` and `capture.*` files are the Godot halves of these scripts.
Run them through the Python wrappers, not on their own.
