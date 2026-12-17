"""Headless interactive UI flow runner (zero window opened).

  python tools/drive.py --start hub --preset endgame \\
    --step "click:The Spire" --step "expect_scene:spire" --step "dump"

Supported --step operations:
  click:<label_prefix>      emit pressed on first visible, enabled Button starting with label
  tap:<prefix|node_name>    send pointer events at a button or named control center
  tap:<x>,<y>               send a pointer click at viewport coordinates from dump
  key:<name>                press and release a Godot key, e.g. Tab, Enter or Escape
  fill:<text>               replace focused LineEdit contents (tap the field first)
  expect_scene:<name|path>  assert current scene matches (hub, spire, battle, or res://...)
  expect_text:<substring>   assert substring appears in any visible Label/RichTextLabel/Button
  expect_no_text:<substr>   assert substring does not appear in visible UI text
  resize:<WxH>              resize viewport headlessly
  wait:<frames>             advance N process frames
  dump                      list controls, centers and focus (JSON includes labels)

Runs 100% headless (`--headless --audio-driver Dummy`). Exits 0 on pass, 100 on failure.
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
    parser.add_argument("--start", default="hub",
                        help="starting screen name or res://...tscn (default: hub)")
    parser.add_argument("--preset", choices=["fresh", "mid", "endgame"], default="mid",
                        help="throwaway save preset (default: mid)")
    parser.add_argument("--step", action="append", default=[],
                        help="action/assertion step; repeatable in order")
    parser.add_argument("--json", action="store_true", help="print machine-readable JSON")
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()

    with tempfile.TemporaryDirectory(prefix="godot-drive-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        cmd = godot_command(
            args.godot, "-s", "res://tools/drive_run.gd", "--",
            args.start, args.preset, *args.step,
        )
        code, log, errors = run_godot(cmd, env, 180, "JSON:")

    if "DRIVE ERROR:" in log:
        for line in log.splitlines():
            if "DRIVE ERROR:" in line:
                print(line)
        return 2
    raw = next((line[5:] for line in log.splitlines() if line.startswith("JSON:")), None)
    errors = [e for e in errors if e != "Godot exited with 100"]
    if raw is None:
        print("drive: FAIL")
        for err in errors:
            print("  " + err)
        return 100

    data = json.loads(raw)
    data["engine_errors"] = errors
    ok = data["ok"] and not errors

    data["ok"] = ok
    if args.json:
        print(json.dumps(data, indent=2))
        return 0 if ok else 100

    for step in data["steps"]:
        status = "ok" if step["ok"] else "FAIL"
        detail = f" ({step['detail']})" if step.get("detail") else ""
        print(f"  [{status}] {step['step']}{detail}")
        if "buttons" in step:
            for control in step["controls"]:
                name = control.get("text") or control.get("placeholder") or control["path"]
                state = " disabled" if control.get("disabled") else ""
                focus = "*" if control["focused"] else " "
                print(f"    {focus} {control['center']} {control['type']} {name}{state}")
    for err in errors:
        print(f"  [engine] {err}")
    print(f"drive: {'ok' if ok else 'FAIL'} (final={data['final_scene']})")
    return 0 if ok else 100


if __name__ == "__main__":
    raise SystemExit(main())
