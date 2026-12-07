# README screenshots and videos

The images under `assets/readme/` and the README clips come from the showcase itself.

| Step | Command |
| --- | --- |
| Render stills and raw video frames on the Mac | `README_SHOTS_WALLPAPER=<lens wallpaper> ./run.sh --build <scenes> <raw folder>` |
| iPhone Duo still (real status items) | run `benchmarks/readme_duo_main.dart` on the Duo simulator, `xcrun simctl status_bar <udid> override --time 9:41`, then `xcrun simctl io <udid> screenshot --display=1 <raw folder>/duo-sim-chat.png` |
| Frame stills in device bezels | `python3 compose.py <raw folder> <out folder>` |
| Frame a recorded phone sequence | `compose.frame_video('pro', frames, out, crop=.42)` from Python, after splitting the `.rgba` file into PNG frames |
| Encode a raw video | `ffmpeg -f rawvideo -pix_fmt rgba -s <WxH> -framerate 60 -i <name>.rgba -c:v libx264 -crf 17 -pix_fmt yuv420p <name>.mp4` |
| HDR still | `README_SHOTS_HDR=1 ./run.sh <scene>`, then `python3 hdr.py <scene>.f32 <width> <height> <out>.avif` |
| Component clips (switch, slider, tab bar, glass) | `flutter run -t benchmarks/readme_demos_main.dart` on a simulator, then `dart test_driver/record_readme_demos.dart` with the variables at the top of that file |

Scenes are the keys of `_scenes` in `benchmarks/readme_shots_main.dart`: `hero-lens`, `hero-morph`,
`hero-lens-video`, `pro-chat`, `pro-chat-edge`, `pro-refresh-<distance>`, `pro-glass-clear`, `pro-glass-tinted`, `pro-refresh-video`,
`duo-chat` and a few alternates. `run.sh` prints each result as `SHOTS_SHOT`, `SHOTS_VIDEO` (with the
frame size the encoder needs) or `SHOTS_HDR` (with the peak value; above 1 means the capture holds
highlights brighter than SDR white).

How it works: the capture app renders the real showcase offscreen with Impeller, answers the Liquid
Prism plugin channels as an iPhone would (Dynamic Island, the Duo rail, display headroom) and draws
its own status bar. It is a debug build because it overrides the target platform. Output goes to the
app container's Documents folder; macOS clears its temporary folder. `compose.py` and `hdr.py` need
`pymupdf`, `pillow`, `numpy` and `ffmpeg`, and the bezels come from Xcode's simulator device frames.
The lens wallpaper is not in the repository.
