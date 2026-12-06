# Native glass response to the content behind it

Measured on 2026-12-06 for issue #144, to find out when native bars switch
between light and dark glass and glyphs. On iOS 27.1 they do not switch: the
glass body follows the backdrop along one continuous curve per appearance and
the glyphs keep their colour.

## Setup

- iPhone Duo simulator, folded, iOS 27.1, Xcode 27.2, 3x.
- [`native_adaptive_glass_probe`](../probes/native_adaptive_glass_probe): a UIKit
  app with a `UINavigationController` (bar buttons, bottom toolbar) and
  optionally a `UITabBarController`, over a full-screen opaque view whose colour
  the app steps on a schedule. On the folded Duo UIKit places all of these in
  the right-hand rail.
- `simctl io recordVideo` (H.264), then 6 px square samples per frame at the
  centre of a filled glyph, inside the glass body beside it, and on the bare
  backdrop. Values are 8-bit Rec. 709 luma from the decoded video, so expect
  about one level of error.
- Backdrop: uniform grey, 0 to 1 in 32 steps held for one second each, then back
  down.

## Result

| Backdrop | Light: glass body | Light: glyph | Dark: glass body | Dark: glyph |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 129 | 0 | 31 | 254 |
| 16 | 137 | 0 | 47 | 254 |
| 31 | 146 | 0 | 61 | 254 |
| 48 | 154 | 0 | 75 | 254 |
| 64 | 161 | 0 | 87 | 254 |
| 79 | 169 | 0 | 100 | 254 |
| 95 | 176 | 0 | 111 | 254 |
| 112 | 183 | 0 | 121 | 254 |
| 128 | 191 | 0 | 132 | 254 |
| 142 | 198 | 0 | 140 | 254 |
| 158 | 205 | 2 | 148 | 254 |
| 175 | 212 | 3 | 155 | 254 |
| 190 | 219 | 6 | 162 | 254 |
| 206 | 227 | 9 | 169 | 254 |
| 222 | 234 | 10 | 173 | 254 |
| 238 | 241 | 13 | 177 | 254 |
| 254 | 248 | 15 | 182 | 254 |

- **No switch.** In light appearance the glyph stays black over a black
  backdrop; in dark appearance it stays white over a white backdrop. Navigation
  bar buttons, the bottom toolbar and the tab bar behave the same.
- **No hysteresis.** The rising and falling halves of the ramp give the same
  body value at the same backdrop (for example 219 at 190 both ways in light,
  162 at 190 both ways in dark).
- **No cross-fade.** The body tracks each backdrop step in the same frame.
- **Light body** is close to linear: `129 + 0.469 × backdrop`. It lifts dark
  content to mid grey, which is what keeps a black glyph legible.
- **Dark body** is concave and tops out at 182, which keeps a white glyph
  legible over white content.
- The light glyph rises to 15 over a white backdrop; the dark glyph does not
  move.
- The navigation title is drawn outside the glass and does not adapt: it is
  white on a white backdrop in dark appearance.
- The system status bar text does switch with the backdrop. That is drawn by
  the system, not by the app's bars.

This agrees with the regular-glass measurement in
[native defaults](native_defaults.md), taken on an iPhone 16 Pro on iOS 27.0.1,
which found that the native filter inputs "did not change with backdrop
content".

## Lossless confirmation

Repeated the same day from lossless `simctl io screenshot` captures (the probe
in `step` mode holding one grey level per launch, 17 levels, both
appearances), sampling a 6 px square in the flat interior of the two-item
toolbar group and beside the single bar button's glyph.

| Sample | Light body | Dark body |
| --- | --- | --- |
| Flat interior of a group | `134.1 + 0.472 B` (133 at 0, 253 at 255) | `31.6 + 1.001 B - 0.00157 B²` (32 at 0, 185 at 255) |
| Beside a bar button glyph | `131.5 + 0.466 B` (130 at 0, 249 at 255) | `31.2 + 0.985 B - 0.00155 B²` (31 at 0, 182 at 255) |

- The video table above was sampled beside a glyph and reads up to one level
  low. Native glass is about 3 levels brighter in the flat interior of a group
  than beside a glyph, in light appearance.
- Liquid Prism's flat interior, fitted on macOS Impeller Metal as
  `134.0 + 0.473 B` in light and `32.1 + 0.967 B - 0.00144 B²` in dark, is
  within 1.6 levels of the lossless light interior at every level (mean 0.03)
  and within 2.1 levels in dark (mean 1.0). The 4-level light gap reported
  from the video comparison came from comparing Prism's interior with the
  native beside-glyph sample; no calibration change is needed for uniform grey
  backdrops.

## Not measured

- A physical device with this probe (the build is unsigned).
- Coloured backdrops, backdrops that are part light and part dark under one
  bar, and moving content.
- Clear glass, and glass on iOS 26.
- Liquid Prism against coloured, split or moving backdrops.

## Rerun

```sh
cd research/probes/native_adaptive_glass_probe
xcodegen generate
xcodebuild -project AdaptProbe.xcodeproj -scheme AdaptProbe -sdk iphonesimulator \
  -derivedDataPath build -destination 'id=<simulator>' build
xcrun simctl install <simulator> build/Build/Products/Debug-iphonesimulator/AdaptProbe.app
./run.sh ramp_light 72 --light --mode ramp --hold 1.0 --steps 32
python3 analyze.py vid/ramp_light.mp4
```

Set `PRISM_SIMULATOR_ID` for `run.sh`. `analyze.py` holds the
sample positions for the folded Duo; edit them for another device. Other modes
(`step`, `split`, `band`, `stripes`, `--hue`, `--tabs`) are in
`Sources/main.swift`.
