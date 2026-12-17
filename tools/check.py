"""Definition-of-done check: import, gdUnit4 tests, gdlint and gdformat, printing only problems.

  python tools/check.py                              # everything, sharded in parallel
  python tools/check.py --tests res://tests/battle   # one test folder or file
  python tools/check.py --changed                    # only tests affected by git changes
  python tools/check.py --skip-import --tests ...    # fast loop when no class_name/assets changed
  python tools/check.py --skip-tests                 # import + lint + format only
  python tools/check.py --json                       # machine-readable JSON output

gdlint and gdformat run in parallel with Godot. Full runs shard suites across headless workers.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
import importlib.metadata
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

sys.dont_write_bytecode = True
import tool_cache
from playtest import BACKGROUND, DEFAULT_ENGINE, ROOT, WORKERS, godot_command, run_process  # noqa: E402

GODOT = os.environ.get("GODOT_PATH", DEFAULT_ENGINE)
SUMMARY_RE = re.compile(
    r"Overall Summary:\s*(\d+)\s+test cases\s*\|\s*(\d+)\s+errors\s*\|\s*(\d+)\s+failures"
    r"\s*\|\s*(\d+)\s+flaky\s*\|\s*(\d+)\s+skipped\s*\|\s*(\d+)\s+orphans"
)
ANSI_RE = re.compile(r"\x1b\[[0-9;]*m")

LINT_STEPS = [
    ("gdlint", [sys.executable, "-m", "gdtoolkit.linter", "."]),
    ("gdformat", [sys.executable, "-m", "gdtoolkit.formatter", "--check",
                  "scripts", "tests", "scenes", "tools"]),
]


def run(command, env=None, timeout=900):
    started = time.monotonic()
    try:
        if env is not None:
            result = run_process(command, env, timeout)
        else:
            result = subprocess.run(command, cwd=ROOT, capture_output=True, text=True,
                                    encoding="utf-8", errors="replace", timeout=timeout,
                                    creationflags=BACKGROUND)
        code, log = result.returncode, result.stdout + result.stderr
    except (OSError, subprocess.TimeoutExpired) as error:
        code, log = 1, str(error)
    return code, ANSI_RE.sub("", log), time.monotonic() - started


def parse_summary(log):
    """Return dict of gdUnit4 summary counts, or None if not found."""
    match = SUMMARY_RE.search(log)
    if not match:
        return None
    keys = ("cases", "errors", "failures", "flaky", "skipped", "orphans")
    return dict(zip(keys, map(int, match.groups())))


def format_summary(counts):
    return (
        f"Overall Summary: {counts['cases']} test cases | {counts['errors']} errors | "
        f"{counts['failures']} failures | {counts['flaky']} flaky | "
        f"{counts['skipped']} skipped | {counts['orphans']} orphans |"
    )


def test_problems(log):
    """FAILED tests with their reports, script/engine errors, orphan leaks, and missing summary."""
    problems, keep = [], False
    for line in log.splitlines():
        if re.search(r"\bFAILED\b", line) and not line.startswith(("Statistics", "Overall")):
            keep = True
        elif keep and (not line.strip() or line.startswith(("Statistics", "Run Test Suite"))):
            keep = False
        if keep or re.match(r"^\s*(SCRIPT ERROR|Parse Error)", line):
            problems.append(line.rstrip())
    summary = parse_summary(log)
    if summary is None:
        problems.append("gdUnit4 never printed its Overall Summary (crash or parse error?)")
    elif summary["orphans"] > 0:
        problems.append(f"gdUnit4 reported {summary['orphans']} orphan node(s)")
    return problems


def discover_shards(root=ROOT):
    """Split res://tests into balanced shards, automatically including any new folders/files."""
    tests_dir = Path(root) / "tests"
    if not tests_dir.is_dir():
        return ["res://tests"]
    shards = []
    # Split heavy tests/content files individually so pacing_test and stage_balance_test run in parallel.
    for entry in sorted(tests_dir.iterdir()):
        if entry.is_dir():
            if entry.name == "content":
                files = sorted(entry.rglob("*_test.gd"))
                if files:
                    # Put pacing_test first so the longest shard starts immediately.
                    files.sort(key=lambda p: (0 if "pacing" in p.name else 1, p.name))
                    for f in files:
                        shards.append("res://" + f.relative_to(root).as_posix())
                else:
                    shards.append("res://tests/content")
            else:
                shards.append(f"res://tests/{entry.name}")
        elif entry.name.endswith("_test.gd"):
            shards.append(f"res://tests/{entry.name}")
    # Order heaviest suites first so thread pool scheduling minimizes tail latency.
    priority = {"pacing": 0, "meta": 1, "scenes": 2, "stage_balance": 3, "battle": 4}
    shards.sort(key=lambda s: next((v for k, v in priority.items() if k in s), 5))
    return shards or ["res://tests"]


