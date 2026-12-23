#!/usr/bin/env python3
"""Copies the probe's results from a phone whenever its progress changes.

usage: pull.py <device udid> <bundle id> <out dir>
Prints one line per newly finished position or job, and exits when all is done.
"""
import json
import pathlib
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from harness import copy_app_data  # noqa: E402

EVERY = 15


def main():
    device, bundle, out = sys.argv[1], sys.argv[2], pathlib.Path(sys.argv[3])
    counts, tasks, failures = {}, set(), 0

    def copy(name):
        return copy_app_data(device, "from", f"Documents/{name}", str(out / name), bundle)

    while True:
        if copy("progress.json"):
            failures = 0
            progress = json.loads((out / "progress.json").read_text())
            for position, scenes in progress["scenes"].items():
                if len(scenes) != counts.get(position):
                    if copy(f"position-{position}.jsonl"):
                        copy(f"motion-{position}.jsonl")
                        if position not in counts:
                            print(f"{position}: started", flush=True)
                        total = 44 if position in ("foldedUpright", "openSideways", "phoneUpright") else 38
                        if len(scenes) >= total:
                            print(f"{position}: done, {len(scenes)} scenes", flush=True)
                        counts[position] = len(scenes)
            for task in set(progress["tasks"]) - tasks:
                if copy(f"hand-{task}.jsonl"):
                    print(f"job {task}: done", flush=True)
                    tasks.add(task)
            if copy("finished"):
                print("everything finished", flush=True)
                return
        else:
            failures += 1
            if failures in (8, 80):
                print("phone not reachable, still trying", flush=True)
        time.sleep(EVERY)


if __name__ == "__main__":
    main()
