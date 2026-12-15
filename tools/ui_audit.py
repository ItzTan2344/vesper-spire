"""Headless UI layout & integrity auditor (zero window opened).

  python tools/ui_audit.py                                    # all 11 screens x 3 aspect ratios
  python tools/ui_audit.py --screens hub,battle,spire         # specific screens
  python tools/ui_audit.py --screens res://scenes/hub/hub.tscn --sizes 1280x720 --dump --json

Checks viewport bounds, button overlaps, minimum-size squeezes, and engine errors/warnings
completely headlessly (`--headless --audio-driver Dummy`). Exits 0 on pass, 100 on issues.
"""

import argparse
import json
import os
import sys
import tempfile

sys.dont_write_bytecode = True
from playtest import DEFAULT_ENGINE, godot_command, run_godot  # noqa: E402


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--screens", default="all",
                        help="comma-separated screen names or res://...tscn paths (default: all)")
    parser.add_argument("--sizes", default="1280x720,1706x720,1280x960",
                        help="comma-separated WxH resolutions (default: 1280x720,1706x720,1280x960)")
    parser.add_argument("--dump", action="store_true",
                        help="include visible Control geometry tree in output")
    parser.add_argument("--json", action="store_true", help="print machine-readable JSON")
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()

    with tempfile.TemporaryDirectory(prefix="godot-ui-audit-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        command = godot_command(
            args.godot, "-s", "res://tools/ui_audit_run.gd", "--",
            args.screens, args.sizes, "1" if args.dump else "0",
        )
        code, log, errors = run_godot(command, env, 300, "JSON:")

    if "AUDIT ERROR:" in log:
        for line in log.splitlines():
            if "AUDIT ERROR:" in line:
                print(line)
        return 2

    raw = next((line[5:] for line in log.splitlines() if line.startswith("JSON:")), None)
    errors = [e for e in errors if e != "Godot exited with 100"]
    if raw is None:
        print("ui_audit: FAIL")
        for err in errors:
            print("  " + err)
        return 100

    data = json.loads(raw)
    data["engine_errors"] = errors
    issue_count = data["issue_count"] + len(errors)

    if args.json:
        print(json.dumps(data, indent=2))
        return 100 if issue_count else 0

    for entry in data["results"]:
        issues = entry["issues"]
        status = "ok" if not issues else f"FAIL ({len(issues)} issue(s))"
        print(f"{entry['screen']:<10} {entry['size']:<10} {status}")
        for issue in issues:
            print(f"  [{issue['kind']}] {issue['node']}: {issue['detail']}")
        if args.dump and "controls" in entry:
            for ctrl in entry["controls"]:
                text = f" {ctrl['text']!r}" if "text" in ctrl and ctrl["text"] else ""
                print(f"    {ctrl['class']} {ctrl['path']} {ctrl['rect']}{text}")
    for err in errors:
        print(f"  [engine] {err}")
    print(f"ui_audit: {'ok' if issue_count == 0 else 'FAIL'} "
          f"({len(data['results'])} checks, {issue_count} issue(s))")
    return 100 if issue_count else 0


if __name__ == "__main__":
    raise SystemExit(main())
