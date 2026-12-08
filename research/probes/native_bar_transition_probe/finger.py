#!/usr/bin/env python3
"""Prints how an interactive back swipe follows the finger.

usage: finger.py <scene-swipe*.jsonl> [step seconds]

Columns: time from touch-down, finger x (last touch sample at or before the
frame), x of the top page card (_UIParallaxTransitionCardView), x of the page
underneath, opacity of the dimming view over the page underneath, x of the
outgoing and incoming navigation titles' matching views, and the frames of the
navigation-bar glass capsules (x, width, opacity).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from analyze import fit_spring


def main():
    path = sys.argv[1]
    step = float(sys.argv[2]) if len(sys.argv) > 2 else 0.1
    rows = [json.loads(line) for line in open(path)]
    frames = rows[1:]
    meta = {}
    touches = []
    for r in frames:
        for m in r.get("new", []):
            meta[m["id"]] = m
        for e in r.get("ev", []):
            if e["name"] == "touch":
                touches.append(e)
    began = [e for e in touches if e["phase"] == "began"][-1]
    t0 = began["touchTime"]
    swipe = [e for e in touches if e["touchTime"] >= t0]
    end = [e for e in swipe if e["phase"] in ("ended", "cancelled")]
    t_end = end[0]["touchTime"] - t0 if end else None
    print(f"# {path}: release at {t_end:+.3f}" if t_end is not None else f"# {path}")
    if t_end is not None:
        after = []
        for r in frames:
            t = r["t"] - t0
            xs = [v[1] for v in r["v"] if v[0] in meta and "ParallaxTransitionCardView" in meta[v[0]]["cls"]]
            if xs and t >= t_end - 0.05:
                after.append((t, max(xs)))
        if len(after) > 3:
            x0 = [x for t, x in after if t <= t_end]
            x0 = x0[-1] if x0 else after[0][1]
            target = 402.0 if after[-1][1] > x0 else 0.0
            samples = [(t, (x - x0) / (target - x0)) for t, x in after if t >= t_end]
            response, damping, delay, rms, v0 = fit_spring(samples, velocities=[i * 1.0 for i in range(0, 21)], delay_span=0.1)
            print(f"# card after release: {x0:.1f} -> {target:.0f}, last sample {after[-1][0]:+.3f} at {after[-1][1]:.1f}; "
                  f"spring fit response {response:.3f} damping {damping:.2f} initial velocity {v0:.1f}/s "
                  f"({v0 * abs(target - x0):.0f} pt/s) start {delay - t_end:+.3f} after release rms {rms:.3f}")
    print("t       finger  card    under   dim    capsules (x w o)")
    last_t = -1e9
    for r in frames:
        t = r["t"] - t0
        if t < -0.05 or t > (t_end or 0) + 1.2:
            continue
        if t - last_t < step:
            continue
        last_t = t
        fx = None
        for e in swipe:
            if e["touchTime"] - t0 <= t:
                fx = e["x"]
        card = under = dim = None
        caps = []
        for v in r["v"]:
            m = meta.get(v[0])
            if not m:
                continue
            c = m["cls"]
            if "ParallaxTransitionCardView" in c:
                card = v[1] if card is None else max(card, v[1])
            elif "NavigationStackHostingController" in c and v[1] < 0:
                under = v[1]
            elif "ParallaxDimmingView" in c and v[3] > 300 and v[1] == 0:
                dim = v[5]
            elif "GlassInteractionView" in c and v[4] >= 30:
                caps.append(f"{v[1]:.1f}/{v[3]:.1f}/{v[5]:.2f}")
        fmt = lambda x: "   -  " if x is None else f"{x:6.1f}"
        print(f"{t:+.3f} {fmt(fx)} {fmt(card)} {fmt(under)} {'  -  ' if dim is None else f'{dim:.3f}'}  {' '.join(caps)}")


if __name__ == "__main__":
    main()
