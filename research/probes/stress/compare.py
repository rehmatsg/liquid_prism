#!/usr/bin/env python3
"""Diff two glass stress reports and flag regressions (see README.md).

  research/probes/stress/compare.py base/prism_stress_report.json head/prism_stress_report.json
  research/probes/stress/compare.py base.json head.json --threshold 15 --min-ms 1

Prints a markdown table per phase. A time percentile regresses when it grows
by more than --threshold percent and by more than --min-ms; a missed-frame
count regresses when its share of the phase's frames grows by more than
--missed-points percentage points; peak memory regresses when it grows by
more than --memory-threshold percent. Exits 1 when anything regressed, 2 when
the reports cannot be compared.
"""

from __future__ import annotations

import argparse
import json
import sys
from dataclasses import dataclass
from pathlib import Path

SCHEMA = "liquid_prism.stress/1"
TIMES = [(group, p) for group in ("buildMs", "rasterMs") for p in ("p50", "p90", "p99", "max")]
MISSED = ("missed60", "missed120")
DEVICE_KEYS = ("platform", "os", "buildMode", "logicalSize", "devicePixelRatio", "refreshRate")


@dataclass
class Limits:
    threshold: float = 10.0
    min_ms: float = 0.5
    missed_points: float = 2.0
    memory_threshold: float = 10.0


@dataclass
class Row:
    phase: str
    metric: str
    base: float | None
    head: float | None
    change: str
    regressed: bool


def load(path: Path) -> dict:
    report = json.loads(path.read_text())
    if report.get("schema") != SCHEMA:
        raise ValueError(f"{path}: schema {report.get('schema')!r}, expected {SCHEMA!r}")
    return report


def percent(base: float, head: float) -> float:
    return (head - base) / base * 100 if base else (0.0 if head == base else float("inf"))


def compare_phase(name: str, base: dict, head: dict, limits: Limits) -> list[Row]:
    rows = []
    for group, p in TIMES:
        b, h = base[group][p], head[group][p]
        if b is None or h is None:
            continue
        change = percent(b, h)
        regressed = p != "max" and change > limits.threshold and h - b > limits.min_ms
        rows.append(Row(name, f"{group[:-2]} {p}", b, h, f"{change:+.1f}%", regressed))
    for key in MISSED:
        b_rate = base[key] / base["frames"] * 100 if base["frames"] else 0.0
        h_rate = head[key] / head["frames"] * 100 if head["frames"] else 0.0
        points = h_rate - b_rate
        rows.append(Row(name, f"{key} (% of frames)", round(b_rate, 2), round(h_rate, 2),
                        f"{points:+.2f} pt", points > limits.missed_points))
    b, h = base.get("peakRssMb"), head.get("peakRssMb")
    if b is not None and h is not None:
        change = percent(b, h)
        rows.append(Row(name, "peakRssMb", b, h, f"{change:+.1f}%", change > limits.memory_threshold))
    return rows


def compare(base: dict, head: dict, limits: Limits) -> tuple[list[Row], list[str]]:
    notes = []
    for key in DEVICE_KEYS:
        if base["device"].get(key) != head["device"].get(key):
            notes.append(f"device {key} differs: {base['device'].get(key)} vs {head['device'].get(key)}")
    head_phases = {phase["name"]: phase for phase in head["phases"]}
    rows = []
    for phase in base["phases"]:
        other = head_phases.pop(phase["name"], None)
        if other is None:
            notes.append(f"{phase['name']}: missing from head")
        elif phase["status"] != "ran" or other["status"] != "ran":
            notes.append(f"{phase['name']}: not compared ({phase['status']} vs {other['status']})")
        else:
            rows += compare_phase(phase["name"], phase, other, limits)
    notes += [f"{name}: only in head" for name in head_phases]
    rows += compare_phase("total", base["total"], head["total"], limits)
    return rows, notes


def number(value: float | None) -> str:
    return "-" if value is None else f"{value:.2f}"


def render(base: dict, head: dict, rows: list[Row], notes: list[str]) -> str:
    lines = [f"# Glass stress: {base['label']} -> {head['label']}", ""]
    lines += [f"- {note}" for note in notes]
    if notes:
        lines.append("")
    lines += ["| Phase | Metric | Base | Head | Change | |", "| --- | --- | ---: | ---: | ---: | --- |"]
    lines += [f"| {r.phase} | {r.metric} | {number(r.base)} | {number(r.head)} | {r.change} | "
              f"{'REGRESSION' if r.regressed else ''} |" for r in rows]
    regressions = [r for r in rows if r.regressed]
    lines += ["", f"{len(regressions)} regression(s)."]
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("base", type=Path)
    p.add_argument("head", type=Path)
    p.add_argument("--threshold", type=float, default=Limits.threshold,
                   help="percent growth of a time percentile that counts as a regression (default 10)")
    p.add_argument("--min-ms", type=float, default=Limits.min_ms,
                   help="smallest absolute growth in ms that counts (default 0.5)")
    p.add_argument("--missed-points", type=float, default=Limits.missed_points,
                   help="percentage-point growth of missed frames that counts (default 2)")
    p.add_argument("--memory-threshold", type=float, default=Limits.memory_threshold,
                   help="percent growth of peak memory that counts (default 10)")
    args = p.parse_args(argv)
    try:
        base, head = load(args.base), load(args.head)
    except (OSError, ValueError) as error:
        print(error, file=sys.stderr)
        return 2
    limits = Limits(args.threshold, args.min_ms, args.missed_points, args.memory_threshold)
    rows, notes = compare(base, head, limits)
    print(render(base, head, rows, notes))
    return 1 if any(r.regressed for r in rows) else 0


if __name__ == "__main__":
    sys.exit(main())
