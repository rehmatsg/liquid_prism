#!/usr/bin/env python3
"""Read a --motion capture (motion.jsonl).

usage:
  motion.py events <motion.jsonl> [--from T] [--to T] [--all]
      Springs, Core Animation animations, touches, keyboard notifications and
      marks in time order. --all keeps scroll-pocket springs and long stacks.
  motion.py layers <motion.jsonl> --at T [--match S]
      Layers present at time T (class, delegate, window rect, opacity).
  motion.py track <motion.jsonl> <selector> [--from T] [--to T] [--every]
      Per-frame values of the matched layer. Selector: id=<0x...>,
      cls=<substring>, del=<substring>, at=<x>,<y> (smallest layer containing
      the point), with #n to pick the n-th match; prints rows that change
      unless --every.
  motion.py markers <motion.jsonl> <markers.txt>
      XCUITest markers converted to capture time.
Times are seconds since the capture started (CACurrentMediaTime).
"""
import json
import re
import sys

NOISE = re.compile(r"destructor|destroy_helper|InstallHooks|_block_invoke(_\d+)? \+ \d+$|swift_exist|__CFRunLoop|CA::|_ZN2CA|setter|UIViewSpringAnimationBehavior init")


def load(path):
    with open(path) as handle:
        for line in handle:
            yield json.loads(line)


def option(args, name, default=None, cast=float):
    if name in args:
        index = args.index(name)
        value = args[index + 1]
        del args[index:index + 2]
        return cast(value)
    return default


def flag(args, name):
    if name in args:
        args.remove(name)
        return True
    return False


def short_stack(stack, count):
    lines = [s for s in stack if not NOISE.search(s)]
    return " / ".join(s[:70] for s in lines[:count])


def describe_animation(a):
    text = "%s %s dur %s" % (a["class"], a.get("keyPath", ""), a["duration"] if isinstance(a["duration"], str) else "%.4f" % a["duration"])
    if "stiffness" in a:
        text += " response %.4f ratio %.4f (m %g k %.3f c %.4f v %.3f settle %.3f)" % (
            a["response"], a["dampingRatio"], a["mass"], a["stiffness"], a["damping"], a["initialVelocity"], a["settlingDuration"])
    if "timing" in a:
        text += " timing %s %s" % (a["timing"]["c1"], a["timing"]["c2"])
    if a.get("additive"):
        text += " additive"
    if a.get("beginTime"):
        text += " begin %s" % a["beginTime"]
    for key in ("from", "to", "by"):
        if a.get(key) is not None:
            text += " %s %s" % (key, json.dumps(a[key])[:70])
    if "valueCount" in a:
        text += " values %d first %s last %s" % (a["valueCount"], json.dumps(a.get("firstValue"))[:50], json.dumps(a.get("lastValue"))[:50])
    if "animations" in a:
        text += " group[" + "; ".join(describe_animation(c) for c in a["animations"]) + "]"
    if "properties" in a:
        text += " props %s" % json.dumps(a["properties"])[:200]
    return text


def events(path, args):
    start = option(args, "--from", -1)
    end = option(args, "--to", 1e9)
    every = flag(args, "--all")
    for row in load(path):
        t = row.get("t", 0)
        if not start <= t <= end:
            continue
        kind = row["kind"]
        if kind == "spring":
            if not every and "_updatePockets" in " ".join(row["stack"][:4]):
                continue
            print("%8.4f SPRING %s %s | %s" % (t, row["method"], json.dumps(row["args"]), short_stack(row["stack"], 12 if every else 5)))
        elif kind == "anim":
            if not every and "ScrollEdgeEffect" in row["chain"]:
                continue
            print("%8.4f ANIM %s key=%s layer %s %s del=%s chain=%s win=%s\n           %s\n           | %s" % (
                t, row["layerClass"], row["key"], row["layer"], "", row["delegate"], row["chain"][:90], row["win"],
                describe_animation(row["anim"]), short_stack(row["stack"], 12 if every else 6)))
        elif kind == "touch":
            print("%8.4f TOUCH phase %d at %.0f,%.0f (event %.4f)" % (t, row["phase"], row["x"], row["y"], row["tsTouch"]))
        elif kind == "keyboard":
            print("%8.4f KEYBOARD %s %s" % (t, row["name"], json.dumps(row["userInfo"])))
        elif kind == "mark":
            print("%8.4f MARK %s" % (t, row["name"]))


def frames(path):
    state = {}
    for row in load(path):
        if row["kind"] != "frame":
            continue
        for gone in row.get("gone", []):
            state.pop(gone, None)
        for layer in row["layers"]:
            state[layer["id"]] = layer
        yield row, state


def contains(win, x, y):
    return win[0] <= x <= win[0] + win[2] and win[1] <= y <= win[1] + win[3]


def select(state, selector):
    base, _, index = selector.partition("#")
    kind, _, value = base.partition("=")
    if kind == "id":
        hits = [state[value]] if value in state else []
    elif kind == "cls":
        hits = [l for l in state.values() if value in l["cls"]]
    elif kind == "del":
        hits = [l for l in state.values() if value in l["del"]]
    elif kind == "at":
        x, y = (float(v) for v in value.split(","))
        hits = sorted((l for l in state.values() if contains(l["win"], x, y)), key=lambda l: l["win"][2] * l["win"][3])
    else:
        raise SystemExit("unknown selector " + selector)
    n = int(index) if index else 0
    return hits[n] if n < len(hits) else None


def layer_text(layer):
    text = "win %s o %.3f m %s cr %.2f" % ([round(v, 2) for v in layer["win"]], layer["o"], layer["m"], layer["cr"])
    if layer.get("h"):
        text += " hidden"
    if layer.get("filters"):
        text += " filters %s" % json.dumps([(f["name"], f["inputs"]) for f in layer["filters"]])[:240]
    if layer.get("x"):
        keep = {k: v for k, v in layer["x"].items() if not isinstance(v, (dict, list)) or k in ("shape", "cornerRadii", "effect")}
        text += " x %s" % json.dumps(keep)[:300]
    return text


def layers(path, args):
    at = option(args, "--at")
    match = option(args, "--match", "", str)
    for row, state in frames(path):
        if row["t"] >= at:
            for layer in sorted(state.values(), key=lambda l: (l["win"][1], l["win"][0])):
                label = "%s %s %s" % (layer["cls"], layer["del"], layer.get("text", layer.get("img", "")))
                if match in label:
                    print("%s parent %s %s | %s" % (layer["id"], layer["parent"], label[:90], layer_text(layer)))
            return


def track(path, args):
    selector = args[0]
    start = option(args, "--from", -1)
    end = option(args, "--to", 1e9)
    every = flag(args, "--every")
    last = None
    for row, state in frames(path):
        t = row["t"]
        if not start <= t <= end:
            continue
        layer = select(state, selector)
        text = layer_text(layer) if layer else "-"
        if every or text != last:
            print("%8.4f (tt %8.4f) %s" % (t, row["tt"], text))
            last = text


def markers(path, args):
    header = next(load(path))
    with open(args[0]) as handle:
        for line in handle:
            stamp, _, name = line.strip().partition(" ")
            print("%8.4f %s" % (float(stamp) - header["start"], name))


def main():
    args = sys.argv[1:]
    if len(args) < 2:
        raise SystemExit(__doc__)
    command, path, rest = args[0], args[1], args[2:]
    {"events": events, "layers": layers, "track": track, "markers": markers}[command](path, rest)


if __name__ == "__main__":
    main()
