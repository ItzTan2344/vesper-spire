# tools/

Run these scripts from the project root with Python 3. Godot runs use disposable user data and
silent audio (`--audio-driver Dummy`). Use headless tools first. On Windows, capture.py, playtest.py visual and bench.py frames
launch the renderer on a temporary Win32 desktop without switching to it. If desktop creation
fails the tool stops. Other operating systems only use off-screen positioning and may take focus.
Install `gdtoolkit==4.5.0` in the Python environment that runs the lint and format checks.
Set `GODOT_PATH` to override the default Godot 4.7.2 console executable.
[Default paths](../AGENTS.md#tools)

The verification and playtest wrappers return 0 on success and 100 on check failure.
Argument parsing errors return 2. See the stage guide for the individual stage tool exit codes.
[Stage tuning and creation](stages/README.md)

| Command | What it does | Time |
|---|---|---|
| `python tools/verify.py` | **The gate before a commit.** Runs import, sharded gdUnit4 tests, gdlint, gdformat, refs + content/scene validation, navigation smoke, and Python tool tests in parallel. Supports `--fast`, `--changed`, `--json` | ~2 min |
| `python tools/verify.py --fast` | Import, lint, format, refs, content/scene validation and tool tests (skips gdUnit4 and smoke) | ~3 s warm |
| `python tools/verify.py --changed` | Targeted gdUnit4 suites for current git changes + lint, format, content and tool tests | varies |
| `python tools/check.py` | Import, sharded gdUnit4 tests, gdlint, gdformat (scripts, tests, scenes, tools). Flags engine errors and orphan leaks. Supports `--tests`, `--changed`, `--skip-import`, `--skip-tests`, `--serial`, `--workers`, `--json` | ~2 min |
| `python tools/check.py --tests res://tests/battle --skip-import` | Fast edit-test loop on one folder/file when no `class_name` or asset changed | ~10 s |
| `python tools/validate.py refs` | Checks literal `res://` file references in project GDScript, scene, resource and project files. Pure Python. Supports `--json` | <1 s |
| `python tools/validate.py content` | Runs refs, then Godot loads all `data/` resources and `scenes/` `.tscn` files and checks catalog links, IDs, stage data, banner rules, Spire tuning, boons and missions. Supports `--json` | ~2 s |
| `python tools/validate.py save [PATH]` | Checks a save JSON with the game's own loader rules (read-only copy). Supports `--json` | ~1 s |
| `python tools/ui_audit.py [--screens hub,battle] [--sizes 1280x720,1706x720,1280x960] [--dump] [--json]` | **Headless UI layout auditor.** Loads screens without a window and checks viewport bounds, button overlaps, min-size squeezes and engine errors | ~5 s |
| `python tools/drive.py --start hub --preset endgame --step "click:..." --step "expect_scene:..."` | **Headless UI flow runner.** Drives pointer taps, key presses, text entry, scene transitions, assertions, resizes and UI dumps without a window. Supports `--json` | ~2 s |
| `python tools/game_inspect.py catalog\|battle\|scene ... [--json]` | **Headless inspector.** Queries catalog data, traces a deterministic `BattleSim` (`--stage`, `--team`, `--enemies`, `--seed`, `--trace`), or dumps a scene's live node tree and rects | ~2 s |
| `python tools/bench.py sim\|scenes\|frames ... [--json]` | **Performance benchmark.** Measures `BattleSim` throughput (`sim`), scene load/first-frame times (`scenes`), and off-screen 4v4 Legendary battle GPU frame times (`frames`) with the window shut | ~3–6 s |
| `python tools/capture.py screens\|vfx\|bot\|diff ...` | **Window-shut off-screen visual capture & pixel diff.** Targeted screen/aspect captures (`--only`, `--sizes`), VFX captures, bot replays, and `diff` (MAE, RMSE, changed %, diff PNGs) | ~4 s+ |
| `python tools/audio/build_sfx.py [name ...]` | Rebuilds `assets/sfx/` from the recipes in that file and prints loudness, peak and harshness for each sound. Needs numpy, scipy and ffmpeg | ~7 s |
| `python tools/cleanup.py [--apply] [--only reports,cache,scratch,orphans,temp] [--check] [--json]` | **Leftover cleanup.** Dry-run by default; finds and safely removes `reports/` artifacts, `__pycache__`, untracked throwaway scratch scripts, orphan `.uid` files, and stale `godot-*` temp dirs | instant |
| `python -m unittest discover -s tools -p "test_*.py"` | Fast pure-Python unit tests for agent tools (also run by `verify.py`) | ~2 s |
| `python tools/playtest.py` | Bot accounts play the whole campaign (4 strategies × 20 seeds). Writes `reports/playtest.md` and `reports/playtest.json`. Use `--first-seed 7 --seeds 1` to replay seed 7 across the four strategies | minutes |
| `python tools/playtest.py smoke` | Runs the scene test suites and walks the real Hub, battle, results, side menu and Quit | ~20 s |
| `python tools/playtest.py visual --first-seed 0` | Rendered replay with screenshots in `reports/`. Needs a display | minutes |
| `python tools/spire_playtest.py [--seeds 8] [--first-seed 0] [--output PATH]` | Bot accounts finish the campaign, then climb the Tower and run Ascents. Writes raw measurements to `reports/spire_playtest.json`. Exit 100 on a campaign stall, but results are still written | minutes |
| `python tools/boon_sim.py [--team a,b,c,d] [--level N] [--floors 40,50] [--set "id=v1;v2"] [--json]` | Each Ascent boon's win-rate gain over no boon on Spire floors. `--set` tries new bonus values in memory only. Keep the no-boon win rate well below 100% or gains are hidden | ~1 min |
| `python tools/matchup_sim.py solo\|mixed\|comps [--level 20] [--seeds N] [--json]` | **Troop and comp balance.** `mixed`: each troop's mean win rate in random one-per-rarity teams, compared within its rarity. `comps`: one-per-rarity mono-family comps, family vs family. `solo`: 1v1 within a rarity (supports lose these by design). Every pairing is played from both sides; rows outside 45–55% are marked. Changing troop stats moves the stage gates, so run `tools/stages/tune.py audit` and `pacing` afterwards | ~5 s / ~1.3 min / ~35 s |
| `python "tools/stages/sim.py" stage_10 [--team a,b,c,d] [--ref ...] [--swap old=new] [--search] [--json]` | Win rates for one stage | seconds |
| `python "tools/stages/tune.py" solve --chapter N` | **Balance a whole chapter in one run**, then `tune.py apply` writes it. Run it in the background ([stage guide](stages/README.md)) | minutes |
| `python "tools/stages/tune.py" audit\|pacing\|<stage_id> ...` | Audit reference bands, check pacing, or tune one stage ([stage guide](stages/README.md)) | ~2 s–30 s+ |
| `python "tools/stages/find_ref.py" <stage_id> [--level N] [--swap ...] [--pool ...] [--json]` | Finds in-band non-Legendary reference teams for a stage | seconds |
| `python "tools/stages/scaffold_stage.py" stage\|chapter ...` | Generates valid stage `.tres` or 10-stage chapter skeletons | instant |
| `python "tools/stages/edit_stage.py" <stage_id> [--level N] [--swap ...] [--ref ...] [--dry-run]` | Safely edits an existing stage `.tres` with resource validation | instant |
| `python tools/build_theme.py` | Rebuilds `scenes/ui/theme.tres` | instant |

Run Godot `--import` once in a fresh checkout or worktree before validate.py or smoke.
check.py and verify.py do this for you. Raw test commands are in the tests guide. [tests/](../tests/README.md)

## Background resource limits

- Windows wrappers start Godot at below-normal priority. They share up to two engine slots across worktrees using the same temporary directory (one slot on machines with fewer than eight logical CPUs). A busy tool waits up to five minutes before reporting failure. Closing the lock file releases the slot automatically. Existing processes and the player launcher are untouched.
- An import needs all slots. Rendered work uses only the first slot, so only one capture, replay or frame benchmark runs at a time. Capture and visual replay use a 30 FPS limit. The explicit frame benchmark keeps the original timing.
- `--workers` can reduce test concurrency. `--serial` keeps gdUnit together. Other verification steps share the same Windows budget. Commands launched manually or from older branches do not participate.
- Cleanup ignores reports and temporary directories less than a day old. On Windows `--apply` refuses to run while an engine slot is occupied. Check the dry run first, particularly for scratch files and outputs from older tools.
- Use distinct explicit output paths for concurrent custom runs. Default captures include microseconds. The campaign and Spire summaries still use their documented filenames.

## Test a UI flow without a window

```powershell
python tools/drive.py --step dump --json
python tools/drive.py --step tap:Team --step expect_scene:team --step tap:RosterSearch --step fill:mist --step key:Tab --step dump
python tools/drive.py --step resize:1280x720 --step tap:1086,125 --step expect_scene:stages
```

The driver starts at the project viewport size. Use `tap` with the first enabled button matching a
label prefix, a control name or logical x,y coordinates. It sends events through Godot hit testing.
Follow taps with assertions because overlays or clipping can intercept them. The older `click` emits
a signal directly. `key` sends a single key to the viewport. `fill:` clears a focused LineEdit.
No OS keyboard, pointer or clipboard is used. Dumps and failed steps include visible focusable
controls with centers, disabled state and current focus (*). JSON includes node paths and labels.
Full verification exercises Team search, the side menu and keyboard navigation in the smoke-input step.

For pixels use `python tools/capture.py screens --only hub` or
`python tools/capture.py vfx --troops cinder_ghoul`. Running a scene directly bypasses isolation.

## Fast feedback while editing

- Run `python tools/verify.py --fast` after edits. It always validates project content and runs the Python tests. A matching import or style result is marked `cached`. Use `--fresh` to bypass reuse.
- `verify.py --changed` and focused `check.py` runs use the same cache. They rerun the selected gdUnit suites every time. When the script list and configuration are unchanged, small edits only run gdtoolkit on the edited scripts.
- The default `verify.py` and `check.py` always run a fresh import and full style checks. The parallel test limit is two processes, or one below eight logical CPUs. Scene suites split into two groups, or stay together under `--serial`.
- Cache entries live in `.godot/agent-cache/`. Inputs include project source and data, engine location, binary sizes and timestamps, imported files and gdtoolkit version for style checks. A changed or missing import artifact forces another import.
- For a single suite after import, use `python tools/check.py --skip-import --tests res://tests/battle/battle_sim_test.gd`. Reimport after adding classes or assets.
- For a stage, start with `python tools/stages/sim.py stage_10 --json`. Use `tune.py` for pacing and full-band checks. Data edits under `--changed` run content suites separately.
- `--workers` controls concurrent gdUnit processes. Each pacing or balance suite can use up to two simulation workers internally. Each suite gets its own report directory per run.
- Outcome-only runs use `BattleSim.run(false)`. Playback, inspection and the simulation benchmark still collect events. [Measurements and scope](../Updates/044-tool-speed.md)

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
