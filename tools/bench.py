"""Headless & off-screen performance benchmark tool.

  python tools/bench.py sim --stage stage_10 --runs 200 --json
  python tools/bench.py scenes --screens hub,battle,troops --runs 5
  python tools/bench.py frames --frames 120 --size 1280x720

`sim` and `scenes` run 100% `--headless`. `frames` renders a live 4v4 Legendary battle off-screen
(window shut, silent audio, no focus steal) to measure real GPU/shader frame times.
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
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_sim = sub.add_parser("sim", help="benchmark BattleSim throughput headlessly")
    p_sim.add_argument("--stage", default="stage_10")
    p_sim.add_argument("--runs", type=int, default=100)
    p_sim.add_argument("--json", action="store_true")

    p_scn = sub.add_parser("scenes", help="benchmark scene instantiate + first-frame time headlessly")
    p_scn.add_argument("--screens", default="all")
    p_scn.add_argument("--runs", type=int, default=3)
    p_scn.add_argument("--json", action="store_true")

    p_frm = sub.add_parser("frames", help="benchmark live 4v4 battle frame times off-screen")
    p_frm.add_argument("--frames", type=int, default=120)
    p_frm.add_argument("--size", default="1280x720")
    p_frm.add_argument("--json", action="store_true")

    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="godot-bench-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        if args.cmd == "sim":
            cmd = godot_command(args.godot, "-s", "res://tools/bench_run.gd", "--",
                                "sim", args.stage, str(args.runs))
            hide = False
        elif args.cmd == "scenes":
            cmd = godot_command(args.godot, "-s", "res://tools/bench_run.gd", "--",
                                "scenes", args.screens, str(args.runs))
            hide = False
        else:
            cmd = godot_command(args.godot, "-s", "res://tools/bench_run.gd", "--",
                                "frames", str(args.frames), args.size,
                                offscreen=True, resolution=args.size)
            hide = True
        code, log, errors = run_godot(cmd, env, 300, "JSON:", hide_window=hide)

    if "BENCH ERROR:" in log:
        for line in log.splitlines():
            if "BENCH ERROR:" in line:
                print(line)
        return 2
    raw = next((line[5:] for line in log.splitlines() if line.startswith("JSON:")), None)
    if raw is None or code != 0 or errors:
        for err in errors:
            print("ERROR:", err)
        return 100

    data = json.loads(raw)
    if args.json:
        print(json.dumps(data, indent=2))
        return 0

    if args.cmd == "sim":
        s = data["ms_per_battle"]
        print(f"sim ({data['stage']}, {data['runs']} runs): "
              f"{data['battles_per_sec']} battles/s | "
              f"avg={s['avg']}ms p50={s['p50']}ms p95={s['p95']}ms max={s['max']}ms")
    elif args.cmd == "scenes":
        print(f"{'Screen':<12} {'Avg':>8} {'P50':>8} {'P95':>8} {'Max':>8}")
        for r in data["results"]:
            m = r["ms"]
            print(f"{r['screen']:<12} {m['avg']:>7.2f}ms {m['p50']:>7.2f}ms "
                  f"{m['p95']:>7.2f}ms {m['max']:>7.2f}ms")
    else:
        f = data["frame_ms"]
        print(f"frames ({data['frames']} @ {data['size']}): ~{data['approx_fps']} fps | "
              f"avg={f['avg']}ms p50={f['p50']}ms p95={f['p95']}ms p99={f['p99']}ms max={f['max']}ms")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
