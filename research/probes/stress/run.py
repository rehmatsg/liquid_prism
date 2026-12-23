#!/usr/bin/env python3
"""Run the glass stress scenario once and pull its report (see README.md).

  research/probes/stress/run.py --device <iphone-udid>   profile build on a phone
  research/probes/stress/run.py --macos                  profile build on this Mac
  research/probes/stress/run.py --device <id> --no-build --label baseline

Builds research/benchmarks/stress_main.dart in profile mode, runs it, waits
for it to finish and copies prism_stress_report.json and
prism_stress_summary.md into --out (default artifacts/stress/<label>-<platform>-<time>).
Compare two reports with compare.py.
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import tempfile
import time
from datetime import datetime
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from harness import (  # noqa: E402
    IOS_APP,
    MACOS_BINARY,
    RESEARCH,
    ROOT,
    build_profile,
    copy_app_data,
    git,
    install_on_device,
    launch_on_device,
)

TARGET = "benchmarks/stress_main.dart"
FILES = ("prism_stress_report.json", "prism_stress_summary.md")


def default_label() -> str:
    sha = git("rev-parse", "--short", "HEAD")
    return f"{sha}-dirty" if git("status", "--porcelain") else sha


def run_ios(device: str, out: Path, timeout: int) -> None:
    install_on_device(device, IOS_APP)
    with tempfile.TemporaryDirectory() as tmp:
        stale = Path(tmp) / FILES[0]
        stale.write_text('{"pending": true}\n')
        if not copy_app_data(device, "to", str(stale), f"tmp/{FILES[0]}"):
            print("could not reset the old report; a stale one is rejected by its label and time")
    launched = time.time()
    launch_on_device(device)
    print(f"running on {device}; the scenario takes about a minute")
    report = out / FILES[0]
    while time.time() - launched < timeout:
        time.sleep(10)
        if not copy_app_data(device, "from", f"tmp/{FILES[0]}", str(report)):
            continue
        data = json.loads(report.read_text())
        started = data.get("startedAt")
        if started and datetime.fromisoformat(started.replace("Z", "+00:00")).timestamp() >= launched - 120:
            copy_app_data(device, "from", f"tmp/{FILES[1]}", str(out / FILES[1]))
            return
    report.unlink(missing_ok=True)
    sys.exit(f"no report after {timeout} s; is the phone unlocked with the app in front?")


def run_macos(out: Path, timeout: int) -> None:
    binary = str(RESEARCH / MACOS_BINARY)
    try:
        result = subprocess.run([binary], capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        subprocess.run(["pkill", "-f", binary])
        sys.exit(f"the scenario did not finish in {timeout} s")
    paths = dict(line.split(" ", 1) for line in result.stdout.splitlines()
                 if line.startswith(("STRESS_REPORT ", "STRESS_SUMMARY ")))
    if "STRESS_REPORT" not in paths:
        sys.exit("the scenario printed no report:\n" + result.stdout[-2000:] + result.stderr[-2000:])
    shutil.copy(paths["STRESS_REPORT"], out / FILES[0])
    shutil.copy(paths["STRESS_SUMMARY"], out / FILES[1])


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    target = p.add_mutually_exclusive_group(required=True)
    target.add_argument("--device", help="devicectl identifier of a physical iPhone")
    target.add_argument("--macos", action="store_true", help="run on this Mac")
    p.add_argument("--label", help="names the build in the report; default the git commit")
    p.add_argument("--out", type=Path, help="output directory")
    p.add_argument("--no-build", action="store_true", help="reuse the last profile build")
    p.add_argument("--timeout", type=int, default=300, help="seconds to wait for the report")
    args = p.parse_args()
    label = args.label or default_label()
    platform = "macos" if args.macos else "ios"
    out = args.out or ROOT / "artifacts" / "stress" / f"{label}-{platform}-{time.strftime('%Y%m%d-%H%M%S')}"
    out.mkdir(parents=True, exist_ok=True)
    if not args.no_build:
        build_profile(platform, TARGET, f"--dart-define=STRESS_LABEL={label}")
    if args.macos:
        run_macos(out, args.timeout)
    else:
        run_ios(args.device, out, args.timeout)
    print((out / FILES[1]).read_text())
    print(f"report: {out / FILES[0]}")


if __name__ == "__main__":
    main()
