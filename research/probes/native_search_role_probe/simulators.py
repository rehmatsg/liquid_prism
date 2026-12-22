#!/usr/bin/env python3
"""Runs the probe on a throwaway simulator per iPhone model, two at a time.

usage: simulators.py <out dir> [model name...]
Writes <out>/<model>.jsonl. The default models cover each distinct iPhone
window size and safe area the iOS 27.0 runtime supports.
"""
import concurrent.futures
import json
import pathlib
import subprocess
import sys
import threading

RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-27-0"
BUNDLE = "dev.prism.searchroleprobe"
APP = pathlib.Path(__file__).parent / "build/Build/Products/Debug-iphonesimulator/SearchRoleProbe.app"
MODELS = [
    "iPhone SE (3rd generation)", "iPhone 11 Pro", "iPhone 13 mini", "iPhone 14", "iPhone 17e", "iPhone 16",
    "iPhone 17 Pro", "iPhone 18 Pro", "iPhone 11", "iPhone 11 Pro Max", "iPhone Air", "iPhone 14 Plus",
    "iPhone 16 Plus", "iPhone 17 Pro Max", "iPhone 18 Pro Max",
]
TIMEOUT = 420


def simctl(*args):
    return subprocess.run(["xcrun", "simctl", *args], check=True, capture_output=True, text=True).stdout.strip()


def measure(model, out):
    types = {d["name"]: d["identifier"] for d in json.loads(simctl("list", "devicetypes", "-j"))["devicetypes"]}
    device = simctl("create", f"search-probe {model}", types[model], RUNTIME)
    records = 0
    finished = False
    try:
        simctl("bootstatus", device, "-b")
        simctl("install", device, str(APP))
        path = out / (model.replace(" ", "-").replace("(", "").replace(")", "") + ".jsonl")
        process = subprocess.Popen(
            ["xcrun", "simctl", "launch", "--console-pty", device, BUNDLE, "--rotate"],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
        timer = threading.Timer(TIMEOUT, process.kill)
        timer.start()
        with path.open("w") as file:
            for line in process.stdout:
                if not line.startswith("PROBE "):
                    continue
                record = json.loads(line[6:])
                file.write(json.dumps(record) + "\n")
                records += 1
                if record["kind"] == "finished":
                    finished = True
                    break
        timer.cancel()
        process.kill()
    finally:
        subprocess.run(["xcrun", "simctl", "shutdown", device], capture_output=True)
        subprocess.run(["xcrun", "simctl", "delete", device], capture_output=True)
    return f"{model}: {records} records{'' if finished else ' INCOMPLETE'}"


def main():
    out = pathlib.Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    models = sys.argv[2:] or MODELS
    with concurrent.futures.ThreadPoolExecutor(2) as pool:
        jobs = {pool.submit(measure, model, out): model for model in models}
        for job in concurrent.futures.as_completed(jobs):
            error = job.exception()
            print(f"{jobs[job]}: FAILED {error}" if error else job.result(), flush=True)


if __name__ == "__main__":
    main()
