# tools/

Run these scripts from the project root with Python 3. Godot runs use disposable user data and
silent audio (`--audio-driver Dummy`). Only `playtest.py visual` opens a window.
Install `gdtoolkit==4.5.0` in the Python environment that runs the lint and format checks.
Set `GODOT_PATH` to override the default Godot 4.7.2 console executable.
[Default paths](../AGENTS.md#tools)

The verification and playtest wrappers return 0 on success and 100 on check failure.
Argument parsing errors return 2. See the stage guide for the individual stage tool exit codes.
[Stage tuning and creation](stages/README.md)

| Command | What it does | Time |
|---|---|---|
| `python tools/verify.py` | **The gate before a commit.** Runs check.py, then content validation, then the smoke playtest. Prints one line per step with its time | ~2.5 min |
| `python tools/verify.py --fast` | The same without the test suite and smoke | ~10 s |
| `python tools/check.py` | Import, all gdUnit4 tests, gdlint, gdformat (scripts, tests, scenes, tools). Lint runs in parallel with Godot | ~2.3 min |
| `python tools/check.py --tests res://tests/battle` | Runs only one test folder or file | varies |
| `python tools/check.py --skip-tests` | Import, lint and format only | ~5 s |
| `python tools/validate.py refs` | Checks literal `res://` file references in project GDScript, scene, resource and project files. Generated reports, addons, directories and dynamic paths are excluded. Pure Python | <1 s |
| `python tools/validate.py content` | Runs refs, then Godot loads the content resources and checks catalog links, IDs, stage data, banner rules, Spire tuning, boons and missions | ~1 s |
| `python tools/validate.py save [PATH]` | Checks a save JSON with the game's own loader rules. With no path it checks the real save in `%APPDATA%\Godot\app_userdata\Vesper Spire\`. It reads a copy and never changes, renames or backs up the file | ~1 s |
| `python tools/playtest.py` | Bot accounts play the whole campaign (4 strategies × 20 seeds). Writes `reports/playtest.md` and `reports/playtest.json`. Use `--first-seed 7 --seeds 1` to replay seed 7 across the four strategies | minutes |
| `python tools/playtest.py smoke` | Runs the scene test suites and walks the real Hub, battle, results, Back and Quit | ~20 s |
| `python tools/playtest.py visual --first-seed 0` | Rendered replay with screenshots in `reports/`. Needs a display | minutes |
| `python tools/spire_playtest.py [--seeds 8] [--first-seed 0] [--output PATH]` | Bot accounts finish the campaign, then climb the Tower and run Ascents. Writes raw measurements to `reports/spire_playtest.json`. Exit 100 on a campaign stall, but results are still written | minutes |
| `python tools/boon_sim.py [--team a,b,c,d] [--level N] [--floors 40,50] [--set "id=v1;v2"] [--json]` | Each Ascent boon's win-rate gain over no boon on Spire floors. `--set` tries new bonus values in memory only. Keep the no-boon win rate well below 100% or gains are hidden | ~1.5 min |
| `python "tools/stages/sim.py" stage_10 [--team a,b,c,d] [--ref ...] [--swap old=new] [--search] [--json]` | Win rates for one stage | seconds |
| `python "tools/stages/tune.py" audit\|pacing\|<stage_id> ...` | Audit reference bands, check pacing, or tune one stage ([stage guide](stages/README.md)) | ~2 s–30 s+ |
| `python "tools/stages/find_ref.py" <stage_id> [--level N] [--swap ...] [--pool ...] [--json]` | Finds in-band non-Legendary reference teams for a stage | seconds |
| `python "tools/stages/scaffold_stage.py" stage\|chapter ...` | Generates valid stage `.tres` or 10-stage chapter skeletons | instant |
| `python "tools/stages/edit_stage.py" <stage_id> [--level N] [--swap ...] [--ref ...] [--dry-run]` | Safely edits an existing stage `.tres` with resource validation | instant |
| `python tools/build_theme.py` | Rebuilds `scenes/ui/theme.tres` | instant |
| `Godot --audio-driver Dummy --path . res://tools/vfx_capture.tscn -- <out dir> [troop_id ...]` | Renders each troop's active skills in the real battle screen, five PNG frames per cast. Opens a window. Default: every troop. `--statuses`, `--passives` or `--battle` (a frame every 0.4 s of a Legendary battle) render those instead | ~1.5 s per skill |

Run Godot `--import` once in a fresh checkout or worktree before validate.py or smoke.
check.py and verify.py do this for you. Raw test commands are in the tests guide. [tests/](../tests/README.md)

## Lint and format

gdtoolkit's exes aren't on PATH, so call it through Python. check.py runs both.

- `python -m gdtoolkit.linter .` (config in `gdlintrc`, which excludes `addons/` and `.godot/`)
- `python -m gdtoolkit.formatter --check scripts tests scenes tools` (never format `addons/`)

## Bot playtest

- Prefer headless. If you must open a rendered window, mute it (`--audio-driver Dummy`). Never play sound out loud.
- `playtest.py` runs greedy, spread, minimal and seeded random accounts. Read `reports/playtest.md`
  for the summary and `reports/playtest.json` for stage attempts, farm battles, teams, income and
  spending. Exit 100 means a stall or error.
- `playtest.py smoke` loads sound silently and treats engine errors and warnings as failures.
- Before creating, editing or balancing stages, read the stage guide. [Stage guide](stages/README.md)

## MCP

`.mcp.json` declares `@coding-solo/godot-mcp@0.1.1` with `GODOT_PATH` set to the console
executable, using forward slashes.

The `*_run.gd`, `playtest_*.gd` and `capture.*` files are the Godot halves of these scripts.
Run them through the Python wrappers, not on their own.
