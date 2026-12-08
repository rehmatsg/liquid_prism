#!/usr/bin/env python3
"""Summarise bar item tracks from the probe's per-frame samples.

usage: analyze.py <samples.jsonl> [--csv out.csv] [--all]

For every glass capsule (UIPlatformGlassInteractionView), symbol image view and
navigation title label it prints the state before the transition, the state
after it, extremes, and when it started and stopped changing. Times are seconds
from the trigger: the touch-up of the last tap for push/pop/present, the touch-down
of the edge swipe for swipe runs. Frames are presentation frames in window points;
opacity is the product of the presentation opacities of the view and its ancestors.
"""
import json
import math
import sys


def spring(t, response, damping, v0=0.0):
    """Unit step response of a damped spring with initial velocity v0 (progress per second)."""
    if t <= 0:
        return 0.0
    w = 2 * math.pi / response
    if damping >= 1:
        return 1 - math.exp(-w * t) * (1 + (w - v0) * t)
    wd = w * math.sqrt(1 - damping * damping)
    return 1 - math.exp(-damping * w * t) * (math.cos(wd * t) + (damping * w - v0) / wd * math.sin(wd * t))


def fit_spring(samples, velocities=(0.0,), delay_span=0.2):
    """Grid-fits a unit spring (response, damping ratio, start delay, initial velocity) to (t, progress) samples."""
    best = None
    for v0 in velocities:
        for delay_i in range(0, int(delay_span / 0.005) + 1):
            delay = samples[0][0] - 0.05 + delay_i * 0.005
            for r_i in range(30, 161):
                response = r_i * 0.005
                for d_i in range(50, 101, 2):
                    damping = d_i / 100
                    err = 0.0
                    for t, p in samples:
                        err += (spring(t - delay, response, damping, v0) - p) ** 2
                    if best is None or err < best[0]:
                        best = (err, response, damping, delay, v0)
    err, response, damping, delay, v0 = best
    if len(velocities) > 1:
        return response, damping, delay, math.sqrt(err / len(samples)), v0
    return response, damping, delay, math.sqrt(err / len(samples))


def load(path):
    rows = [json.loads(line) for line in open(path)]
    header = rows[0]
    frames = rows[1:]
    meta = {}
    events = []
    for r in frames:
        for m in r.get("new", []):
            meta[m["id"]] = m
        for e in r.get("ev", []):
            e["frameT"] = r["t"]
            events.append(e)
    return header, frames, meta, events


def ancestors(meta, vid):
    out = []
    while vid in meta and meta[vid]["parent"]:
        vid = meta[vid]["parent"]
        out.append(meta[vid]["cls"])
    return out


CHILDREN = {}


def children(meta, vid):
    if not CHILDREN:
        for k, m in meta.items():
            CHILDREN.setdefault(m["parent"], []).append(k)
    out = []
    stack = list(CHILDREN.get(vid, []))
    while stack:
        k = stack.pop()
        out.append(k)
        stack.extend(CHILDREN.get(k, []))
    return out


def role(meta, vid):
    m = meta[vid]
    cls = m["cls"]
    anc = ancestors(meta, vid)
    in_nav = any("NavigationBar" in a for a in anc)
    in_floating = any("FloatingBar" in a for a in anc)
    area = "nav" if in_nav else "bottom" if in_floating else "other"
    if "GlassInteractionView" in cls:
        if "UILabel" in [meta[c]["cls"] for c in children(meta, vid)]:
            return area, "titlebox"
        return area, "capsule"
    if "ParallaxTransitionCardView" in cls:
        return area, "card"
    if "ParallaxDimmingView" in cls and not any("Card" in a for a in anc):
        return area, "dimming"
    if "ViewControllerMatchingView" in cls:
        return area, "matching"
    if "NavigationStackHostingController" in cls:
        return area, "page"
    if cls == "UIImageView" and m.get("sym"):
        return area, "glyph"
    if cls == "UILabel" and in_nav:
        return area, "title"
    return None


def trigger(run, events):
    touches = [e for e in events if e["name"] == "touch"]
    if not touches:
        return events[0]["t"] if events else 0
    if run.startswith("swipe"):
        began = [e for e in touches if e["phase"] == "began"]
        return began[-1]["touchTime"]
    ended = [e for e in touches if e["phase"] in ("ended", "cancelled")]
    if run == "present":
        return ended[0]["touchTime"]
    return ended[-1]["touchTime"]


