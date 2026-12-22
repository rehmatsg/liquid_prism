#!/usr/bin/env python3
"""Copies the probe's results from a phone whenever its progress changes.

usage: pull.py <device udid> <bundle id> <out dir>
Prints one line per newly finished position or job, and exits when all is done.
"""
import json
import pathlib
import subprocess
import sys
import time

EVERY = 15


def copy(device, bundle, name, out):
    return subprocess.run(
        ["xcrun", "devicectl", "device", "copy", "from", "--device", device, "--domain-type", "appDataContainer",
         "--domain-identifier", bundle, "--source", f"Documents/{name}", "--destination", str(out / name)],
        capture_output=True).returncode == 0


def main():
    device, bundle, out = sys.argv[1], sys.argv[2], pathlib.Path(sys.argv[3])
    counts, tasks, failures = {}, set(), 0
    while True:
        if copy(device, bundle, "progress.json", out):
            failures = 0
            progress = json.loads((out / "progress.json").read_text())
            for position, scenes in progress["scenes"].items():
                if len(scenes) != counts.get(position):
                    if copy(device, bundle, f"position-{position}.jsonl", out):
                        copy(device, bundle, f"motion-{position}.jsonl", out)
                        if position not in counts:
                            print(f"{position}: started", flush=True)
                        total = 44 if position in ("foldedUpright", "openSideways", "phoneUpright") else 38
                        if len(scenes) >= total:
                            print(f"{position}: done, {len(scenes)} scenes", flush=True)
                        counts[position] = len(scenes)
            for task in set(progress["tasks"]) - tasks:
                if copy(device, bundle, f"hand-{task}.jsonl", out):
                    print(f"job {task}: done", flush=True)
                    tasks.add(task)
            if copy(device, bundle, "finished", out):
                print("everything finished", flush=True)
                return
        else:
            failures += 1
            if failures in (8, 80):
                print("phone not reachable, still trying", flush=True)
        time.sleep(EVERY)


if __name__ == "__main__":
    main()
