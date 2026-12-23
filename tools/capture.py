"""Window-shut off-screen visual capture and pixel-accurate diff tool.

  python tools/capture.py screens --only hub,battle --sizes 1280x720,1706x720 --out reports/shot
  python tools/capture.py screens --out reports/all_screens
  python tools/capture.py vfx --troops cinder_ghoul,mist_initiate --out reports/vfx
  python tools/capture.py vfx --battle --troops <8 ids> --out reports/battle
  python tools/capture.py vfx --statuses --out reports/statuses
  python tools/capture.py bot --seed 0 --out reports/bot_visual
  python tools/capture.py diff reports/before reports/after --out reports/diff --json

Captures use disposable user data and silent audio. Windows renders on a private desktop.
Other platforms use off-screen positioning only.
"""

import argparse
from datetime import datetime
import json
import os
from pathlib import Path
import sys
import tempfile

sys.dont_write_bytecode = True
from playtest import DEFAULT_ENGINE, REPORTS, godot_command, run_godot  # noqa: E402


def _default_out(prefix):
    REPORTS.mkdir(exist_ok=True)
    return REPORTS / datetime.now().strftime(f"{prefix}-%Y%m%d-%H%M%S-%f")


def _run_offscreen(godot, scene, user_args, resolution="1280x720", timeout=600):
    with tempfile.TemporaryDirectory(prefix="godot-capture-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        cmd = godot_command(godot, scene, "--", *user_args,
                            offscreen=True, resolution=resolution)
        code, log, errors = run_godot(cmd, env, timeout, hide_window=True)
    return code, log, errors


