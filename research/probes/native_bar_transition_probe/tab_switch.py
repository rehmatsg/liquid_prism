#!/usr/bin/env python3
"""Summarise what the bars do across each tab tap in a tab-switch run.

usage: tab_switch.py <samples.jsonl> [...]

For each tap that changes the selection, it lists every bar element (navigation
bar titles, labels, symbols and glass capsules, bottom toolbar items, and the
tab pages) that is visible before or after the tap, with its frame and opacity
on both sides. An element whose position, size or opacity takes values between
its two end states over more than one frame is reported as animated, with when
it started and settled and how far it travelled; anything else is an instant
swap. Times are seconds from the touch-up of the tap, in display frames.
"""
import json
import sys

from analyze import ancestors, load, role

WINDOW = (-0.2, 1.2)
VISIBLE = 0.02


def element(meta, vid, pts):
    r = role(meta, vid)
    if r and (r[0] != "other" or r[1] == "page"):
        return r
    m = meta[vid]
    if m["cls"] == "UILabel" or (m["cls"] == "UIImageView" and m.get("sym")) or "GlassInteractionView" in m["cls"]:
        anc = " ".join(ancestors(meta, vid))
        area = "tabbar" if "TabBar" in anc or "TabHost" in anc else "chrome"
        return area, "label" if m["cls"] == "UILabel" else "glyph" if m["cls"] == "UIImageView" else "capsule"
    return None


def describe(p):
    if p is None or p[5] < VISIBLE:
        return "hidden"
    return f"{p[1]:.1f},{p[2]:.1f} {p[3]:.1f}x{p[4]:.1f} o{p[5]:.2f}"


def summarise(path):
    header, frames, meta, events = load(path)
    taps = [e for e in events if e["name"] == "touch" and e["phase"] == "ended"]
    selections = [e for e in events if e["name"] == "selection"]
    print(f"# {header['scene']} run={header['run']} os={header['os']}")
    for sel in selections:
        tap = max((e for e in taps if e["frameT"] <= sel["frameT"] + 0.05), key=lambda e: e["frameT"], default=None)
        t0 = tap["frameT"] if tap else sel["frameT"]
        window = [f for f in frames if WINDOW[0] <= f["t"] - t0 <= WINDOW[1]]
        times = [f["t"] - t0 for f in window]
        tracks = {}
        for i, f in enumerate(window):
            for v in f["v"]:
                if v[0] in meta:
                    tracks.setdefault(v[0], {})[i] = v
        print(f"\n  tap -> {sel['value']}")
        rows = []
        for vid, by_frame in tracks.items():
            pts = [(times[i], *by_frame[i][1:6]) for i in sorted(by_frame)]
            kind = element(meta, vid, pts)
            if not kind:
                continue
            before = by_frame.get(0)
            after = by_frame.get(len(window) - 1)
            b = (0, *before[1:6]) if before else None
            a = (0, *after[1:6]) if after else None
            if (b is None or b[5] < VISIBLE) and (a is None or a[5] < VISIBLE):
                continue
            visible = [p for p in pts if p[5] >= VISIBLE]
            between = []
            if b and a and b[5] >= VISIBLE and a[5] >= VISIBLE:
                def off(p, ref):
                    return max(abs(p[k] - ref[k]) for k in range(1, 5)) > 0.5 or abs(p[5] - ref[5]) > 0.02
                between = [p for p in pts if off(p, b) and off(p, a)]
            else:
                between = [p for p in pts if 0.02 < p[5] < 0.98]
            appear = visible[0][0] if visible and (b is None or b[5] < VISIBLE) else None
            vanish = next((t for t in times if t > visible[-1][0]), None) if visible and (a is None or a[5] < VISIBLE) else None
            label = meta[vid].get("txt") or meta[vid].get("sym") or ""
            if len(between) > 1:
                travel = max(max(abs(p[k] - q[k]) for p in pts for q in pts) for k in (1, 2))
                ops = [p[5] for p in pts]
                motion = (f"ANIMATED {between[0][0]:+.3f}..{between[-1][0]:+.3f} "
                          f"({len(between)} frames, travel {travel:.1f} pt, o[{min(ops):.2f},{max(ops):.2f}])")
            else:
                at = appear if appear is not None else vanish
                motion = "instant" + (f" @{at:+.3f}" if at is not None else "")
                if between:
                    motion += f" (1 frame at o{between[0][5]:.2f})"
            rows.append((kind, label, describe(b), describe(a), motion, vid))
        for kind, label, b, a, motion, vid in sorted(rows, key=lambda r: (r[0][0], r[0][1], r[1])):
            print(f"    {kind[0]:6} {kind[1]:8} {label[:24]:24} {b:34} -> {a:34} {motion}")


if __name__ == "__main__":
    for p in sys.argv[1:]:
        summarise(p)
