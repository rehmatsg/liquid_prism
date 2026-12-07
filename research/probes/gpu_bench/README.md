# GPU benchmark

`run.py` measures what glass costs the GPU on this Mac, without a phone.

```sh
research/probes/gpu_bench/run.py                  # the working tree
research/probes/gpu_bench/run.py --compare main   # beside another git ref
```

It builds `research/benchmarks/gpu_bench_main.dart` as a macOS profile app
from the research app (`research/macos/`, Impeller enabled). For each
scenario the app renders the layer tree offscreen in a tight loop and reads
the last frame back, so the clock stops only when the GPU has finished. The
GPU stays saturated (check `ioreg -r -d 1 -c IOAccelerator | grep "Device
Utilization"` during a run), so milliseconds per frame is GPU cost. There is
no vsync, thermal state or battery in the number, and repeat runs agree
within about 2%.

Scenarios: `none` (the backdrop alone; subtract it), `free7` (seven
free-standing surfaces), `chrome` (scaffold, tab bar, toolbar), `buttons8`,
`split8` (the buttons with content painted between them), `cards3`, `bars4`,
`edge-rail-soft` and `edge-rail-hard` (a scrolled page with a right rail
under each scroll edge variant), and `-light` variants. `GPU_BENCH_SHOTS=1` writes a PNG of
each scenario instead of timing it. The `ax-<setting>-<appearance>-<backdrop>`
scenarios (setting `base`, `rt` for Reduce Transparency or `ic` for Increase
Contrast) lay out bars and
controls over the backdrops of the
[native accessibility captures](../../specs/native_accessibility_display.md)
and print each element's rectangle as an `AX_RECT` line; use them with
`GPU_BENCH_SHOTS`, for example
`GPU_BENCH_SHOTS=1 GPU_BENCH_SCENES=ax-rt-light-white <app binary>`.
`GPU_BENCH_ALLOC=1 <app binary>` prints instead the Dart heap one
composition of each unchanged scenario allocates (median heap growth over a
few back-to-back compositions after a GC, read through the VM service);
subtract `none`.

Limits: an Apple-silicon Mac renders at 2x in 8-bit sRGB; an iPhone renders
at 3x in 10-bit wide gamut, so absolute times differ and the phone pays more
per backdrop capture. Use it to compare two versions, then confirm a large
change once on a device with `research/benchmarks/bench_main.dart`
([research README](../../README.md)). Other apps using the GPU add noise;
close simulators first. `--compare` needs a ref whose package already has the
1.0 `Prism*` API.
