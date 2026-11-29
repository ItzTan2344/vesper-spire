"""Definition-of-done check: import, gdUnit4 tests, gdlint and gdformat, printing only problems.

  python tools/check.py                              # everything (~2.3 min)
  python tools/check.py --tests res://tests/battle   # one test folder or file, for a quick loop
  python tools/check.py --skip-tests                 # import + lint + format only

gdlint and gdformat run in parallel with Godot. Each step prints one line with its time.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
import os
import re
import subprocess
import sys
import tempfile
import time

sys.dont_write_bytecode = True
from playtest import DEFAULT_ENGINE, ROOT, godot_command  # noqa: E402

GODOT = os.environ.get("GODOT_PATH", DEFAULT_ENGINE)


def run(command, env=None, timeout=900):
    started = time.monotonic()
    try:
        result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True,
                                encoding="utf-8", errors="replace", timeout=timeout)
        code, log = result.returncode, result.stdout + result.stderr
    except (OSError, subprocess.TimeoutExpired) as error:
        code, log = 1, str(error)
    return code, re.sub(r"\x1b\[[0-9;]*m", "", log), time.monotonic() - started


def test_problems(log):
    """FAILED tests with their reports, script errors, and a missing summary."""
    problems, keep = [], False
    for line in log.splitlines():
        if re.search(r"\bFAILED\b", line) and not line.startswith(("Statistics", "Overall")):
            keep = True
        elif keep and (not line.strip() or line.startswith(("Statistics", "Run Test Suite"))):
            keep = False
        if keep or re.match(r"^\s*(SCRIPT ERROR|Parse Error)", line):
            problems.append(line.rstrip())
    if "Overall Summary:" not in log:
        problems.append("gdUnit4 never printed its Overall Summary (crash or parse error?)")
    return problems


def report(name, failed, seconds, detail="", lines=()):
    print(f"{name}: {'FAIL' if failed else 'ok'}{f' ({detail})' if detail else ''} [{seconds:.0f}s]",
          *lines, sep="\n  ")
    return failed


LINT_STEPS = [("gdlint", [sys.executable, "-m", "gdtoolkit.linter", "."]),
              ("gdformat", [sys.executable, "-m", "gdtoolkit.formatter", "--check",
                            "scripts", "tests", "scenes", "tools"])]


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--tests", default="res://tests", help="test folder or file (default: all)")
    parser.add_argument("--skip-tests", action="store_true", help="import, lint and format only")
    args = parser.parse_args()
    failed = False
    with ThreadPoolExecutor() as pool:
        linting = [(name, pool.submit(run, command)) for name, command in LINT_STEPS]
        with tempfile.TemporaryDirectory(prefix="godot-check-") as tmp:
            env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
            code, log, seconds = run(godot_command(GODOT, "--import"), env)
            errors = [line for line in log.splitlines()
                      if re.match(r"^\s*(SCRIPT ERROR|ERROR):", line)]
            failed |= report("import", bool(code or errors), seconds, lines=errors)

            if not args.skip_tests:
                code, log, seconds = run(godot_command(
                    GODOT, "-s", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd",
                    "--ignoreHeadlessMode", "-a", args.tests), env)
                summary = re.search(r"Overall Summary:.*", log)
                problems = test_problems(log)
                failed |= report("tests", bool(code or problems), seconds,
                                 summary.group(0).strip() if summary else "no summary", problems)
        for name, future in linting:
            code, log, seconds = future.result()
            failed |= report(name, bool(code), seconds,
                             lines=log.strip().splitlines() if code else ())
    return 100 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
