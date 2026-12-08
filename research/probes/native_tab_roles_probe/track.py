#!/usr/bin/env python3
"""Track chosen views through frames.jsonl and print rows where any changes.

usage: track.py <frames.jsonl> <selector>... [--from T] [--to T] [--all]
Selectors (first matching view in each frame, or the n-th with #n):
  c=<class substring>[#n]   view class contains the substring
  img=<symbol>[#n]          UIImageView showing that SF Symbol
  text=<string>[#n]         UILabel or text field with that text
  +offset +placement +safe +keyboard +selection +search   scalar columns
Times are the app's systemUptime (shared with the XCUITest markers) unless --rel.
"""
import json
import sys


def match(view, sel):
    kind, _, value = sel.partition("=")
    if kind == "c":
        return value in view["c"]
    if kind == "img":
        return ("symbol(system: %s)" % value) in view.get("image", "")
    if kind == "text":
        return view.get("text") == value
    return False


def pick(views, sel):
    base, _, index = sel.partition("#")
    hits = [v for v in views if match(v, base)]
    n = int(index) if index else 0
    return hits[n] if n < len(hits) else None


def fmt(v):
    if v is None:
        return "-"
    f = v["f"]
    s = "%.1f,%.1f %.1fx%.1f a%.2f" % (f[0], f[1], f[2], f[3], v["a"])
    for key in ("tintRGBA", "textRGBA"):
        if v.get(key):
            c = v[key]
            s += " rgb(%d,%d,%d)" % (round(c[0] * 255), round(c[1] * 255), round(c[2] * 255))
            break
    return s


def main():
    args = sys.argv[1:]
    path = args.pop(0)
    start = end = None
    show_all = "--all" in args
    rel = "--rel" in args
    args = [a for a in args if a not in ("--all", "--rel")]
    if "--from" in args:
        i = args.index("--from"); start = float(args[i + 1]); del args[i:i + 2]
    if "--to" in args:
        i = args.index("--to"); end = float(args[i + 1]); del args[i:i + 2]
    last = None
    for line in open(path):
        row = json.loads(line)
        t = row["rel"] if rel else row["t"]
        if start is not None and t < start or end is not None and t > end:
            continue
        cols = []
        for sel in args:
            if sel == "+offset":
                cols.append("off=%s" % (round(row["offset"], 1) if "offset" in row else "-"))
            elif sel == "+placement":
                cols.append("pl=%s" % row.get("placement"))
            elif sel == "+safe":
                cols.append("safe=%s" % row.get("safeArea"))
            elif sel == "+keyboard":
                cols.append("kb=%s" % row.get("keyboard"))
            elif sel == "+selection":
                cols.append("sel=%s" % row.get("selection"))
            elif sel == "+search":
                cols.append("search=%s" % row.get("searchPresented"))
            else:
                cols.append("%s[%s]" % (sel, fmt(pick(row["views"], sel))))
        key = tuple(cols)
        if show_all or key != last or row.get("events"):
            ev = (" EVENTS " + ";".join(row["events"])) if row.get("events") else ""
            print("%.4f  %s%s" % (t, "  ".join(cols), ev))
        last = key


if __name__ == "__main__":
    main()
