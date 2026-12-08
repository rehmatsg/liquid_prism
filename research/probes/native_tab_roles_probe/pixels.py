#!/usr/bin/env python3
"""Rendered colours inside a point rectangle of a 3x screenshot (needs ffmpeg).

usage: pixels.py <shot.png> <x> <y> <w> <h> [scale]
Prints the darkest, lightest and most saturated pixels and the median, as 0-255 RGB.
Glyph ink is the darkest pixel on a light housing, the lightest on a dark one,
and the most saturated for a tinted (selected) glyph.
"""
import subprocess
import sys


def main():
    path = sys.argv[1]
    x, y, w, h = (float(v) for v in sys.argv[2:6])
    scale = float(sys.argv[6]) if len(sys.argv) > 6 else 3
    px, py, pw, ph = (int(round(v * scale)) for v in (x, y, w, h))
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-vf", "crop=%d:%d:%d:%d" % (pw, ph, px, py),
                          "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout
    pixels = [tuple(raw[i:i + 3]) for i in range(0, len(raw), 3)]
    lum = lambda p: 0.2126 * p[0] + 0.7152 * p[1] + 0.0722 * p[2]
    sat = lambda p: max(p) - min(p)
    ordered = sorted(pixels, key=lum)
    print("darkest", ordered[0], "lightest", ordered[-1], "saturated", max(pixels, key=sat),
          "median", ordered[len(ordered) // 2], "n", len(pixels))


if __name__ == "__main__":
    main()
