"""Definition-of-done check: import, gdUnit4 tests, gdlint and gdformat, printing only problems."""

import os
import re
import subprocess
import sys
import tempfile

from playtest import DEFAULT_ENGINE, ROOT

GODOT = os.environ.get("GODOT_PATH", DEFAULT_ENGINE)


def run(command, env=None, timeout=900):
    try:
        result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True,
                                encoding="utf-8", errors="replace", timeout=timeout)
    except (OSError, subprocess.TimeoutExpired) as error:
        return 1, str(error)
    return result.returncode, re.sub(r"\x1b\[[0-9;]*m", "", result.stdout + result.stderr)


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


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    failed = False
    with tempfile.TemporaryDirectory(prefix="godot-check-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        code, log = run([GODOT, "--headless", "--path", str(ROOT), "--import"], env)
        errors = [line for line in log.splitlines() if re.match(r"^\s*(SCRIPT ERROR|ERROR):", line)]
        failed |= bool(code or errors)
        print(f"import: {'FAIL' if code or errors else 'ok'}", *errors, sep="\n  ")

        code, log = run([GODOT, "--headless", "--path", str(ROOT), "-s",
                         "res://addons/gdUnit4/bin/GdUnitCmdTool.gd", "--ignoreHeadlessMode",
                         "-a", "res://tests"], env)
    summary = re.search(r"Overall Summary:.*", log)
    problems = test_problems(log)
    failed |= bool(code or problems)
    print(f"tests: {'FAIL' if code or problems else 'ok'} "
          f"({summary.group(0).strip() if summary else 'no summary'})", *problems, sep="\n  ")

    for name, command in [("gdlint", [sys.executable, "-m", "gdtoolkit.linter", "."]),
                          ("gdformat", [sys.executable, "-m", "gdtoolkit.formatter", "--check",
                                        "scripts", "tests", "scenes"])]:
        code, log = run(command)
        failed |= bool(code)
        print(f"{name}: {'FAIL' if code else 'ok'}", *(log.strip().splitlines() if code else []),
              sep="\n  ")
    return 100 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