def detect_changed_targets(root=ROOT):
    """Map uncommitted git changes to targeted res://tests paths. Returns (targets, changed_files)."""
    result = subprocess.run(
        ["git", "status", "--porcelain"], cwd=root, capture_output=True, text=True,
        encoding="utf-8", errors="replace"
    )
    if result.returncode != 0:
        return ["res://tests"], []
    changed = []
    for line in result.stdout.splitlines():
        if len(line) >= 4:
            path = line[3:].strip().strip('"')
            if " -> " in path:
                path = path.split(" -> ", 1)[1].strip('"')
            changed.append(path.replace("\\", "/"))
    targets = []

    def add(target):
        if target not in targets:
            targets.append(target)

    for rel in changed:
        if rel.startswith("tests/") and rel.endswith("_test.gd") and (Path(root) / rel).exists():
            add("res://" + rel)
        elif rel.startswith("tests/"):
            parts = rel.split("/")
            if len(parts) >= 2 and (Path(root) / "tests" / parts[1]).is_dir():
                add(f"res://tests/{parts[1]}")
        elif rel.startswith("scripts/battle/"):
            add("res://tests/battle")
        elif rel.startswith("scripts/meta/") or rel.startswith("scripts/autoload/"):
            add("res://tests/meta")
        elif rel.startswith("scripts/resources/"):
            add("res://tests/battle")
            add("res://tests/meta")
            add("res://tests/content/content_test.gd")
        elif rel.startswith("scenes/") or rel.startswith("assets/"):
            add("res://tests/scenes")
        elif rel.startswith("data/"):
            add("res://tests/content")
        elif rel == "project.godot":
            add("res://tests")
    if "res://tests" in targets:
        return discover_shards(root), changed
    content = "res://tests/content"
    if content in targets:
        targets = [t for t in targets if t != content and not t.startswith(content + "/")]
        targets.extend(t for t in discover_shards(root) if t == content or t.startswith(content + "/"))
    return targets, changed


def incremental_keys(godot):
    try:
        source, files = tool_cache.snapshot(godot)
        config = {k: v for k, v in files.items() if k.endswith(("gdlintrc", "gdformatrc", "pyproject.toml"))}
        version = importlib.metadata.version("gdtoolkit")
        return {"godot": godot, "import": source, "style": tool_cache.digest([config, version, LINT_STEPS, sys.version]),
                "scripts": {k: v for k, v in files.items() if k.endswith(".gd")}}
    except (OSError, importlib.metadata.PackageNotFoundError):
        return {}


def run_style(name, command, keys):
    key = keys.get("style")
    if key:
        previous = tool_cache.read(name, key)
        current = keys["scripts"]
        if previous == current:
            return 0, "cached", 0.0
        if isinstance(previous, dict) and previous.keys() == current.keys():
            changed = [p for p in current if previous[p] != current[p]]
            if len(changed) <= 32 and all(p.startswith(("scripts/", "tests/", "scenes/", "tools/"))
                                          for p in changed):
                prefix = command[:command.index("--check") + 1] if name == "gdformat" else command[:-1]
                command = prefix + changed
    code, log, seconds = run(command)
    if key and code == 0 and tool_cache.unchanged(keys["godot"], keys["import"]):
        tool_cache.write(name, key, current)
    return code, log, seconds


