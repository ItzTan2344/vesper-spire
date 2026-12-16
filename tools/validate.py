"""Validate project data headless: broken resource references, content catalog, or a save file.

  python tools/validate.py refs            # instant, no Godot: every res:// path in .tres/.tscn/.gd exists
  python tools/validate.py content         # refs, then Godot loads data/ and checks catalog references
  python tools/validate.py save [PATH]     # a save JSON (default: the game's own save), read-only
"""

import argparse
import json
import os
from pathlib import Path
import re
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
from playtest import DEFAULT_ENGINE, ROOT, godot_command, run_godot  # noqa: E402

SKIP_DIRS = {".godot", ".git", "addons", "reports", "android"}
TEXT_SUFFIXES = {".tres", ".tscn", ".gd", ".godot"}
RES_PATH = re.compile(r'res://[^"\'\s)\]]+')
UID = re.compile(r'uid="(uid://[a-z0-9]+)"')
EXT_RESOURCE = re.compile(r'\[ext_resource[^\]]*?(?:uid="(uid://[a-z0-9]+)")?[^\]]*?path="(res://[^"]+)"')
DEFAULT_SAVE = Path(os.environ.get("APPDATA", "")) / "Godot" / "app_userdata" / "Vesper Spire" / "save.json"


def project_files():
    for base, dirs, names in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for name in names:
            yield Path(base) / name


def check_refs():
    """Every literal res:// path in project text files points at a file, or a known uid."""
    files = list(project_files())
    known_uids = set()
    for path in files:
        if path.suffix in (".uid", ".import"):
            text = path.read_text(encoding="utf-8", errors="replace")
            known_uids.update(UID.findall(text))
            if path.suffix == ".uid":
                known_uids.add(text.strip())
    problems = []
    existing = set()
    for path in files:
        if path.suffix not in TEXT_SUFFIXES:
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        rel = path.relative_to(ROOT).as_posix()
        ext_uids = {p: u for u, p in EXT_RESOURCE.findall(text)}
        for ref in sorted(set(RES_PATH.findall(text))):
            ref = ref.rstrip(".,;:")
            if any(c in ref for c in "%{<") or ref.endswith("/") or ref.startswith("res://addons/"):
                continue  # format strings, directories, third-party
            if ref in existing or (ROOT / ref[len("res://"):]).exists():
                existing.add(ref)
                continue
            uid = ext_uids.get(ref)
            if uid and uid in known_uids:
                problems.append(f"WARN {rel}: stale path {ref} (Godot still finds it by {uid})")
            else:
                problems.append(f"PROBLEM {rel}: missing {ref}")
    return problems


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("mode", choices=["refs", "content", "save"], nargs="?", default="content")
    parser.add_argument("path", nargs="?", help="save file for 'save' mode")
    parser.add_argument("--json", action="store_true", help="print machine-readable JSON")
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()

    failed = False
    ref_problems = []
    if args.mode in ("refs", "content"):
        ref_problems = check_refs()
        hard = [p for p in ref_problems if p.startswith("PROBLEM")]
        failed |= bool(hard)
        if not args.json:
            print(f"refs: {'FAIL' if hard else 'ok'}" + (
                f" ({len(ref_problems) - len(hard)} warning(s))"
                if len(ref_problems) > len(hard) else ""),
                *ref_problems, sep="\n  ")
        if args.mode == "refs":
            if args.json:
                print(json.dumps({"mode": "refs", "ok": not failed, "problems": ref_problems},
                                 indent=2))
            return 100 if failed else 0

    with tempfile.TemporaryDirectory(prefix="godot-validate-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        user_args = ["content"]
        if args.mode == "save":
            source = Path(args.path) if args.path else DEFAULT_SAVE
            if not source.is_file():
                if args.json:
                    print(json.dumps({"mode": "save", "ok": False,
                                      "findings": [f"PROBLEM {source}: file not found"]}, indent=2))
                else:
                    print(f"save: FAIL\n  PROBLEM {source}: file not found")
                return 100
            copy = Path(tmp) / "save-under-test.json"  # never hand the real save to Godot
            shutil.copyfile(source, copy)
            user_args = ["save", str(copy)]
        code, log, errors = run_godot(godot_command(args.godot, "-s", "res://tools/validate_run.gd",
                                                    "--", *user_args), env, 300, "Validation:")
    findings = [line for line in log.splitlines()
                if line.startswith(("PROBLEM", "Save ok", "Checked"))]
    if args.mode == "save":
        findings = [f.replace(str(copy), str(source)) for f in findings]
    errors = [e for e in errors if e != "Godot exited with 100"]  # 100 = findings, listed above
    bad = code != 0 or errors or any(f.startswith("PROBLEM") for f in findings)
    failed |= bool(bad)
    if args.json:
        print(json.dumps({"mode": args.mode, "ok": not failed, "refs": ref_problems,
                          "findings": findings, "errors": errors}, indent=2))
    else:
        print(f"{args.mode}: {'FAIL' if bad else 'ok'}", *findings, *errors, sep="\n  ")
    return 100 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
