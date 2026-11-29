"""One-command full verify: refs, import, tests, lint, format, content data, then the smoke playtest.

  python tools/verify.py            # everything (~2.5 min), the gate before any commit
  python tools/verify.py --fast     # skip the gdUnit4 suite and smoke (~10 s)

Prints one line per step with its time, plus only the problems. Exits 0 on pass, 100 on any failure.
"""

import argparse
import subprocess
import sys
import time

sys.dont_write_bytecode = True
from playtest import ROOT  # noqa: E402


def step(name, args):
    started = time.monotonic()
    result = subprocess.run([sys.executable, "-B", *args], cwd=ROOT, capture_output=True,
                            text=True, encoding="utf-8", errors="replace")
    seconds = time.monotonic() - started
    output = (result.stdout + result.stderr).strip()
    print(f"== {name}: {'ok' if result.returncode == 0 else 'FAIL'} ({seconds:.0f}s)")
    if output:
        print("   " + output.replace("\n", "\n   "))
    return result.returncode == 0


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--fast", action="store_true", help="skip the test suite and smoke")
    args = parser.parse_args()
    started = time.monotonic()
    steps = [("check" + (" (no tests)" if args.fast else ""),
              ["tools/check.py"] + (["--skip-tests"] if args.fast else [])),
             ("content", ["tools/validate.py", "content"])]
    if not args.fast:
        steps.append(("smoke", ["tools/playtest.py", "smoke"]))
    results = [step(name, command) for name, command in steps]
    passed = all(results)
    print(f"verify: {'ok' if passed else 'FAIL'} in {time.monotonic() - started:.0f}s")
    return 0 if passed else 100


if __name__ == "__main__":
    raise SystemExit(main())