def main():
    path = sys.argv[1]
    header, frames, meta, events = load(path)
    run = header["run"]
    t0 = trigger(run, events)
    tracks = {}
    for r in frames:
        t = r["t"] - t0
        for v in r["v"]:
            vid = v[0]
            if vid not in meta:
                continue
            rl = role(meta, vid)
            if not rl:
                continue
            label = v[6] if len(v) > 6 and isinstance(v[6], str) else meta[vid].get("sym") or meta[vid].get("txt") or ""
            tracks.setdefault(vid, {"role": rl, "label": label, "pts": []})["pts"].append((round(t, 4), *v[1:6]))
            tracks[vid]["label"] = label or tracks[vid]["label"]
    print(f"# {path}  scene={header['scene']} run={run} os={header['os']}")
    for e in events:
        if e["name"] != "touch" or e["phase"] in ("began", "ended", "cancelled"):
            extra = {k: v for k, v in e.items() if k not in ("t", "frameT", "name", "touchTime")}
            print(f"  event {e['name']:<10} t={e.get('touchTime', e['t']) - t0:+.3f} {extra}")
    moves = [e for e in events if e["name"] == "touch" and e["phase"] == "moved"]
    if moves:
        last = moves[-1]
        print(f"  last move t={last['touchTime'] - t0:+.3f} x={last['x']:.1f}")
    lo = -0.3
    hi = max(p[0] for tr in tracks.values() for p in tr["pts"])
    def diff(a, b):
        return max(abs(a[i] - b[i]) for i in range(1, 5)) > 0.5 or abs(a[5] - b[5]) > 0.02
    tc = None
    for tr in tracks.values():
        if tr["role"][1] == "card":
            pts = [p for p in tr["pts"] if p[0] >= lo]
            moved = [p for p in pts if diff(p, pts[0])]
            if moved and (tc is None or moved[0][0] < tc):
                tc = moved[0][0]
    if tc is not None:
        print(f"  page card starts moving at {tc:+.3f}; times in [] below are relative to it")
    rel = lambda t: "" if tc is None or t is None else f"[{t - tc:+.3f}]"
    for vid, tr in sorted(tracks.items(), key=lambda kv: (kv[1]["role"], kv[1]["pts"][0][1])):
        pts = [p for p in tr["pts"] if p[0] >= lo]
        if not pts:
            continue
        first, last = pts[0], pts[-1]
        changed = [p for p in pts if diff(p, first)]
        unsettled = [p for p in pts if diff(p, last)]
        start = changed[0][0] if changed else None
        settle = unsettled[-1][0] if unsettled else None
        gone = last[0] < hi - 0.1
        w = [p[3] for p in pts]
        h = [p[4] for p in pts]
        o = [p[5] for p in pts]
        area, kind = tr["role"]
        print(f"  {area:6} {kind:7} {tr['label'][:18]:18} id={vid[-5:]} "
              f"from[{first[0]:+.2f}] {first[1]:.1f},{first[2]:.1f} {first[3]:.1f}x{first[4]:.1f} o{first[5]:.2f} "
              f"to[{last[0]:+.2f}] {last[1]:.1f},{last[2]:.1f} {last[3]:.1f}x{last[4]:.1f} o{last[5]:.2f} "
              f"w[{min(w):.1f},{max(w):.1f}] h[{min(h):.1f},{max(h):.1f}] o[{min(o):.2f},{max(o):.2f}] "
              f"move {start if start is None else f'{start:+.3f}'}{rel(start)}..{settle if settle is None else f'{settle:+.3f}'}{rel(settle)}"
              f" wmax@{rel(max(pts, key=lambda p: p[3])[0])} hmax@{rel(max(pts, key=lambda p: p[4])[0])}"
              f"{' REMOVED' if gone else ''}")
    if "--fit" in sys.argv:
        names = ["x", "y", "w", "h", "o"]
        for vid, tr in tracks.items():
            pts = [p for p in tr["pts"] if p[0] >= lo]
            if len(pts) < 5:
                continue
            for k in range(1, 6):
                v0, v1 = pts[0][k], pts[-1][k]
                span = v1 - v0
                if abs(span) < (0.3 if k == 5 else 3):
                    continue
                moving = [p for p in pts if abs(p[k] - v0) > abs(span) * 0.01]
                if not moving:
                    continue
                t_start = moving[0][0]
                window = [p for p in pts if t_start - 0.05 <= p[0] <= t_start + 1.2]
                samples = [(p[0], (p[k] - v0) / span) for p in window]
                response, damping, delay, rms = fit_spring(samples)
                peak = max(q for _, q in samples) if span else 0
                print(f"  fit {tr['role'][1]:8} {tr['label'][:16]:16} {names[k-1]} {v0:.1f}->{v1:.1f} "
                      f"response {response:.3f} damping {damping:.2f} start {delay:+.3f} rms {rms:.3f} peak {peak:.3f}")
    if "--csv" in sys.argv:
        out = sys.argv[sys.argv.index("--csv") + 1]
        with open(out, "w") as f:
            f.write("t,id,area,kind,label,x,y,w,h,opacity\n")
            for vid, tr in tracks.items():
                for p in tr["pts"]:
                    f.write(f"{p[0]},{vid[-5:]},{tr['role'][0]},{tr['role'][1]},{tr['label']},{p[1]},{p[2]},{p[3]},{p[4]},{p[5]}\n")


if __name__ == "__main__":
    main()
