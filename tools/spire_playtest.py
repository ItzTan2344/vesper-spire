"""Run the headless Spire matrix and write raw measurements for analysis."""

import argparse
import json
import os
from pathlib import Path
import tempfile

from playtest import DEFAULT_ENGINE, godot_command, publish_report, run_godot


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seeds", type=int, default=8)
    parser.add_argument("--first-seed", type=int, default=0)
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    parser.add_argument("--output", type=Path, default=Path("reports/spire_playtest.json"))
    args = parser.parse_args()
    if args.seeds < 1 or args.first_seed < 0:
        parser.error("use a positive seed count and a nonnegative first seed")

    with tempfile.TemporaryDirectory(prefix="godot-spire-") as tmp:
        raw = Path(tmp) / "runs.json"
        command = godot_command(
            args.godot, "-s", "res://tools/spire_playtest_run.gd", "--",
            str(args.seeds), str(args.first_seed), str(raw),
        )
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        code, log, errors = run_godot(command, env, max(300, args.seeds * 120), "Spire matrix complete")
        print(log, end="")
        result = {"runs": [], "diagnostics": errors}
        try:
            result["runs"] = json.loads(raw.read_text(encoding="utf-8"))
        except (OSError, ValueError) as error:
            errors.append(f"Unreadable results: {error}")
        if len(result["runs"]) != args.seeds * 4:
            errors.append("Incomplete account matrix")
        for run in result["runs"]:
            if run["campaign"]["status"] != "complete":
                errors.append(f"Campaign stalled: {run['strategy']} seed {run['seed']}")
        args.output.parent.mkdir(parents=True, exist_ok=True)
        publish_report(args.output, json.dumps(result, separators=(",", ":")))
        if errors:
            print("\n".join(errors))
        return 100 if code or errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
