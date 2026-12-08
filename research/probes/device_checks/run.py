#!/usr/bin/env python3
"""Hold each suspect glass situation on a phone and screenshot it (see README.md).

  research/probes/device_checks/run.py --device <iphone-udid>
  research/probes/device_checks/run.py --device <id> --no-build --checks sheetRest,sheetDrag --light

Builds research/benchmarks/device_checks_main.dart in profile mode, installs
it, launches it once per check with `--check <name>` and saves screenshots as
<out>/<check>-<appearance>-<n>.png (default artifacts/device_checks/<commit>-<time>).
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
RESEARCH = ROOT / "research"
TARGET = "benchmarks/device_checks_main.dart"
BUNDLE_ID = "dev.rehmatsg.liquidPrismExample"
IOS_APP = RESEARCH / "build/ios/iphoneos/Runner.app"

# Check name -> (seconds until the state is held, screenshots, seconds between them).
CHECKS = {
    "ancestors": (3.0, 1, 0.0),
    "routeSwipe30": (5.0, 1, 0.0),
    "routeSwipe70": (5.0, 1, 0.0),
    "routeSlow": (4.5, 8, 1.2),
    "routeCancelled": (6.5, 1, 0.0),
    "routePopped": (6.0, 1, 0.0),
    "sheetRest": (5.5, 1, 0.0),
    "sheetDrag": (6.5, 1, 0.0),
    "sheetSlow": (5.5, 8, 1.0),
}


def devicectl(*args: str, check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["xcrun", "devicectl", *args], capture_output=True, text=True, check=check)


def active_display(device: str) -> str | None:
    """The lit display's id: a folding phone's primary display is the cover, off while open."""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "displays.json"
        if devicectl("device", "info", "displays", "--device", device, "--quiet",
                     "--json-output", str(path), check=False).returncode != 0:
            return None
        displays = json.loads(path.read_text()).get("result", {}).get("displays", [])
    return next((d["uniqueId"] for d in displays if d.get("active")), None)


def screenshot(device: str, display: str | None, path: Path) -> bool:
    done = devicectl("device", "capture", "screenshot", "--device", device,
                     *(["--display-unique-id", display] if display else []),
                     "--destination", str(path), "--quiet", check=False)
    return done.returncode == 0 and path.exists()


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--device", required=True, help="devicectl identifier of a physical iPhone")
    p.add_argument("--checks", default=",".join(CHECKS), help="comma-separated check names")
    p.add_argument("--light", action="store_true", help="light appearance instead of dark")
    p.add_argument("--out", type=Path, help="output directory")
    p.add_argument("--no-build", action="store_true", help="reuse the last profile build")
    args = p.parse_args()
    names = args.checks.split(",")
    unknown = [name for name in names if name not in CHECKS]
    if unknown:
        sys.exit(f"unknown checks {unknown}; known: {', '.join(CHECKS)}")
    sha = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT,
                         capture_output=True, text=True, check=True).stdout.strip()
    out = args.out or ROOT / "artifacts" / "device_checks" / f"{sha}-{time.strftime('%Y%m%d-%H%M%S')}"
    out.mkdir(parents=True, exist_ok=True)
    if not args.no_build:
        # Edits to included .glsl files do not invalidate the shader build.
        shutil.rmtree(RESEARCH / ".dart_tool" / "flutter_build", ignore_errors=True)
        subprocess.run(["flutter", "build", "ios", "--profile", "-t", TARGET], cwd=RESEARCH, check=True)
    devicectl("device", "install", "app", "--device", args.device, str(IOS_APP))
    display = active_display(args.device)
    appearance = "light" if args.light else "dark"
    failed = []
    for name in names:
        settle, count, gap = CHECKS[name]
        devicectl("device", "process", "launch", "--device", args.device, "--terminate-existing",
                  "--", BUNDLE_ID, "--check", name, *(["--light"] if args.light else []))
        time.sleep(settle)
        for n in range(count):
            path = out / f"{name}-{appearance}-{n}.png"
            if not screenshot(args.device, display, path):
                failed.append(path.name)
            time.sleep(gap)
        print(f"{name}: {count} screenshot(s)", flush=True)
    print(f"screenshots: {out}")
    if failed:
        sys.exit(f"missing screenshots: {failed}; is the phone unlocked?")


if __name__ == "__main__":
    main()
