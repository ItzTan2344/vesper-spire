"""Run Godot playtests with disposable user data and checked engine diagnostics."""

import argparse
from contextlib import contextmanager
import errno
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

import tool_cache

ROOT = Path(__file__).resolve().parents[1]
REPORTS = ROOT / "reports"
DEFAULT_ENGINE = r"D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"


WORKERS = min(2, max(1, (os.cpu_count() or 1) // 4))
BACKGROUND = (subprocess.CREATE_NO_WINDOW | subprocess.BELOW_NORMAL_PRIORITY_CLASS
              if os.name == "nt" else 0)


@contextmanager
def engine_slot(*, exclusive=False, rendered=False, wait=300):
    """Share a per-user Windows budget across checkouts. Closing the file releases the lock."""
    if os.name != "nt":
        yield
        return
    import msvcrt
    deadline = time.monotonic() + wait
    width = WORKERS if exclusive else 1
    with (Path(tempfile.gettempdir()) / "vesper-spire-engines.lock").open("a+b") as lock:
        while True:
            for offset in range(1 if exclusive or rendered else WORKERS):
                lock.seek(offset)
                try:
                    msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, width)
                except OSError as error:
                    if error.errno != errno.EACCES:
                        raise
                else:
                    yield
                    return
            if time.monotonic() >= deadline:
                raise TimeoutError("Vesper Spire tools busy, no engine slot available")
            time.sleep(0.2)


def godot_command(godot, *args, headless=True, offscreen=False, resolution="1280x720"):
    """Launch the engine directly so priority and timeout apply to Godot itself."""
    engine = Path(godot)
    if os.name == "nt" and engine.name.endswith("_console.exe"):
        gui = engine.with_name(engine.name.removesuffix("_console.exe") + ".exe")
        if gui.is_file():
            godot = str(gui)
    if offscreen:
        cap = [] if "res://tools/bench_run.gd" in args else ["--max-fps", "30"]
        return [godot, "--audio-driver", "Dummy", "--position", "-32000,-32000",
                *cap, "--resolution", resolution, "--path", str(ROOT), *args]
    return [godot, *(["--headless"] if headless else []), "--audio-driver", "Dummy",
            "--path", str(ROOT), *args]


def run_process(command, env, timeout, rendered=False):
    with engine_slot(exclusive=command[-1] == "--import", rendered=rendered):
        if rendered and os.name == "nt":
            import windows_desktop
            return windows_desktop.run(command, ROOT, env, timeout)
        return subprocess.run(command, cwd=ROOT, env=env, capture_output=True, timeout=timeout,
                              text=True, encoding="utf-8", errors="replace", creationflags=BACKGROUND)


def run_godot(command, env, timeout, expected_output=None, hide_window=False, accepted=(0,)):
    """Runs Godot and returns (exit code, log without colors, engine errors and warnings)."""
    try:
        result = run_process(command, env, timeout, hide_window)
    except TimeoutError as error:
        return 1, "", [str(error)]
    except subprocess.TimeoutExpired:
        return 1, "", [f"Godot timed out after {timeout}s: {' '.join(map(str, command))}"]
    except OSError as error:
        return 1, "", [f"Could not start Godot ({error}). Set GODOT_PATH or pass --godot."]
    log = re.sub(r"\x1b\[[0-9;]*m", "", result.stdout + result.stderr)
    errors = [line for line in log.splitlines()
              if re.match(r"^\s*(?:SCRIPT ERROR|ERROR|WARNING):", line)]
    if result.returncode not in accepted:
        errors.append(f"Godot exited with {result.returncode}")
    if expected_output and expected_output not in log:
        errors.append("Godot exited before reaching " + expected_output)
    return result.returncode, log, errors


def publish_report(path, text):
    """Readers see a complete report even when another run writes the same output."""
    file = tempfile.NamedTemporaryFile(dir=path.parent, mode="w", encoding="utf-8",
                                       suffix=".tmp", delete=False)
    tmp = Path(file.name)
    try:
        with file:
            file.write(text)
        tmp.replace(path)
    finally:
        tmp.unlink(missing_ok=True)


def run_stage(command, env, as_json, *, fresh=False, spec=None):
    """Keep worker diagnostics visible, even when a stage command requests JSON."""
    runner = Path(command[command.index("-s") + 1]).stem
    inputs = spec if spec is not None else command[command.index("--") + 1:]
    slot = runner + "-" + spec["mode"] if runner == "tune_run" else runner
    key = None
    if not fresh:
        try:
            source, _ = tool_cache.snapshot(command[0])
            assets = tool_cache.imports()
            if assets:
                key = tool_cache.digest([source, assets, inputs])
        except OSError:
            pass
    if key:
        previous = tool_cache.read(slot, key)
        if previous is not None:
            print(previous)
            return 0
    arrival_file = None
    if key and slot == "tune_run-stage":
        arrival_key = tool_cache.digest([source, assets, spec["stage"], spec["accounts"]])
        arrival_file = Path(env["APPDATA"]) / "arrivals.json"
        saved = tool_cache.read("arrivals", arrival_key)
        if saved is not None:
            arrival_file.write_text(saved, encoding="utf-8")
        Path(command[-1]).write_text(json.dumps(dict(spec, arrivals=str(arrival_file))), encoding="utf-8")
    # tune returns 100 for a completed audit outside the requested band.
    code, log, errors = run_godot(command, env, None, accepted=(0, 100))
    lines = [line for line in log.splitlines() if line.strip() and not line.startswith("Godot Engine")]
    if errors:
        print(log.strip() or "\n".join(errors), file=sys.stderr)
        return code or 2
    if as_json:
        rows = [line[5:] for line in lines if line.startswith("JSON:")]
        if len(rows) != 1:
            print("Expected one stage result. Got:", log, file=sys.stderr)
            return 2
        output = rows[0]
    else:
        output = "\n".join(lines)
    print(output)
    if key and not code and output and tool_cache.unchanged(command[0], source) and tool_cache.imports() == assets:
        if arrival_file and arrival_file.is_file():
            tool_cache.write("arrivals", arrival_key, arrival_file.read_text(encoding="utf-8"))
        tool_cache.write(slot, key, output)
    return code


def run_engine(command, env, timeout, expected_output=None, hide_window=False):
    """Runs Godot, prints the whole log if anything went wrong, and returns the errors."""
    _code, log, errors = run_godot(command, env, timeout, expected_output, hide_window=hide_window)
    if errors:
        print(log)
    return errors


def summarize(runs, errors):
    lines = ["# Chapter playtest", "", "| Strategy | Cleared chapter | First stall |",
             "|---|---:|---|"]
    for policy in dict.fromkeys(r["strategy"] for r in runs):
        group = [r for r in runs if r["strategy"] == policy]
        stalled = [r for r in group if r["status"] != "complete"]
        first = min(stalled, key=lambda r: len(r["cleared"]), default=None)
        detail = f"{first['stopped_at']} (seed {first['seed']}, {first['reason']})" if first else "—"
        lines.append(f"| {policy} | {len(group) - len(stalled)}/{len(group)} | {detail} |")
    stages = sorted({stage for run in runs for stage in run["battles"]})
    lines += ["", "Win rates include frontier and farming fights. Other columns are means "
              "at first clear, accumulated since account creation.", "",
              "| Stage | Wins / fights | Win rate | Turns | Pulls | Crystals spent |",
              "|---|---:|---:|---:|---:|---:|"]
    for stage in stages:
        counts = [r["battles"][stage] for r in runs if stage in r["battles"]]
        wins = sum(c["wins"] for c in counts)
        fights = sum(c["played"] for c in counts)
        rows = [s for r in runs if stage in r["cleared"] for s in r["stages"] if s["id"] == stage]
        means = [f"{sum(s[k] for s in rows)/len(rows):.1f}" if rows else "—"
                 for k in ("turns", "pulls", "crystals_spent")]
        lines.append(f"| {stage} | {wins}/{fights} | {wins/fights:.1%} | " + " | ".join(means) + " |")
    lines += ["", "| Currency | Earned | Spent |", "|---|---:|---:|"]
    for key in ("gold", "crystals", "xp_potions"):
        lines.append(f"| {key} | {sum(r['income'][key] for r in runs)} | "
                     f"{sum(r['spent'][key] for r in runs)} |")
    if errors:
        lines += ["", "## Engine diagnostics", "", *errors]
    return "\n".join(lines) + "\n"


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["run", "smoke", "visual"], nargs="?", default="run")
    parser.add_argument("--seeds", type=int, default=20)
    parser.add_argument("--first-seed", type=int, default=0)
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()
    if args.seeds < 1:
        parser.error("--seeds must be positive")
    REPORTS.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="godot-playtest-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        raw = Path(tmp) / "runs.json"
        if args.mode == "run":
            commands = [godot_command(args.godot, "-s", "res://tools/playtest_run.gd", "--",
                                      str(args.seeds), str(raw), str(args.first_seed))]
        elif args.mode == "smoke":
            commands = [godot_command(args.godot, "-s", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd",
                                      "--ignoreHeadlessMode", "-rd", "res://reports/" + Path(tmp).name,
                                      "-a", "res://tests/scenes"),
                        godot_command(args.godot, "-s", "res://tools/playtest_navigation.gd")]
        else:
            from datetime import datetime
            output = REPORTS / datetime.now().strftime("playtest-visual-%Y%m%d-%H%M%S-%f")
            commands = [godot_command(args.godot, "res://tools/capture.tscn", "--", str(output),
                                      "--bot", str(args.first_seed), offscreen=True)]
        errors = []
        for command in commands:
            expected = None
            if args.mode == "smoke":
                expected = "Playtest reached Hub Quit" if command == commands[-1] else "Overall Summary:"
            errors = run_engine(command, env, max(300, args.seeds * 60), expected,
                                hide_window=(args.mode == "visual"))
            if errors:
                print("\n".join(errors))
                break
        if args.mode == "run":
            runs = []
            if raw.exists():
                try:
                    runs = json.loads(raw.read_text(encoding="utf-8"))
                except (OSError, ValueError) as error:
                    errors.append(f"Unreadable run results: {error}")
            if len(runs) != args.seeds * 4:
                errors.append("Incomplete seed matrix")
            publish_report(REPORTS / "playtest.json", json.dumps({"runs": runs, "errors": errors}, indent=2))
            summary = summarize(runs, errors)
            publish_report(REPORTS / "playtest.md", summary)
            print(summary)
            return 100 if errors or any(r["status"] != "complete" for r in runs) else 0
        if args.mode == "visual" and not errors:
            print(output)
        return 100 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
