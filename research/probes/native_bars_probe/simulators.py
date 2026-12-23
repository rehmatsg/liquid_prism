#!/usr/bin/env python3
"""Runs the probe on throwaway simulators, one per position, two at a time.

usage: simulators.py <out dir> [model name...]
Copies each run's Documents to <out>/<model>/ and a screenshot every few
seconds to <out>/<model>/shots-<position>/.
"""
import pathlib
import shutil
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from harness import run_in_pairs, simctl, simulator_container, throwaway_simulator  # noqa: E402

BUNDLE = "dev.prism.barsprobe"
APP = pathlib.Path(__file__).parent / "build/Build/Products/Debug-iphonesimulator/BarsProbe.app"
POSITIONS = ["phoneUpright", "phoneSideways"]
TIMEOUT = 480
SHOT_EVERY = 6


def measure(model, position, out):
    folder = out / model.replace(" ", "-")
    shots = folder / f"shots-{position}"
    shots.mkdir(parents=True, exist_ok=True)
    finished = False
    with throwaway_simulator(f"bars-probe {model} {position}", model) as device:
        simctl("install", device, str(APP))
        simctl("launch", device, BUNDLE, "--only", position)
        documents = simulator_container(device, BUNDLE) / "Documents"
        start = time.time()
        while time.time() - start < TIMEOUT and not finished:
            time.sleep(SHOT_EVERY)
            finished = (documents / "finished").exists()
            simctl("io", device, "screenshot", str(shots / f"{int(time.time() - start):03}.png"), check=False)
        for file in documents.glob("*.jsonl"):
            shutil.copy(file, folder / file.name)
        shutil.copy(documents / "progress.json", folder / f"progress-{position}.json")
    return f"{model} {position}: {'finished' if finished else 'INCOMPLETE'} after {int(time.time() - start)} s"


def main():
    out = pathlib.Path(sys.argv[1])
    run_in_pairs({
        f"{model} {position}": lambda model=model, position=position: measure(model, position, out)
        for model in sys.argv[2:] or ["iPhone 18 Pro"]
        for position in POSITIONS
    })


if __name__ == "__main__":
    main()