def run_import(godot=GODOT, key=None):
    if key:
        previous = tool_cache.read("import", key)
        if previous and previous == tool_cache.imports():
            return {"name": "import", "failed": False, "seconds": 0.0, "detail": "cached", "lines": []}
    with tempfile.TemporaryDirectory(prefix="godot-import-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        code, log, seconds = run(godot_command(godot, "--import"), env)
    errors = [line for line in log.splitlines()
              if re.match(r"^\s*(SCRIPT ERROR|ERROR):", line)]
    if key and not code and not errors and tool_cache.unchanged(godot, key):
        tool_cache.write("import", key, tool_cache.imports())
    return {"name": "import", "failed": bool(code or errors), "seconds": seconds,
            "detail": "", "lines": errors}


def split_scenes(targets, root=ROOT):
    """Run the two largest scene suites together, alongside all remaining scene suites."""
    scene = "res://tests/scenes"
    if scene not in targets:
        return targets
    suites = sorted((Path(root) / "tests/scenes").rglob("*_test.gd"))
    heavy, rest = [], []
    for path in suites:
        group = heavy if path.name in {"battle_screen_test.gd", "meta_screens_test.gd"} else rest
        group.append("res://" + path.relative_to(root).as_posix())
    if not heavy or not rest:
        return targets
    index = targets.index(scene)
    return targets[:index] + [heavy, rest] + targets[index + 1:]


def _run_one_shard(godot, target):
    suites = target if isinstance(target, list) else [target]
    target = suites[0] if len(suites) == 1 else f"{suites[0]} + {len(suites) - 1} suites"
    with tempfile.TemporaryDirectory(prefix="godot-test-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        # gdUnit chooses the same report number for suites started together.
        report_dir = "res://reports/" + re.sub(r"[^a-zA-Z0-9_-]", "_", target) + "/" + Path(tmp).name
        code, log, seconds = run(godot_command(
            godot, "-s", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd",
            "--ignoreHeadlessMode", "-rd", report_dir,
            *(arg for suite in suites for arg in ("-a", suite))), env)
    summary = parse_summary(log)
    problems = test_problems(log)
    if not summary:
        problems.extend(log.strip().splitlines()[-8:])
    failed = bool(code or problems or (summary and (summary["errors"] or summary["failures"])))
    return {"target": target, "failed": failed, "seconds": seconds,
            "summary": summary, "problems": problems}


def run_test_shards(targets, godot=GODOT, workers=WORKERS, serial=False):
    """Run one or more gdUnit4 targets (in parallel unless serial=True) and aggregate results."""
    if not targets:
        return {"name": "tests", "failed": False, "seconds": 0.0,
                "detail": "no matching tests", "lines": [], "shards": [], "counts": None}
    started = time.monotonic()
    if not serial and workers > 1:
        targets = split_scenes(targets)
    max_workers = 1 if serial else max(1, min(workers, len(targets), WORKERS))
    with ThreadPoolExecutor(max_workers=max_workers) as pool:
        shard_results = list(pool.map(lambda t: _run_one_shard(godot, t), targets))
    elapsed = time.monotonic() - started
    totals = {"cases": 0, "errors": 0, "failures": 0, "flaky": 0, "skipped": 0, "orphans": 0}
    problems = []
    any_missing = False
    for shard in shard_results:
        if shard["summary"]:
            for key in totals:
                totals[key] += shard["summary"][key]
        else:
            any_missing = True
        for line in shard["problems"]:
            problems.append(f"[{shard['target']}] {line}" if len(shard_results) > 1 else line)
    failed = any(s["failed"] for s in shard_results) or bool(problems)
    detail = format_summary(totals) if not any_missing else "incomplete summary"
    return {"name": "tests", "failed": failed, "seconds": elapsed,
            "detail": detail, "lines": problems, "shards": shard_results, "counts": totals}


def report(step, quiet=False):
    if not quiet:
        detail = f" ({step['detail']})" if step.get("detail") else ""
        print(f"{step['name']}: {'FAIL' if step['failed'] else 'ok'}{detail} [{step['seconds']:.0f}s]",
              *step.get("lines", ()), sep="\n  ")
    return step["failed"]


def parse_test_args(raw_tests):
    targets = []
    for item in raw_tests:
        for part in item.split(","):
            part = part.strip()
            if part and part not in targets:
                targets.append(part)
    return targets


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--tests", action="append", default=[],
                        help="test folder or file (repeatable or comma-separated; default: all)")
    parser.add_argument("--skip-tests", action="store_true", help="import, lint and format only")
    parser.add_argument("--skip-import", action="store_true",
                        help="skip godot --import (fast loop when no class_name/assets changed)")
    parser.add_argument("--fresh", action="store_true", help="bypass incremental import and style caches")
    parser.add_argument("--changed", action="store_true",
                        help="run only test suites affected by current git changes")
    parser.add_argument("--serial", action="store_true", help="run test shards sequentially")
    parser.add_argument("--workers", type=int, default=WORKERS, help="max parallel Godot test workers")
    parser.add_argument("--json", action="store_true", help="print machine-readable JSON summary")
    parser.add_argument("--godot", default=GODOT)
    args = parser.parse_args()

    if args.workers < 1:
        parser.error("--workers must be at least 1")

    steps = []
    keys = incremental_keys(args.godot) if (args.changed or args.tests or args.skip_tests) and not args.fresh else {}
    failed = False
    with ThreadPoolExecutor() as pool:
        linting = [(name, pool.submit(run_style, name, command, keys)) for name, command in LINT_STEPS]

        if not args.skip_import:
            imp = run_import(args.godot, keys.get("import"))
            steps.append(imp)
            failed |= report(imp, quiet=args.json)

        if not args.skip_tests:
            if args.changed:
                targets, _changed = detect_changed_targets(ROOT)
            elif args.tests:
                targets = parse_test_args(args.tests)
                if targets == ["res://tests"] and not args.serial:
                    targets = discover_shards(ROOT)
            else:
                targets = ["res://tests"] if args.serial else discover_shards(ROOT)
            test_step = run_test_shards(targets, godot=args.godot,
                                        workers=args.workers, serial=args.serial)
            steps.append(test_step)
            failed |= report(test_step, quiet=args.json)

        for name, future in linting:
            code, log, seconds = future.result()
            lint_step = {"name": name, "failed": bool(code), "seconds": seconds,
                         "detail": "cached" if seconds == 0 else "",
                         "lines": log.strip().splitlines() if code else []}
            steps.append(lint_step)
            failed |= report(lint_step, quiet=args.json)

    if args.json:
        print(json.dumps({"ok": not failed, "steps": steps}, indent=2))
    return 100 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
