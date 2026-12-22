#!/usr/bin/env python3
"""Runs the probe on throwaway simulators, one per position, two at a time.

usage: simulators.py <out dir> [model name...]
Copies each run's Documents to <out>/<model>/ and a screenshot every few
seconds to <out>/<model>/shots-<position>/.
"""
import concurrent.futures
import json
import pathlib
import shutil
import subprocess
import sys
import time

RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-27-0"
BUNDLE = "dev.prism.barsprobe"
APP = pathlib.Path(__file__).parent / "build/Build/Products/Debug-iphonesimulator/BarsProbe.app"
POSITIONS = ["phoneUpright", "phoneSideways"]
TIMEOUT = 480
SHOT_EVERY = 6


def simctl(*args):
    return subprocess.run(["xcrun", "simctl", *args], check=True, capture_output=True, text=True).stdout.strip()


def measure(model, position, out):
    types = {d["name"]: d["identifier"] for d in json.loads(simctl("list", "devicetypes", "-j"))["devicetypes"]}
    device = simctl("create", f"bars-probe {model} {position}", types[model], RUNTIME)
    folder = out / model.replace(" ", "-")
    shots = folder / f"shots-{position}"
    shots.mkdir(parents=True, exist_ok=True)
    finished = False
    try:
        simctl("bootstatus", device, "-b")
        simctl("install", device, str(APP))
        simctl("launch", device, BUNDLE, "--only", position)
        documents = pathlib.Path(simctl("get_app_container", device, BUNDLE, "data")) / "Documents"
        start = time.time()
        while time.time() - start < TIMEOUT and not finished:
            time.sleep(SHOT_EVERY)
            finished = (documents / "finished").exists()
            subprocess.run(["xcrun", "simctl", "io", device, "screenshot", str(shots / f"{int(time.time() - start):03}.png")],
                           capture_output=True)
        for file in documents.glob("*.jsonl"):
            shutil.copy(file, folder / file.name)
        shutil.copy(documents / "progress.json", folder / f"progress-{position}.json")
    finally:
        subprocess.run(["xcrun", "simctl", "shutdown", device], capture_output=True)
        subprocess.run(["xcrun", "simctl", "delete", device], capture_output=True)
    return f"{model} {position}: {'finished' if finished else 'INCOMPLETE'} after {int(time.time() - start)} s"


def main():
    out = pathlib.Path(sys.argv[1])
    with concurrent.futures.ThreadPoolExecutor(2) as pool:
        jobs = {pool.submit(measure, m, p, out): (m, p) for m in sys.argv[2:] or ["iPhone 18 Pro"] for p in POSITIONS}
        for job in concurrent.futures.as_completed(jobs):
            error = job.exception()
            print(f"{jobs[job]}: FAILED {error}" if error else job.result(), flush=True)


if __name__ == "__main__":
    main()
