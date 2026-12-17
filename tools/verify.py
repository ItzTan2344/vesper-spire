"""One-command full verify: refs, import, tests, lint, format, content data, navigation smoke, tool tests.

  python tools/verify.py            # everything, sharded in parallel — the gate before any commit
  python tools/verify.py --fast     # skip the gdUnit4 suite and navigation smoke, reuse clean import/style checks
  python tools/verify.py --changed  # targeted tests for current git changes + lint/format/refs/content
  python tools/verify.py --json     # machine-readable JSON output

Prints one line per step with its time, plus only the problems. Exits 0 on pass, 100 on any failure.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
import subprocess
import sys
import tempfile
import time

sys.dont_write_bytecode = True
from check import (  # noqa: E402
    GODOT, LINT_STEPS, detect_changed_targets, discover_shards,
    incremental_keys, run_import, run_style, run_test_shards,
)
from playtest import BACKGROUND, WORKERS, ROOT, godot_command, run_godot  # noqa: E402


def _run_python_step(name, script_args):
    started = time.monotonic()
    result = subprocess.run(
        [sys.executable, "-B", *script_args], cwd=ROOT, capture_output=True,
        text=True, encoding="utf-8", errors="replace", creationflags=BACKGROUND,
    )
    seconds = time.monotonic() - started
    output = (result.stdout + result.stderr).strip()
    lines = output.splitlines() if output else []
    return {"name": name, "failed": result.returncode != 0, "seconds": seconds,
            "detail": "", "lines": lines if result.returncode != 0 else []}


def _run_navigation_smoke(godot):
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="godot-smoke-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        _code, log, errors = run_godot(
            godot_command(godot, "-s", "res://tools/playtest_navigation.gd"),
            env, 300, "Playtest reached Hub Quit",
        )
    seconds = time.monotonic() - started
    lines = errors if errors else []
    if errors and log.strip():
        lines = errors + log.strip().splitlines()[-15:]
    return {"name": "smoke-nav", "failed": bool(errors), "seconds": seconds,
            "detail": "", "lines": lines}


def _run_tool_tests():
    test_file = ROOT / "tools" / "test_tools.py"
    if not test_file.is_file():
        return None
    started = time.monotonic()
    result = subprocess.run(
        [sys.executable, "-B", "-m", "unittest", "discover", "-s", "tools", "-p", "test_*.py"],
        cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace", creationflags=BACKGROUND,
    )
    seconds = time.monotonic() - started
    output = (result.stdout + result.stderr).strip()
    summary = next((line for line in reversed(output.splitlines()) if line.startswith("Ran ")), "")
    return {"name": "tool-tests", "failed": result.returncode != 0, "seconds": seconds,
            "detail": summary, "lines": output.splitlines() if result.returncode != 0 else []}


def _print_step(step):
    detail = f" ({step['detail']})" if step.get("detail") else ""
    print(f"== {step['name']}: {'FAIL' if step['failed'] else 'ok'}{detail} ({step['seconds']:.0f}s)")
    for line in step.get("lines", ()):
        print("   " + line)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--fast", action="store_true", help="skip the test suite and navigation smoke")
    parser.add_argument("--fresh", action="store_true", help="bypass incremental import and style caches")
    parser.add_argument("--changed", action="store_true",
                        help="run only test suites affected by current git changes (skips smoke)")
    parser.add_argument("--serial", action="store_true", help="run test shards sequentially")
    parser.add_argument("--workers", type=int, default=WORKERS, help="max parallel Godot test workers")
    parser.add_argument("--json", action="store_true", help="print machine-readable JSON summary")
    parser.add_argument("--godot", default=GODOT)
    args = parser.parse_args()

    if args.workers < 1:
        parser.error("--workers must be at least 1")

    started = time.monotonic()
    steps = []
    keys = incremental_keys(args.godot) if (args.fast or args.changed) and not args.fresh else {}

    with ThreadPoolExecutor(max_workers=max(4, args.workers + 2)) as pool:
        # Phase 1: import + pure-Python checks (lint, format, tool unit tests) in parallel.
        lint_futures = [(name, pool.submit(run_style, name, cmd, keys)) for name, cmd in LINT_STEPS]
        tool_test_future = pool.submit(_run_tool_tests)
        imp_step = run_import(args.godot, keys.get("import"))
        steps.append(imp_step)
        if not args.json:
            _print_step(imp_step)

        # Phase 2 (after import): content validation + tests + navigation smoke in parallel.
        content_future = pool.submit(_run_python_step, "content",
                                     ["tools/validate.py", "content", "--godot", args.godot])
        nav_future = None
        if not args.fast and not args.changed:
            nav_future = pool.submit(_run_navigation_smoke, args.godot)
            drive_future = pool.submit(_run_python_step, "smoke-input", [
                "tools/drive.py", "--godot", args.godot, "--step", "tap:Team",
                "--step", "expect_scene:team", "--step", "tap:RosterSearch",
                "--step", "fill:mist", "--step", "key:Tab", "--step", "tap:Back",
                "--step", "expect_scene:hub", "--step", "key:Enter", "--step", "expect_scene:stages",
            ])

        if not args.fast:
            if args.changed:
                targets, _changed = detect_changed_targets(ROOT)
            else:
                targets = ["res://tests"] if args.serial else discover_shards(ROOT)
            test_step = run_test_shards(targets, godot=args.godot,
                                        workers=args.workers, serial=args.serial)
            steps.append(test_step)
            if not args.json:
                _print_step(test_step)

        content_step = content_future.result()
        steps.append(content_step)
        if not args.json:
            _print_step(content_step)

        if nav_future is not None:
            for future in (nav_future, drive_future):
                step = future.result()
                steps.append(step)
                if not args.json:
                    _print_step(step)

        for name, future in lint_futures:
            code, log, seconds = future.result()
            lint_step = {"name": name, "failed": bool(code), "seconds": seconds,
                         "detail": "cached" if seconds == 0 else "",
                         "lines": log.strip().splitlines() if code else []}
            steps.append(lint_step)
            if not args.json:
                _print_step(lint_step)

        tool_step = tool_test_future.result()
        if tool_step is not None:
            steps.append(tool_step)
            if not args.json:
                _print_step(tool_step)

    passed = not any(s["failed"] for s in steps)
    total = time.monotonic() - started
    if args.json:
        print(json.dumps({"ok": passed, "seconds": round(total, 2), "steps": steps}, indent=2))
    else:
        print(f"verify: {'ok' if passed else 'FAIL'} in {total:.0f}s")
    return 0 if passed else 100


if __name__ == "__main__":
    raise SystemExit(main())
