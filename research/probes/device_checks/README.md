# Device checks

`run.py` holds each suspect glass situation still on a phone and screenshots
it. Headless tests draw the frosted fallback only, so whether the optical pass
samples the right backdrop inside a saveLayer, across a route transition or
under a filtered transform has to be read from a device. The checks are the
capture harness for #124, #125 and #127.

```sh
research/probes/device_checks/run.py --device <iphone-udid>            # build, install, capture all
research/probes/device_checks/run.py --device <id> --no-build --checks sheetRest,sheetDrag
research/probes/device_checks/run.py --device <id> --no-build --light  # light appearance
```

Find the udid with `xcrun devicectl list devices`. The phone must be unlocked;
the app has the example's bundle id, so it replaces the showcase. Screenshots
land in `artifacts/device_checks/<commit>-<time>/<check>-<appearance>-<n>.png`.

The app, `research/benchmarks/device_checks_main.dart`, reads the check from
the launch argument `--check <name>` through the research runner's parity
channel, drives itself there with synthetic pointer events and stops, with the
finger still down where the check needs a held gesture.

| Check | What is on screen | Read it for |
| --- | --- | --- |
| `ancestors` | Regular and clear glass with no ancestor, then inside `Opacity`, `FadeTransition`, `ShaderMask`, `BackdropFilter`, `ImageFiltered` and `ColorFiltered`, over a backdrop whose hue names x and whose lightness names y, with a 20-point grid | Glass that samples the wrong place shows a hue step against its surroundings and grid lines that break at its rim (#124) |
| `routeSwipe30`, `routeSwipe70` | A back swipe held with the pushed page 30% and 70% of the way out, both pages' toolbar and tab bar on screen | Each bar's glass must show its own page's content (#127) |
| `routeSlow` | Eight frames of a slow back swipe out and back | A stale shared capture lags behind the moving page |
| `routeCancelled`, `routePopped` | The page at rest after a cancelled and after a completed back swipe | Glass that kept a capture from the transition |
| `sheetRest` | `showCupertinoSheet` open over the feed, which Flutter scales through a filtered transform | The covered page's toolbar and tab bar rims must sit on their icons and labels (#125) |
| `sheetDrag`, `sheetSlow` | The sheet held a quarter of the screen down, and eight frames of a slow drag | The same, while the covered page's scale changes |

Two more checks have no entry in `run.py` and are launched by hand with
`--check <name>`: `ancestorsBacked` repeats `ancestors` with a position-coded
panel painted under the glass inside each ancestor, and `ancestorsPage
--wrapper <name>` puts a whole page (backdrop and five glass capsules) inside
one ancestor: `opacity`, `shaderMask`, `imageBlur`, `colorFilter`,
`backdropFilter`, `clipSave`, `matrixIdentity`, `matrixSheet`, `matrixScaled`
and inset variants (`AncestorsPageCheck.wrappers`). They show where glass
keeps a usable backdrop inside a layer with its own pass.

Compare a check before and after a change by running it on both commits with
the same phone orientation and appearance.
