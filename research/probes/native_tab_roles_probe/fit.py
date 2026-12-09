# /// script
# dependencies = ["numpy", "scipy"]
# ///
"""Fit a spring to one layer property of a --motion capture.

usage: uv run fit.py <motion.jsonl> <layer id> <field> --from T --to T
           [--start V] [--end V] [--fix-response R] [--fix-ratio Z]
           [--fix-onset T] [--velocity] [--print]
Fields: x, y, w, h, cx, cy (window rect), bw, bh (bounds), px, py (position
in the superlayer), o (opacity), sx, sy (transform m11, m22), tx, ty (m41,
m42), cr (corner radius), f:<filter>:<input>.
The model is y(t) = start + (end - start) * s(t - onset), with s the step
response of a spring of the given response and damping ratio (and an
optional initial velocity in progress per second). Prints the fitted
response, damping ratio, onset and rms error in the field's units.
"""
import argparse
import json

import numpy as np
from scipy.optimize import least_squares


def spring(t, response, ratio, velocity=0.0):
    t = np.maximum(t, 0.0)
    omega = 2 * np.pi / response
    if ratio < 1:
        wd = omega * np.sqrt(1 - ratio**2)
        a = ratio * omega
        return 1 - np.exp(-a * t) * (np.cos(wd * t) + (a - velocity) / wd * np.sin(wd * t))
    if ratio > 1:
        root = np.sqrt(ratio**2 - 1)
        r1, r2 = -omega * (ratio - root), -omega * (ratio + root)
        c2 = (velocity + r1) / (r2 - r1)
        c1 = -1 - c2
        return 1 + c1 * np.exp(r1 * t) + c2 * np.exp(r2 * t)
    return 1 - (1 + (omega - velocity) * t) * np.exp(-omega * t)


def value(layer, field):
    x, y, w, h = layer["win"]
    if field.startswith("f:"):
        _, name, key = field.split(":")
        for f in layer.get("filters", []):
            if f["name"] == name and key in f["inputs"]:
                return float(f["inputs"][key])
        return None
    return {
        "x": x, "y": y, "w": w, "h": h, "cx": x + w / 2, "cy": y + h / 2,
        "o": layer["o"], "sx": layer["m"][0], "sy": layer["m"][3],
        "tx": layer["m"][4], "ty": layer["m"][5], "cr": layer["cr"],
        "bw": layer["b"][0], "bh": layer["b"][1], "px": layer["p"][0], "py": layer["p"][1],
    }[field]


def samples(path, layer_id, field, start, end):
    state = {}
    out = []
    with open(path) as handle:
        for line in handle:
            row = json.loads(line)
            if row["kind"] != "frame":
                continue
            for gone in row.get("gone", []):
                state.pop(gone, None)
            for layer in row["layers"]:
                state[layer["id"]] = layer
            if start <= row["t"] <= end and layer_id in state:
                v = value(state[layer_id], field)
                if v is not None:
                    out.append((row["t"], v))
    return np.array(out)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("path")
    parser.add_argument("layer")
    parser.add_argument("field")
    parser.add_argument("--from", dest="start", type=float, required=True)
    parser.add_argument("--to", dest="end", type=float, required=True)
    parser.add_argument("--start", dest="v0", type=float)
    parser.add_argument("--end", dest="v1", type=float)
    parser.add_argument("--fix-response", type=float)
    parser.add_argument("--fix-ratio", type=float)
    parser.add_argument("--fix-onset", type=float)
    parser.add_argument("--velocity", action="store_true")
    parser.add_argument("--print", action="store_true")
    args = parser.parse_args()
    data = samples(args.path, args.layer, args.field, args.start, args.end)
    t, y = data[:, 0], data[:, 1]
    v0 = y[0] if args.v0 is None else args.v0
    v1 = y[-1] if args.v1 is None else args.v1

    def unpack(p):
        i = 0
        response = args.fix_response if args.fix_response else p[i]
        i += 0 if args.fix_response else 1
        ratio = args.fix_ratio if args.fix_ratio else p[i]
        i += 0 if args.fix_ratio else 1
        onset = args.fix_onset if args.fix_onset is not None else p[i]
        i += 0 if args.fix_onset is not None else 1
        velocity = p[i] if args.velocity else 0.0
        return response, ratio, onset, velocity

    def residual(p):
        response, ratio, onset, velocity = unpack(p)
        return v0 + (v1 - v0) * spring(t - onset, response, ratio, velocity) - y

    guess = []
    lower = []
    upper = []
    if not args.fix_response:
        guess.append(0.4); lower.append(0.05); upper.append(3.0)
    if not args.fix_ratio:
        guess.append(0.85); lower.append(0.2); upper.append(2.5)
    if args.fix_onset is None:
        guess.append(t[0]); lower.append(t[0] - 0.3); upper.append(t[-1])
    if args.velocity:
        guess.append(0.0); lower.append(-50); upper.append(50)
    best = None
    for onset_guess in np.linspace(t[0] - 0.1, t[0] + 0.05, 7):
        if args.fix_onset is None:
            guess[len(guess) - (2 if args.velocity else 1)] = onset_guess
        result = least_squares(residual, guess, bounds=(lower, upper))
        if best is None or result.cost < best.cost:
            best = result
    response, ratio, onset, velocity = unpack(best.x)
    rms = float(np.sqrt(np.mean(best.fun**2)))
    peak = float(np.max(np.abs(best.fun)))
    print(json.dumps({
        "layer": args.layer, "field": args.field, "start": v0, "end": v1,
        "response": round(response, 4), "dampingRatio": round(ratio, 4),
        "onset": round(onset, 4), "velocity": round(velocity, 4),
        "rms": round(rms, 4), "maxError": round(peak, 4), "samples": len(t),
    }))
    if args.print:
        for ti, yi, ri in zip(t, y, best.fun):
            print("%.4f %.3f fit %.3f" % (ti, yi, yi + ri))


if __name__ == "__main__":
    main()
