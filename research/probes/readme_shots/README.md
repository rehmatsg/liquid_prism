# README screenshots

The images under `assets/readme/` come from the showcase itself.

1. Build the capture app: `flutter build macos --debug -t benchmarks/readme_shots_main.dart` in `research/`.
2. Run `build/macos/Build/Products/Debug/liquid_prism_research.app/Contents/MacOS/liquid_prism_research`.
   It renders each scene offscreen and prints `SHOTS_OUT <folder>`. `README_SHOTS_ONLY` takes a comma
   list of scene names, and `README_SHOTS_GOLDEN_GATE` the path of the lens wallpaper, which is not
   in the repository. The app is sandboxed, so the wallpaper has to sit inside its container.
3. For the iPhone Duo, run `benchmarks/readme_duo_main.dart` on the Duo simulator, set the clock with
   `xcrun simctl status_bar <udid> override --time 9:41`, and save
   `xcrun simctl io <udid> screenshot --display=1 duo-sim-chat.png` beside the other raw shots.
4. `python3 compose.py <raw folder> <out folder>` frames the phone shots in Xcode's simulator bezels
   (it needs `pymupdf` and `pillow`).

The iPhone shots draw their own status bar and Dynamic Island, and feed the showcase the system
report an iPhone would send. Debug builds only: the capture overrides the target platform.
