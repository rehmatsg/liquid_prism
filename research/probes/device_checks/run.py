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
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from harness import (  # noqa: E402
    IOS_APP,
    ROOT,
    active_display,
    build_profile,
    device_screenshot,
    git,
    install_on_device,
    launch_on_device,
)

TARGET = "benchmarks/device_checks_main.dart"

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
    out = args.out or ROOT / "artifacts" / "device_checks" / (
        f"{git('rev-parse', '--short', 'HEAD')}-{time.strftime('%Y%m%d-%H%M%S')}"
    )
    out.mkdir(parents=True, exist_ok=True)
    if not args.no_build:
        build_profile("ios", TARGET)
    install_on_device(args.device, IOS_APP)
    display = active_display(args.device)
    appearance = "light" if args.light else "dark"
    failed = []
    for name in names:
        settle, count, gap = CHECKS[name]
        launch_on_device(args.device, "--check", name, *(["--light"] if args.light else []))
        time.sleep(settle)
        for n in range(count):
            path = out / f"{name}-{appearance}-{n}.png"
            if not device_screenshot(args.device, path, display):
                failed.append(path.name)
            time.sleep(gap)
        print(f"{name}: {count} screenshot(s)", flush=True)
    print(f"screenshots: {out}")
    if failed:
        sys.exit(f"missing screenshots: {failed}; is the phone unlocked?")


if __name__ == "__main__":
    main()
