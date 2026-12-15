# 042: Agent tools and headless capabilities

- **Date:** 2026-12-15
- **Status:** approved (2026-12-15)
- **Asked by the user:** Improve agent tools to save time and improve testing accuracy, and expand headless capabilities so agents can develop and verify their work while keeping the game window shut (on a branch off `main`).

## Decisions

- **Branching:** Branched off `main` as `update-042-agent-tools` as requested by the user.
- **Parallel test execution (`check.py` / `verify.py`):** Shard the full gdUnit4 run across independent headless Godot workers (splitting `battle`, `meta`, `scenes`, and `content` suites dynamically so new test files/folders are always picked up) after a single `--import`. Eliminate the duplicate `res://tests/scenes` run in `verify.py`, and run `validate.py content`, navigation smoke, `gdlint`, `gdformat`, and Python tool unit tests in parallel. (Implementation default.)
- **Stricter test diagnostics (`check.py`):** Flag `SCRIPT ERROR`, `Parse Error`, `FAILED` test cases, missing `Overall Summary`, and non-zero gdUnit4 orphan counts. Generic `ERROR:` lines are not flagged during tests because `player_save_test.gd` intentionally exercises corrupt-save `push_error()` paths. (Implementation default.)
- **Headless-first verification (`ui_audit.py`, `game_inspect.py`):** Provide pure `--headless` tools for UI layout/bounds/overlap/minimum-size auditing across multiple aspect ratios and for deterministic catalog, `BattleSim` trace, and scene node inspection with `--json` output. (Implementation default.)
- **Window-shut visual capture (`capture.py`):** When pixel rendering is genuinely needed (shaders, SVGs, card frames, VFX), run Godot off-screen (`--position -32000,-32000`, Windows `SW_HIDE` startup, `WINDOW_FLAG_BORDERLESS` + `WINDOW_FLAG_NO_FOCUS`, `--audio-driver Dummy`) with targeted screen/resolution/VFX filters and built-in pixel diffing (`capture.py diff`). (Implementation default.)
- **Scope:** Tooling, tests, and documentation only. No gameplay, balance, save format, or art changes.

## Changes

- **Faster, stricter test & verify pipeline (`tools/check.py`, `tools/verify.py`):**
  - Sharded full gdUnit4 execution across headless workers with per-worker disposable `APPDATA`/`XDG_DATA_HOME`.
  - Added `--changed` (git-diff targeted test selection), `--skip-import`, repeatable/comma-separated `--tests`, `--workers`, `--serial`, and `--json`.
  - Added gdUnit4 orphan-leak detection to `test_problems()`.
  - Updated `verify.py` to run `--import` once, eliminate the duplicate `res://tests/scenes` run, and run tests, `validate.py content`, navigation smoke, `gdlint`, `gdformat`, and `tools/test_tools.py` in parallel. Also added `--changed` and `--json`.
  - Full `python tools/verify.py` dropped from ~210–328s to **131s** while expanding coverage.
- **Headless UI layout auditor (`tools/ui_audit.py`, `tools/ui_audit_run.gd`):**
  - Loads any or all 11 game screens across configurable viewport sizes (`1280x720,1706x720,1280x960` by default) in pure `--headless` mode and checks viewport bounds, sibling button overlaps, minimum-size squeezes, and engine errors, with optional `--dump` and `--json`.
  - Verified: 33 checks (11 screens × 3 aspect ratios), 0 issues, ~5s.
- **Headless game/battle/scene inspector (`tools/game_inspect.py`, `tools/game_inspect_run.gd`):**
  - Pure `--headless` CLI with `--json` for `catalog` (summary, troops, stages, gear, boons, missions), deterministic `battle` runs (winner, per-unit HP/dealt/taken/healed/kills, optional `--trace` event log), and `scene` node/rect inspection.
- **Headless interactive UI flow driver (`tools/drive.py`, `tools/drive_run.gd`):**
  - Pure `--headless` CLI to drive arbitrary button clicks (`click:<label>`), scene assertions (`expect_scene:<name>`), text assertions (`expect_text`/`expect_no_text`), viewport resizes (`resize:<WxH>`), and UI dumps (`dump`) with `fresh`/`mid`/`endgame` save presets and `--json`.
- **Headless & off-screen performance benchmark (`tools/bench.py`, `tools/bench_run.gd`):**
  - Measures `BattleSim` throughput (`sim`, ~111 battles/s on `stage_10`), scene instantiate + first-frame times (`scenes`), and live off-screen 4v4 Legendary battle GPU frame times (`frames`, ~144 fps / 6.95ms avg at 1280×720) while keeping the window shut.
- **Window-shut off-screen capture & pixel diff (`tools/capture.py`, `tools/capture.gd`, `tools/vfx_capture.gd`, `tools/playtest.py`):**
  - Added off-screen window-shut launch helpers (`offscreen=True`, `hidden_startupinfo()`, borderless + no-focus flags) used by `capture.py` and `playtest.py visual`.
  - Added `--only` screen filtering, `--sizes` multi-resolution capture, and `duel` support to `capture.gd`.
  - Added `capture.py` wrapper (`screens`, `vfx`, `bot`, and `diff` with MAE/RMSE/changed % and visual diff PNGs).
- **Deeper validation & navigation smoke (`tools/validate.py`, `tools/validate_run.gd`, `tools/playtest_navigation.gd`):**
  - `validate.py` now supports `--json`, and `validate_run.gd` verifies all 11 `.tscn` scenes under `res://scenes/` load as `PackedScene`.
  - `playtest_navigation.gd` now also walks `Missions`, `The Spire`, and `Rival Duels` in addition to the existing screens.
- **Leftover cleanup (`tools/cleanup.py`):**
  - Dry-run by default (`--apply` to delete); scans and removes `reports/` artifacts, `__pycache__/`, untracked scratch/throwaway scripts (`tmp_*`, `scratch_*`, `debug_*`, loose root scripts, `*.tmp`/`*.bak`), orphan `.uid` files whose target was deleted, and stale `godot-*` OS temp dirs. Never touches git-tracked files or the player's real save. Supports `--only`, `--older-than-days`, `--check`, and `--json`.
- **Python tool unit tests & docs (`tools/test_tools.py`, `tools/README.md`):**
  - Added 7 fast pure-Python unit tests covering `check.py` log/orphan/shard parsing, `capture.py diff`, `validate.py refs`, and `--help` across all Python tools.
  - Updated `tools/README.md` with the new commands and flags.

### Verification

- `python tools/verify.py`: **ok in 131s** (import 13s, 407 gdUnit4 tests 0 errors / 0 failures / 0 orphans, content 180 data files + 11 scenes, smoke-nav 11s, gdlint, gdformat, 7/7 tool-tests).
- `python tools/ui_audit.py`: **ok** (33 checks, 0 issues).
- `python tools/game_inspect.py catalog`, `battle --stage stage_10 --seed 7`, `scene res://scenes/hub/hub.tscn`: **ok**.
- `python tools/capture.py screens --only hub --sizes 1280x720,1706x720` + `capture.py diff --fail-on-diff`: **ok** (2 PNGs off-screen, 0.00% diff).
- `python tools/bench.py sim --stage stage_10 --runs 50`, `scenes --screens hub,battle --runs 2`, `frames --frames 30`: **ok**.
- `python tools/drive.py --start hub --preset endgame --step "click:The Spire" --step "expect_scene:spire" --step "expect_text:Spire" --step "click:Back" --step "expect_scene:hub"`: **ok**.
- `python tools/cleanup.py` (dry-run) + `python tools/verify.py --fast` (8/8 tool tests): **ok**.
