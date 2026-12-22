#!/usr/bin/env python3
"""Runs the probe on a throwaway simulator per iPhone model, two at a time.

usage: simulators.py <out dir> [model name...]
Writes <out>/<model>.jsonl. The default models cover each distinct iPhone
window size and safe area the iOS 27.0 runtime supports.
"""
import json
import pathlib
import subprocess
import sys
import threading

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from harness import run_in_pairs, simctl, throwaway_simulator  # noqa: E402

BUNDLE = "dev.prism.searchroleprobe"
APP = pathlib.Path(__file__).parent / "build/Build/Products/Debug-iphonesimulator/SearchRoleProbe.app"
MODELS = [
    "iPhone SE (3rd generation)", "iPhone 11 Pro", "iPhone 13 mini", "iPhone 14", "iPhone 17e", "iPhone 16",
    "iPhone 17 Pro", "iPhone 18 Pro", "iPhone 11", "iPhone 11 Pro Max", "iPhone Air", "iPhone 14 Plus",
    "iPhone 16 Plus", "iPhone 17 Pro Max", "iPhone 18 Pro Max",
]
TIMEOUT = 420


def measure(model, out):
    records = 0
    finished = False
    with throwaway_simulator(f"search-probe {model}", model) as device:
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
    return f"{model}: {records} records{'' if finished else ' INCOMPLETE'}"


def main():
    out = pathlib.Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    run_in_pairs({model: lambda model=model: measure(model, out) for model in sys.argv[2:] or MODELS})


if __name__ == "__main__":
    main()
