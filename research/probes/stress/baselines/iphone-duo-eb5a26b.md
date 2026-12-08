# Glass stress: eb5a26b

iOS Version 27.2.1 (Build 24B91034), profile, 669x951 pt @3x, 120 Hz, started 2026-12-08T20:18:01.154592Z.

Times in ms (p50 / p90 / p99 / max). A frame misses a budget when its build or raster time exceeds 16.7 ms (60 Hz) or 8.3 ms (120 Hz).

| Phase | Frames | Build | Raster | Missed 60 / 120 | Peak RSS MB | Thermal |
| --- | ---: | --- | --- | ---: | ---: | --- |
| scroll-fling | 604 | 1.14 / 1.71 / 2.15 / 2.31 | 12.49 / 12.72 / 12.84 / 19.59 | 1 / 604 | 120.8 | nominal |
| group-merge | 877 | 2.25 / 2.62 / 2.85 / 3.09 | 2.21 / 2.59 / 4.28 / 8.47 | 0 / 1 | 119.9 | nominal |
| route-swipe | 477 | 0.76 / 1.40 / 2.40 / 4.55 | 10.45 / 11.87 / 12.60 / 15.48 | 0 / 325 | 136.2 | nominal |
| filtered-ancestors | 724 | 0.48 / 0.53 / 0.74 / 3.22 | 5.80 / 6.17 / 6.98 / 16.23 | 0 / 4 | 136.7 | nominal |
| cupertino-sheet | 258 | 0.93 / 1.67 / 2.62 / 6.97 | 18.07 / 21.05 / 22.88 / 23.83 | 175 / 256 | 144.1 | nominal |
| controls | 1268 | 1.41 / 2.00 / 2.36 / 3.46 | 2.39 / 3.06 / 4.31 / 13.10 | 0 / 1 | 161.5 | nominal |
| composer | 607 | 0.09 / 0.45 / 1.36 / 2.88 | 5.52 / 12.13 / 18.98 / 19.97 | 21 / 152 | 185.4 | nominal |
| platform-view | 783 | 0.97 / 1.47 / 1.98 / 2.53 | 2.95 / 3.67 / 4.35 / 12.20 | 0 / 2 | 207.4 | nominal |
| **total** | 5598 | 1.06 / 2.19 / 2.69 / 6.97 | 3.05 / 12.52 / 20.03 / 23.83 | 197 / 1345 | - | - |
