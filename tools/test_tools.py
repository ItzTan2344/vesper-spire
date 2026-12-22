"""Fast pure-Python unit tests for agent tools under tools/."""

from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.dont_write_bytecode = True
TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import capture  # noqa: E402
import check  # noqa: E402
import cleanup  # noqa: E402
import playtest  # noqa: E402
import validate  # noqa: E402
import tool_cache  # noqa: E402


@unittest.skipUnless(os.name == "nt", "Win32 desktop isolation")
class DesktopTest(unittest.TestCase):
    def setUp(self):
        # Desktop probes launch Python, so keep their locks independent of real imports.
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        temp = patch("tempfile.gettempdir", return_value=directory.name)
        temp.start()
        self.addCleanup(temp.stop)

    def test_capacity_render_and_import_locks_release(self):
        with patch("playtest.WORKERS", 2):
            with playtest.engine_slot(rendered=True):
                with self.assertRaises(TimeoutError), playtest.engine_slot(rendered=True, wait=0):
                    pass
                with playtest.engine_slot(wait=0):
                    with self.assertRaises(TimeoutError), playtest.engine_slot(wait=0):
                        pass
                with self.assertRaises(TimeoutError), playtest.engine_slot(exclusive=True, wait=0):
                    pass
            with playtest.engine_slot(exclusive=True, wait=0):
                pass

    def test_child_reports_private_desktop_and_exit_status(self):
        probe = """
import ctypes as c
user = c.windll.user32
user.GetThreadDesktop.restype = c.c_void_p
desktop = c.c_void_p(user.GetThreadDesktop(c.windll.kernel32.GetCurrentThreadId()))
name = c.create_unicode_buffer(256)
assert user.GetUserObjectInformationW(desktop, 2, name, c.sizeof(name), None)
print(name.value)
raise SystemExit(7)
"""
        code, log, errors = playtest.run_godot(
            [sys.executable, "-c", probe], os.environ, 10, hide_window=True, accepted=(7,))
        self.assertEqual((code, errors), (7, []), log)
        self.assertTrue(log.startswith("Vesper-"), log)

    def test_desktop_error_never_retries_on_active_desktop(self):
        with patch("windows_desktop.run", side_effect=OSError("desktop denied")), \
                patch("playtest.subprocess.run") as launch:
            code, _, errors = playtest.run_godot(["godot"], os.environ, 10, hide_window=True)
            launch.assert_not_called()
            self.assertNotEqual(code, 0)
            self.assertIn("desktop denied", errors[0])


