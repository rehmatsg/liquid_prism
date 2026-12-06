"""Tests for compare.py: python3 -m unittest discover -s research/probes/stress"""

from __future__ import annotations

import copy
import io
import json
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path

import compare


def metrics(build: float, raster: float, frames: int = 100, missed60: int = 0, missed120: int = 0) -> dict:
    return {
        "frames": frames,
        "buildMs": {"p50": build, "p90": build * 2, "p99": build * 3, "max": build * 4},
        "rasterMs": {"p50": raster, "p90": raster * 2, "p99": raster * 3, "max": raster * 4},
        "missed60": missed60,
        "missed120": missed120,
    }


def report(label: str = "base", raster: float = 4.0, missed120: int = 1, rss: float = 300.0) -> dict:
    ran = {"name": "scroll-fling", "status": "ran", "skipReason": None,
           **metrics(2.0, raster, missed120=missed120), "peakRssMb": rss}
    skipped = {"name": "platform-view", "status": "skipped", "skipReason": "no view",
               **{key: None for key in ("frames", "missed60", "missed120", "peakRssMb")},
               "buildMs": dict.fromkeys(("p50", "p90", "p99", "max")),
               "rasterMs": dict.fromkeys(("p50", "p90", "p99", "max"))}
    return {
        "schema": compare.SCHEMA,
        "label": label,
        "device": {"platform": "iOS", "os": "27.1", "buildMode": "profile",
                   "logicalSize": [402, 874], "devicePixelRatio": 3, "refreshRate": 120},
        "phases": [ran, skipped],
        "total": metrics(2.0, raster, missed120=missed120),
    }


def regressions(base: dict, head: dict, **limits: float) -> set[tuple[str, str]]:
    rows, _ = compare.compare(base, head, compare.Limits(**limits))
    return {(r.phase, r.metric) for r in rows if r.regressed}


class CompareTest(unittest.TestCase):
    def test_identical_reports_pass(self) -> None:
        self.assertEqual(regressions(report(), report()), set())

    def test_flags_time_growth_over_threshold_and_floor(self) -> None:
        flagged = regressions(report(), report(raster=4.5))
        self.assertIn(("scroll-fling", "raster p90"), flagged)
        self.assertIn(("scroll-fling", "raster p99"), flagged)
        self.assertNotIn(("scroll-fling", "raster p50"), flagged, "12.5% but only 0.5 ms")
        self.assertNotIn(("scroll-fling", "raster max"), flagged, "max is reported, never flagged")

    def test_ignores_growth_below_the_absolute_floor(self) -> None:
        self.assertEqual(regressions(report(raster=1.0), report(raster=1.2), min_ms=1.0), set())

    def test_flags_missed_frame_share(self) -> None:
        flagged = regressions(report(missed120=1), report(missed120=5))
        self.assertIn(("scroll-fling", "missed120 (% of frames)"), flagged)
        self.assertIn(("total", "missed120 (% of frames)"), flagged)

    def test_flags_memory_growth(self) -> None:
        self.assertIn(("scroll-fling", "peakRssMb"), regressions(report(), report(rss=360.0)))

    def test_notes_skipped_phases_and_device_changes(self) -> None:
        head = report()
        head["device"]["refreshRate"] = 60
        _, notes = compare.compare(report(), head, compare.Limits())
        self.assertIn("device refreshRate differs: 120 vs 60", notes)
        self.assertIn("platform-view: not compared (skipped vs skipped)", notes)

    def test_exit_codes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            paths = {}
            for name, data in {"base": report(), "same": report("same"), "slow": report("slow", raster=8.0),
                               "old": {**report(), "schema": "liquid_prism.stress/0"}}.items():
                paths[name] = Path(tmp) / f"{name}.json"
                paths[name].write_text(json.dumps(data))
            with redirect_stdout(io.StringIO()) as out:
                self.assertEqual(compare.main([str(paths["base"]), str(paths["same"])]), 0)
                self.assertEqual(compare.main([str(paths["base"]), str(paths["slow"])]), 1)
            self.assertIn("REGRESSION", out.getvalue())
            with redirect_stderr(io.StringIO()):
                self.assertEqual(compare.main([str(paths["base"]), str(paths["old"])]), 2)

    def test_does_not_mutate_inputs(self) -> None:
        base, head = report(), report(raster=9.0)
        before = copy.deepcopy((base, head))
        compare.compare(base, head, compare.Limits())
        self.assertEqual((base, head), before)


if __name__ == "__main__":
    unittest.main()