def diff_directories(before_dir, after_dir, out_dir=None, threshold=2):
    """Compare matching PNGs in two directories using PIL + numpy."""
    import numpy as np
    from PIL import Image

    before = {p.name: p for p in Path(before_dir).glob("*.png")}
    after = {p.name: p for p in Path(after_dir).glob("*.png")}
    all_names = sorted(set(before) | set(after))
    if out_dir is not None:
        Path(out_dir).mkdir(parents=True, exist_ok=True)

    rows = []
    any_diff = False
    for name in all_names:
        if name not in before or name not in after:
            any_diff = True
            rows.append({
                "file": name,
                "status": "missing_before" if name not in before else "missing_after",
            })
            continue
        img_a = np.asarray(Image.open(before[name]).convert("RGBA"), dtype=np.int16)
        img_b = np.asarray(Image.open(after[name]).convert("RGBA"), dtype=np.int16)
        if img_a.shape != img_b.shape:
            any_diff = True
            rows.append({
                "file": name,
                "status": "size_mismatch",
                "before_size": [int(img_a.shape[1]), int(img_a.shape[0])],
                "after_size": [int(img_b.shape[1]), int(img_b.shape[0])],
            })
            continue
        if threshold >= 0 and np.array_equal(img_a, img_b):
            rows.append({"file": name, "status": "identical", "mae": 0.0, "rmse": 0.0,
                         "max_diff": 0, "changed_pct": 0.0})
            continue
        np.subtract(img_a, img_b, out=img_a)
        delta = np.abs(img_a, out=img_a)
        mae = float(delta.mean())
        rmse = float(np.sqrt(np.mean(np.square(delta, dtype=np.int32), dtype=np.float64)))
        max_diff = int(delta.max())
        changed_mask = delta.max(axis=2) > threshold
        changed_pct = float(changed_mask.mean() * 100.0)
        changed = changed_pct > 0.0
        any_diff |= changed
        row = {
            "file": name,
            "status": "changed" if changed else "identical",
            "mae": round(mae, 3),
            "rmse": round(rmse, 3),
            "max_diff": max_diff,
            "changed_pct": round(changed_pct, 3),
        }
        if out_dir is not None and changed:
            vis = np.clip(delta[:, :, :3] * 6, 0, 255).astype(np.uint8)
            diff_path = Path(out_dir) / name
            Image.fromarray(vis, mode="RGB").save(diff_path)
            row["diff_image"] = str(diff_path)
        rows.append(row)
    return {"before": str(before_dir), "after": str(after_dir),
            "threshold": threshold, "any_diff": any_diff, "files": rows}


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_scr = sub.add_parser("screens", help="capture UI/battle screens off-screen")
    p_scr.add_argument("--only", default="", help="comma-separated screen names or res://...tscn")
    p_scr.add_argument("--sizes", default="1280x720", help="comma-separated WxH sizes")
    p_scr.add_argument("--out", type=Path, default=None, help="output directory")

    p_vfx = sub.add_parser("vfx", help="capture skill/status/passive/battle VFX off-screen")
    p_vfx.add_argument("--troops", default="", help="comma-separated troop ids (default: all)")
    p_vfx.add_argument("--statuses", action="store_true")
    p_vfx.add_argument("--passives", action="store_true")
    p_vfx.add_argument("--battle", action="store_true")
    p_vfx.add_argument("--out", type=Path, default=None)

    p_bot = sub.add_parser("bot", help="off-screen visual replay of a bot seed")
    p_bot.add_argument("--seed", type=int, default=0)
    p_bot.add_argument("--out", type=Path, default=None)

    p_dif = sub.add_parser("diff", help="pixel-accurate diff between two screenshot folders")
    p_dif.add_argument("before", type=Path)
    p_dif.add_argument("after", type=Path)
    p_dif.add_argument("--out", type=Path, default=None, help="directory for visual diff PNGs")
    p_dif.add_argument("--threshold", type=int, default=2,
                       help="per-channel delta > threshold counts as a changed pixel (default: 2)")
    p_dif.add_argument("--fail-on-diff", action="store_true",
                       help="exit 100 if any image differs or is missing")
    p_dif.add_argument("--json", action="store_true")

    args = parser.parse_args()
    if args.cmd == "diff":
        if not args.before.is_dir() or not args.after.is_dir():
            parser.error("before and after must be existing directories")
        report = diff_directories(args.before, args.after, args.out, args.threshold)
        if args.json:
            print(json.dumps(report, indent=2))
        else:
            for r in report["files"]:
                if r["status"] in ("identical", "changed"):
                    print(f"{r['file']:<28} {r['status']:<10} mae={r['mae']:<6} "
                          f"rmse={r['rmse']:<6} changed={r['changed_pct']:.2f}%")
                else:
                    print(f"{r['file']:<28} {r['status']}")
        return 100 if (args.fail_on_diff and report["any_diff"]) else 0

    if args.cmd == "screens":
        out = args.out or _default_out("capture-screens")
        user_args = [str(out)]
        if args.only:
            user_args += ["--only", args.only]
        if args.sizes:
            user_args += ["--sizes", args.sizes]
        first_res = args.sizes.split(",")[0].strip() or "1280x720"
        code, log, errors = _run_offscreen(args.godot, "res://tools/capture.tscn",
                                           user_args, resolution=first_res)
    elif args.cmd == "vfx":
        out = args.out or _default_out("capture-vfx")
        user_args = [str(out)]
        if args.battle:
            user_args.append("--battle")
            user_args.extend(t.strip() for t in args.troops.split(",") if t.strip())
        elif args.statuses:
            user_args.append("--statuses")
        elif args.passives:
            user_args.append("--passives")
        elif args.troops:
            user_args.extend(t.strip() for t in args.troops.split(",") if t.strip())
        code, log, errors = _run_offscreen(args.godot, "res://tools/vfx_capture.tscn", user_args)
    else:
        out = args.out or _default_out("capture-bot")
        user_args = [str(out), "--bot", str(args.seed)]
        code, log, errors = _run_offscreen(args.godot, "res://tools/capture.tscn", user_args)

    if code or errors:
        print(log)
        for err in errors:
            print("ERROR:", err)
        return 100
    pngs = sorted(Path(out).glob("*.png"))
    print(f"capture: ok ({len(pngs)} PNG(s) in {out})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