class CheckHelpersTest(unittest.TestCase):
    def test_report_survives_failed_replace(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "report.json"
            playtest.publish_report(path, "[]")
            with patch.object(Path, "replace", side_effect=PermissionError), self.assertRaises(PermissionError):
                playtest.publish_report(path, "{}")
            self.assertEqual(path.read_text(), "[]")
            self.assertEqual(list(Path(tmp).iterdir()), [path])

    def test_parse_summary_and_orphans_flagged(self):
        ok_log = (
            "Run Test Suite\n"
            "Overall Summary: 42 test cases | 0 errors | 0 failures | 0 flaky | 0 skipped | 0 orphans |\n"
        )
        summary = check.parse_summary(ok_log)
        self.assertEqual(summary["cases"], 42)
        self.assertEqual(summary["orphans"], 0)
        self.assertEqual(check.test_problems(ok_log), [])

        orphan_log = (
            "Overall Summary: 10 test cases | 0 errors | 0 failures | 0 flaky | 0 skipped | 2 orphans |\n"
        )
        problems = check.test_problems(orphan_log)
        self.assertTrue(any("orphan" in p for p in problems))

    def test_script_error_and_failed_case_detected(self):
        bad_log = (
            "res://tests/battle/damage_test.gd:12 FAILED\n"
            "  Expecting 10 but was 9\n\n"
            "SCRIPT ERROR: Invalid call on Nil\n"
            "Overall Summary: 1 test cases | 0 errors | 1 failures | 0 flaky | 0 skipped | 0 orphans |\n"
        )
        problems = check.test_problems(bad_log)
        self.assertTrue(any("FAILED" in p for p in problems))
        self.assertTrue(any("SCRIPT ERROR: Invalid call on Nil" in p for p in problems))

    def test_data_changes_run_each_content_suite_once(self):
        status = " M data/balance.tres\n M tests/content/pacing_test.gd\n"
        with patch("check.subprocess.run", return_value=subprocess.CompletedProcess([], 0, status)):
            targets, _ = check.detect_changed_targets()
        expected = ["res://" + p.relative_to(playtest.ROOT).as_posix()
                    for p in (playtest.ROOT / "tests/content").rglob("*_test.gd")]
        self.assertCountEqual(targets, expected)

    def test_discover_shards_covers_all_test_folders(self):
        shards = check.discover_shards(playtest.ROOT)
        self.assertTrue(any(s.endswith("/battle") for s in shards))
        self.assertTrue(any(s.endswith("/meta") for s in shards))
        self.assertTrue(any(s.endswith("/scenes") for s in shards))
        self.assertTrue(any("pacing_test.gd" in s for s in shards))
        self.assertTrue(any("stage_balance_test.gd" in s for s in shards))
        self.assertTrue(any("content_test.gd" in s for s in shards))

    def test_parse_test_args_dedupes_and_splits(self):
        parsed = check.parse_test_args(["res://tests/battle,res://tests/meta", "res://tests/battle"])
        self.assertEqual(parsed, ["res://tests/battle", "res://tests/meta"])


    def test_scene_groups_cover_every_suite_once(self):
        groups = check.split_scenes(["res://tests/scenes"])
        self.assertEqual(len(groups), 2)
        expected = ["res://" + p.relative_to(playtest.ROOT).as_posix()
                    for p in (playtest.ROOT / "tests/scenes").rglob("*_test.gd")]
        self.assertCountEqual(groups[0] + groups[1], expected)


class IncrementalTest(unittest.TestCase):
    def test_source_and_artifact_changes_invalidate(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "stage.tres"
            source.write_text("level = 1")
            key, _ = tool_cache.snapshot(sys.executable, root)
            source.write_text("level = 2")
            self.assertNotEqual(key, tool_cache.snapshot(sys.executable, root)[0])
            (root / ".godot/imported").mkdir(parents=True)
            for name in ("global_script_class_cache.cfg", "uid_cache.bin", "scene_groups_cache.cfg"):
                (root / ".godot" / name).touch()
            artifact = root / ".godot/imported/example"
            artifact.write_bytes(b"asset")
            before = tool_cache.imports(root)
            artifact.unlink()
            self.assertNotEqual(before, tool_cache.imports(root))

    @patch("tool_cache.unchanged", return_value=True)
    def test_style_only_rechecks_modified_scripts_and_never_caches_failure(self, _stable):
        with tempfile.TemporaryDirectory() as tmp, patch.object(tool_cache, "CACHE", Path(tmp)):
            for name, cmd in check.LINT_STEPS:
                keys = {"style": "config", "godot": "engine", "import": "key",
                        "scripts": {"tools/a.gd": "a", "tests/b.gd": "b"}}
                with patch("check.run", return_value=(0, "", 1)) as run:
                    check.run_style(name, cmd, keys)
                    self.assertEqual(check.run_style(name, cmd, keys)[2], 0)
                    run.assert_called_once_with(cmd)
                    keys["scripts"]["tools/a.gd"] = "edited"
                    run.return_value = (1, "failed", 1)
                    for _ in range(2):
                        self.assertEqual(check.run_style(name, cmd, keys)[0], 1)
                    self.assertEqual(run.call_count, 3)
                    self.assertEqual(run.call_args.args[0][-1], "tools/a.gd")
                    self.assertNotIn("tests/b.gd", run.call_args.args[0])

    def test_import_needs_unchanged_artifacts(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(tool_cache, "CACHE", Path(tmp)), \
                patch("tool_cache.imports", return_value="before") as artifacts, \
                patch("tool_cache.unchanged", return_value=True), \
                patch("check.run", return_value=(0, "", 1)) as run:
            check.run_import(key="same")
            self.assertEqual(check.run_import(key="same")["detail"], "cached")
            artifacts.return_value = "after"
            check.run_import(key="same")
            check.run_import(key="changed")
            self.assertEqual(run.call_count, 3)

    def test_stage_cache_checks_inputs_and_survives_corruption(self):
        cmd = ["engine", "-s", "sim_run.gd", "--", "stage_01"]
        with tempfile.TemporaryDirectory() as tmp, patch.object(tool_cache, "CACHE", Path(tmp)), \
                patch("tool_cache.snapshot", return_value=("source", {})), \
                patch("tool_cache.imports", return_value="assets"), patch("builtins.print"), \
                patch("playtest.run_godot", return_value=(0, 'JSON:{"ok":true}', [])) as run:
            for _ in range(2):
                self.assertEqual(playtest.run_stage(cmd, {}, True), 0)
            self.assertEqual(run.call_count, 1)
            playtest.run_stage(cmd, {}, True, fresh=True)
            playtest.run_stage(cmd + ["other"], {}, True)
            (Path(tmp) / "sim_run").write_text("broken")
            playtest.run_stage(cmd + ["other"], {}, True)
            self.assertEqual(run.call_count, 4)


class CaptureDiffTest(unittest.TestCase):
    def test_only_visual_captures_are_paced(self):
        self.assertIn("--max-fps", playtest.godot_command("engine", "screen", offscreen=True))
        self.assertNotIn("--max-fps", playtest.godot_command(
            "engine", "-s", "res://tools/bench_run.gd", offscreen=True))
        self.assertNotIn("--max-fps", playtest.godot_command("engine", "--import"))

    def test_diff_directories_identical_and_changed(self):
        from PIL import Image

        with tempfile.TemporaryDirectory() as tmp:
            before = Path(tmp) / "before"
            after = Path(tmp) / "after"
            out = Path(tmp) / "diff"
            before.mkdir()
            after.mkdir()
            Image.new("RGB", (16, 16), (10, 20, 30)).save(before / "same.png")
            Image.new("RGB", (16, 16), (10, 20, 30)).save(after / "same.png")
            Image.new("RGB", (16, 16), (10, 20, 30)).save(before / "moved.png")
            Image.new("RGB", (16, 16), (60, 20, 30)).save(after / "moved.png")

            report = capture.diff_directories(before, after, out_dir=out, threshold=2)
            self.assertTrue(report["any_diff"])
            by_name = {r["file"]: r for r in report["files"]}
            self.assertEqual(by_name["same.png"]["status"], "identical")
            self.assertEqual(by_name["same.png"]["mae"], 0.0)
            self.assertEqual(by_name["moved.png"]["status"], "changed")
            self.assertGreater(by_name["moved.png"]["changed_pct"], 99.0)
            self.assertEqual(by_name["moved.png"]["rmse"], 25.0)
            self.assertTrue((out / "moved.png").is_file())


class ToolCliHelpTest(unittest.TestCase):
    def test_all_python_tools_print_help_cleanly(self):
        scripts = [
            "tools/verify.py",
            "tools/check.py",
            "tools/validate.py",
            "tools/playtest.py",
            "tools/ui_audit.py",
            "tools/game_inspect.py",
            "tools/capture.py",
            "tools/bench.py",
            "tools/drive.py",
            "tools/cleanup.py",
            "tools/spire_playtest.py",
            "tools/boon_sim.py",
            *sorted(str(path) for path in (TOOLS_DIR / "stages").glob("*.py")),
        ]
        def check_help(script):
            result = subprocess.run(
                [sys.executable, "-B", script, "--help"],
                cwd=playtest.ROOT, capture_output=True, text=True,
                encoding="utf-8", errors="replace",
            )
            self.assertEqual(result.returncode, 0, msg=f"{script} --help failed: {result.stderr}")

        with ThreadPoolExecutor(max_workers=4) as pool:
            list(pool.map(check_help, scripts))

    def test_validate_refs_clean(self):
        problems = [p for p in validate.check_refs() if p.startswith("PROBLEM")]
        self.assertEqual(problems, [])


class StageToolsTest(unittest.TestCase):
    def test_stage_json_rejects_worker_errors_even_after_successful_exit(self):
        log = 'JSON:{"ok":true}\nSCRIPT ERROR: worker failed'
        with patch("playtest.run_godot", return_value=(0, log, ["SCRIPT ERROR: worker failed"])):
            with patch("builtins.print") as output:
                self.assertEqual(playtest.run_stage(["engine", "-s", "sim_run.gd", "--"], {}, True, fresh=True), 2)
                output.assert_called_once_with(log, file=sys.stderr)

    def test_late_chapter_conflict_writes_nothing(self):
        from stages import scaffold_stage as scaffold

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            stages = root / "stages"
            stages.mkdir()
            existing = stages / "chapter_4.tres"
            existing.write_text("keep")
            args = ["scaffold_stage.py", "chapter", "--number", "4", "--name", "Test",
                    "--start-level", "88", "--end-level", "106"]
            with patch.object(scaffold, "DATA", root), patch.object(scaffold, "build_stage_tres",
                    return_value="stage"), patch.object(sys, "argv", args):
                with self.assertRaisesRegex(SystemExit, "Already exists"):
                    scaffold.main()
            self.assertEqual(list(stages.iterdir()), [existing])
            self.assertEqual(existing.read_text(), "keep")

    def test_apply_writes_solved_stages_and_stops_at_the_first_unsolved(self):
        from stages import tune

        team = "iron_warden,prism_warden,hexwright_corvin,iron_banneret"
        row = {"enemies": "ash_canticle,ash_seraph,astral_seer,mire_reaper", "ref_team": team}
        with tempfile.TemporaryDirectory() as tmp:
            solution = Path(tmp) / "solution.json"
            solution.write_text(json.dumps([{**row, "stage": "stage_4_01", "level": 120, "ok": True},
                                            {**row, "stage": "stage_4_02", "level": 121, "ok": False}]))
            with patch.object(Path, "write_text") as write, patch("builtins.print"):
                trace = Path(tmp) / "solve.log"
                open(trace, "w").close()
                with self.assertRaisesRegex(SystemExit, "still running"):
                    tune.apply_solution(solution, trace)
                with open(trace, "w") as log:
                    log.write("finished\n")
                self.assertEqual(tune.apply_solution(solution, trace), 100)
        write.assert_called_once()
        content = write.call_args.args[0]
        self.assertIn("level = 120", content)
        self.assertIn("mire_reaper", content)
        self.assertIn("universal_shards = 1", content)  # untouched fields survive


class CleanupTest(unittest.TestCase):
    def test_cleanup_skips_tracked_report_subtrees_and_excluded_folders(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "reports/run").mkdir(parents=True)
            (root / "reports/run/keep").touch()
            (root / "addons").mkdir()
            (root / "addons/tmp_keep.gd").touch()
            with patch("cleanup._tracked_files", return_value={"reports/run/keep"}):
                self.assertEqual(cleanup.scan_leftovers(root, ["reports", "scratch"]), [])

    def test_scan_and_delete_categories_safely(self):
        with tempfile.TemporaryDirectory() as tmp, tempfile.TemporaryDirectory() as tmp_os:
            root = Path(tmp)
            (root / "reports" / "shot_01").mkdir(parents=True)
            (root / "reports" / "shot_01" / "hub.png").write_bytes(b"png")
            (root / "tools" / "__pycache__").mkdir(parents=True)
            (root / "tools" / "__pycache__" / "a.pyc").write_bytes(b"pyc")
            (root / "tools" / "tmp_probe.gd").write_text("extends Node\n", encoding="utf-8")
            (root / "tools" / "gone.gd.uid").write_text("uid://abc\n", encoding="utf-8")
            (root / "tools" / "keep.gd").write_text("extends Node\n", encoding="utf-8")
            (root / "tools" / "keep.gd.uid").write_text("uid://keep\n", encoding="utf-8")
            (Path(tmp_os) / "godot-check-stale123").mkdir()

            self.assertEqual(cleanup.scan_leftovers(root, ["reports", "temp"],
                                                     temp_dir=tmp_os, check_git=False), [])
            for path in (root / "reports/shot_01", Path(tmp_os) / "godot-check-stale123"):
                os.utime(path, (1, 1))
            self.assertEqual(cleanup.scan_leftovers(root, ["reports"], check_git=False), [])
            os.utime(root / "reports/shot_01/hub.png", (1, 1))
            items = cleanup.scan_leftovers(root=root, temp_dir=tmp_os, check_git=False)
            cats = {i["category"] for i in items}
            self.assertEqual(cats, {"reports", "cache", "scratch", "orphans", "temp"})
            rels = {i["rel"] for i in items}
            self.assertNotIn("tools/keep.gd", rels)
            self.assertNotIn("tools/keep.gd.uid", rels)

            deleted, errors = cleanup.delete_items(items)
            self.assertEqual(errors, [])
            self.assertEqual(deleted, len(items))
            self.assertTrue((root / "tools" / "keep.gd").exists())
            self.assertTrue((root / "tools" / "keep.gd.uid").exists())
            self.assertFalse((root / "tools" / "tmp_probe.gd").exists())
            self.assertFalse((root / "tools" / "gone.gd.uid").exists())


if __name__ == "__main__":
    unittest.main()
