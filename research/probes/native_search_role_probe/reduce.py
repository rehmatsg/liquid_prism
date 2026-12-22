#!/usr/bin/env python3
"""Reduces captures to the frames Prism lays out, as one JSON list of cases.

usage: reduce.py <out.json> <capture.jsonl>...
"""
import json
import pathlib
import sys


def frames(record):
    found = {}
    for e in record["elements"]:
        cls = e["c"]
        if "20_UITabBarPlatterView" in cls or e["a"] < 0.5:
            continue
        if cls.endswith("_UITabBarItemPlatterView"):
            x, y, w, h = e["f"]
            found["circle" if abs(w - h) < 1 else "housing"] = e["f"]
        elif cls.endswith("_UITabBarPlatterView"):
            found.setdefault("platters", []).append(e["f"])
        elif cls.endswith("HostedSearchContainer"):
            found["group"] = e["f"]
    group = found.get("group")
    for f in found.pop("platters", []):
        inside = group and f[1] == group[1] and f[0] >= group[0] - 1 and f[0] + f[2] <= group[0] + group[2] + 1
        if not inside:
            found["collapsed"] = f
        elif abs(f[2] - f[3]) < 1:
            found["close"] = f
        else:
            found["field"] = f
    return found


def main():
    cases = []
    for path in map(pathlib.Path, sys.argv[2:]):
        posture = None
        steps = {}
        for line in path.open():
            r = json.loads(line)
            if r["kind"] == "posture":
                posture = r
            elif r["kind"] == "snapshot" and r["mode"] == "auto" and r["scene"].startswith("activation") and posture:
                key = (r["posture"], r["scene"])
                case = steps.setdefault(key, {
                    "device": path.stem, "posture": r["posture"], "scene": r["scene"], "window": posture["window"],
                    "safeArea": posture["safeArea"], "edge": posture["edge"], "regions": posture["regions"],
                    "orientation": posture["orientation"], "steps": {}})
                case["steps"][r["step"]] = {"keyboard": r["keyboard"], **frames(r)}
        cases += steps.values()
    pathlib.Path(sys.argv[1]).write_text(json.dumps(cases, indent=1))
    print(len(cases), "cases")


if __name__ == "__main__":
    main()
