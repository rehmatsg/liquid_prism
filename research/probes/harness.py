"""What the probe scripts share: paths, builds, simctl and devicectl.

A script in a probe folder imports it after adding this folder to the path:

    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
    from harness import simctl  # noqa: E402
"""

from __future__ import annotations

import concurrent.futures
import json
import shutil
import subprocess
import tempfile
from collections.abc import Callable, Iterator
from contextlib import contextmanager
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RESEARCH = ROOT / "research"
BUNDLE_ID = "dev.rehmatsg.liquidPrismExample"
IOS_APP = RESEARCH / "build/ios/iphoneos/Runner.app"
SIMULATOR_APP = RESEARCH / "build/ios/iphonesimulator/Runner.app"
MACOS_BINARY = "build/macos/Build/Products/Profile/liquid_prism_research.app/Contents/MacOS/liquid_prism_research"
SIMULATOR_RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-27-0"


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def build_profile(platform: str, target: str, *options: str, research: Path = RESEARCH, quiet: bool = False) -> None:
    # Edits to included .glsl files do not invalidate the shader build.
    shutil.rmtree(research / ".dart_tool" / "flutter_build", ignore_errors=True)
    subprocess.run(["flutter", "build", platform, "--profile", "-t", target, *options],
                   cwd=research, check=True, capture_output=quiet)


# --------------------------------------------------------------------------
# Simulators


def simctl(*args: str, check: bool = True) -> str:
    result = subprocess.run(["xcrun", "simctl", *args], capture_output=True, text=True)
    if check and result.returncode:
        raise RuntimeError(f"simctl {' '.join(args)}: {result.stderr.strip()}")
    return result.stdout.strip()


def simulator_container(udid: str, bundle: str) -> Path:
    """The app's data folder; it moves when the app is installed again."""
    return Path(simctl("get_app_container", udid, bundle, "data"))


@contextmanager
def throwaway_simulator(name: str, model: str) -> Iterator[str]:
    """Creates and boots a simulator of the device type `model`, and deletes it afterwards."""
    types = {d["name"]: d["identifier"] for d in json.loads(simctl("list", "devicetypes", "-j"))["devicetypes"]}
    udid = simctl("create", name, types[model], SIMULATOR_RUNTIME)
    try:
        simctl("bootstatus", udid, "-b")
        yield udid
    finally:
        simctl("shutdown", udid, check=False)
        simctl("delete", udid, check=False)


def run_in_pairs(jobs: dict[str, Callable[[], str]]) -> None:
    """Runs the named jobs two at a time and prints each result or failure."""
    with concurrent.futures.ThreadPoolExecutor(2) as pool:
        names = {pool.submit(job): name for name, job in jobs.items()}
        for done in concurrent.futures.as_completed(names):
            error = done.exception()
            print(f"{names[done]}: FAILED {error}" if error else done.result(), flush=True)


# --------------------------------------------------------------------------
# Phones


def devicectl(*args: str, check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["xcrun", "devicectl", *args], capture_output=True, text=True, check=check)


def install_on_device(device: str, app: Path | str) -> None:
    devicectl("device", "install", "app", "--device", device, str(app))


def launch_on_device(device: str, *args: str, bundle: str = BUNDLE_ID) -> None:
    devicectl("device", "process", "launch", "--device", device, "--terminate-existing", "--", bundle, *args)


def copy_app_data(device: str, verb: str, source: str, destination: str, bundle: str = BUNDLE_ID) -> bool:
    """Copies a file or folder `from` or `to` the app's data container."""
    return devicectl("device", "copy", verb, "--device", device,
                     "--domain-type", "appDataContainer", "--domain-identifier", bundle,
                     "--source", source, "--destination", destination, check=False).returncode == 0


def active_display(device: str) -> str | None:
    """The lit display's id: a folding phone's primary display is the cover, off while open."""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "displays.json"
        if devicectl("device", "info", "displays", "--device", device, "--quiet",
                     "--json-output", str(path), check=False).returncode != 0:
            return None
        displays = json.loads(path.read_text()).get("result", {}).get("displays", [])
    return next((d["uniqueId"] for d in displays if d.get("active")), None)


def device_screenshot(device: str, path: Path, display: str | None = None) -> bool:
    done = devicectl("device", "capture", "screenshot", "--device", device,
                     *(["--display-unique-id", display] if display else []),
                     "--destination", str(path), "--quiet", check=False)
    return done.returncode == 0 and path.exists()
