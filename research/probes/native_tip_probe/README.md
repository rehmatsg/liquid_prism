# Native tip probe

Shows TipKit popovers and inline tips at fixed places and records the popover's
layers every frame, for the geometry and springs in
`lib/src/controls/tip_content.dart`.

```sh
cd research/probes/native_tip_probe && xcodegen
xcodebuild -project TipProbe.xcodeproj -scheme TipProbe \
  -destination 'platform=iOS Simulator,name=<simulator>' build
```

Captures go to the ignored `artifacts/native_tip_probe/`.

## Findings (iOS 27.0, 402 × 874 points)

| What | Value |
| --- | --- |
| Bubble | 382 wide, 10 from the window's sides, corner radius about 34 |
| Arrow | 13 tall, about 26 wide with 5-point curved shoulders, soft point, touching the control |
| Image | About 38 wide, 22 from the leading edge; text begins at 72 |
| Text | 17-point semibold title, 15-point secondary message on 20-point lines |
| Close button | 26-point circle, its centre 27 from the top and trailing edges |
| Action | Full-width filled capsule, 16 from the edges |
| Opening | Scales from the arrow's point while fading in at the same progress; spring response 0.33 s, bounce 0.2 |
| Closing | The same back into the point, without bounce |
| Near a side edge | The native bubble may move beside the control with a sideways arrow |

`PrismTipAnchor` differs in one place: it stays above or below a control near a
side edge and moves its arrow toward the corner, which keeps the text wide.
