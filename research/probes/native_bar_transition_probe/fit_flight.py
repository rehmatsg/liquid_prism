#!/usr/bin/env python3
"""Fit the springs Prism's toolbar flight uses from the probe's samples.

usage: fit_flight.py <part1-dir> [--reduced-grow <dir>] [--phone <swap-manual.jsonl>]
                     [--tables out.dart]

<part1-dir> holds `samples/` and `samples-reducemotion/` as written by run.sh.
--reduced-grow names a run.sh output dir with `grow` push and pop captured
under Reduce Motion (SUFFIX=-reducemotion).
Prints every fit recorded in native_bar_transition_spec.md ("Fits used by
Prism's flight"). With --tables it also writes the native reference tables
that test/navigation/toolbar_flight_motion_test.dart compares against.

Times are seconds from the page card's first movement. Frames where the
presentation layer repeated or glitched are dropped (see DROP and clean()).
View ids (v27, ...) name tracks in these particular runs.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import analyze  # noqa: E402
from analyze import load, role, spring, trigger  # noqa: E402

DROP = {
    'swap-push': (0.2336, 0.2502),
    'swap-pop': (0.2329, 0.2495),
    'leading-push': (0.2668,),
    'grow-push': (0.0671,),
    'bottomSwap-push': (0.2332,),
}


def tracks(root, name):
    folder = 'samples-reducemotion' if name.startswith('rm-') else 'samples'
    path = os.path.join(root, folder, name.removeprefix('rm-') + '.jsonl')
    header, frames, meta, events = load(path)
    analyze.CHILDREN.clear()
    t0 = trigger(header['run'], events)
    out = {}
    for frame in frames:
        for v in frame['v']:
            if v[0] in meta and role(meta, v[0]):
                out.setdefault(v[0], {'role': role(meta, v[0]), 'pts': []})['pts'].append(
                    (frame['t'] - t0, *v[1:6]))
    start = None
    for track in out.values():
        if track['role'][1] != 'card':
            continue
        pts = [p for p in track['pts'] if p[0] >= -0.3]
        moved = [p for p in pts
                 if max(abs(p[i] - pts[0][i]) for i in range(1, 5)) > 0.5]
        if moved and (start is None or moved[0][0] < start):
            start = moved[0][0]
    for track in out.values():
        track['pts'] = [(p[0] - start, *p[1:]) for p in track['pts']]
    return out


CACHE = {}


def series(root, name, vid, value, lo=-0.03, hi=0.8, mode='fit'):
    """Samples of one track; mode picks the frame filter used for that fit.

    'fit' and 'pulse' drop single-frame spikes against their neighbours;
    'table' also drops the listed glitch frames and any frame off the line
    through its neighbours by more than 1.5 times their difference.
    """
    if name not in CACHE:
        CACHE[name] = tracks(root, name)
    drop = DROP.get(name, ()) if mode == 'table' else ()
    samples = [(p[0], value(p)) for p in CACHE[name][vid]['pts']
               if lo <= p[0] <= hi and not any(abs(p[0] - d) < 0.002 for d in drop)]
    if mode == 'pulse':
        return spikes(samples, 0.12, 0.25)
    samples = spikes(samples, 0.15, 0.3)
    return line(samples) if mode == 'table' else samples


def spikes(samples, spike, calm):
    kept = []
    for i, (t, v) in enumerate(samples):
        if kept and t - kept[-1][0] < 0.005:
            continue
        if 0 < i < len(samples) - 1:
            a, b = samples[i - 1][1], samples[i + 1][1]
            if abs(v - (a + b) / 2) > spike and abs(a - b) < calm:
                continue
        kept.append((t, v))
    return kept


def line(samples):
    kept = []
    for i, (t, v) in enumerate(samples):
        if 0 < i < len(samples) - 1:
            a, b = samples[i - 1][1], samples[i + 1][1]
            if abs(v - (a + b) / 2) > 1.5 * abs(a - b) + 0.01:
                continue
        kept.append((t, v))
    return kept


def progress(root, name, vid, key, v0, v1, **kw):
    return series(root, name, vid, lambda p: (p[key] - v0) / (v1 - v0), **kw)


def simplex(f, x0, steps, iterations=4000):
    n = len(x0)
    pts = [list(x0)] + [[x0[j] + (steps[j] if j == i else 0) for j in range(n)] for i in range(n)]
    vals = [f(p) for p in pts]
    for _ in range(iterations):
        order = sorted(range(n + 1), key=vals.__getitem__)
        pts, vals = [pts[i] for i in order], [vals[i] for i in order]
        c = [sum(p[i] for p in pts[:-1]) / n for i in range(n)]
        xr = [c[i] + (c[i] - pts[-1][i]) for i in range(n)]
        fr = f(xr)
        if fr < vals[0]:
            xe = [c[i] + 2 * (c[i] - pts[-1][i]) for i in range(n)]
            fe = f(xe)
            pts[-1], vals[-1] = (xe, fe) if fe < fr else (xr, fr)
        elif fr < vals[-2]:
            pts[-1], vals[-1] = xr, fr
        else:
            xc = [c[i] + 0.5 * (pts[-1][i] - c[i]) for i in range(n)]
            fc = f(xc)
            if fc < vals[-1]:
                pts[-1], vals[-1] = xc, fc
            else:
                for j in range(1, n + 1):
                    pts[j] = [pts[0][i] + 0.5 * (pts[j][i] - pts[0][i]) for i in range(n)]
                    vals[j] = f(pts[j])
    best = min(range(n + 1), key=vals.__getitem__)
    return pts[best], vals[best]


def rms(error, runs):
    return math.sqrt(error / sum(len(s) for s in runs))


def fit_spring(runs, response=None, damping=None):
    if response is None:
        def f(p):
            r, z, d = p
            if r < 0.05 or not 0.3 <= z <= 1.5:
                return 1e9
            return sum((spring(t - d, r, z) - v) ** 2 for s in runs for t, v in s)
        (r, z, d), e = simplex(f, [0.35, 0.8, 0.02], [0.05, 0.1, 0.01])
        return r, z, d, rms(e, runs)
    (d,), e = simplex(
        lambda p: sum((spring(t - p[0], response, damping) - v) ** 2 for s in runs for t, v in s),
        [0.02], [0.01])
    return response, damping, d, rms(e, runs)


def pulse(t, p):
    r, z, d, hold, amplitude = p
    return amplitude * (spring(t - d, r, z) - spring(t - d - hold, r, z))


def fit_pulse(runs):
    def f(p):
        r, z, _, hold, _ = p
        if r < 0.05 or not 0.3 <= z <= 1.2 or hold < 0:
            return 1e9
        return sum((pulse(t, p) - v) ** 2 for s in runs for t, v in s)
    best = None
    for x0 in ([0.3, 0.8, 0.02, 0.1, 1.2], [0.25, 0.7, 0.03, 0.08, 1.1], [0.35, 0.9, 0.02, 0.12, 1.3]):
        p, e = simplex(f, x0, [0.05, 0.1, 0.01, 0.03, 0.2])
        if best is None or e < best[1]:
            best = (p, e)
    return best[0], rms(best[1], runs)


def report(label, fit):
    r, z, d, error = fit
    print(f'{label:34} spring {r:.3f} / {z:.3f} from {d:+.3f} s  rms {error:.4f}')


def swipe_fits(root):
    """Share of the swipe a persisting capsule and its glyphs follow (`grow`)."""
    capsule, glyph = [], []
    for run in ('swipeHalf', 'swipeComplete', 'swipeCancel'):
        tr = tracks(root, f'grow-{run}')
        card = next(v for v in tr.values()
                    if v['role'][1] == 'card' and abs(v['pts'][0][1]) < 1)
        x = {round(p[0], 3): p[1] for p in card['pts']}
        for vid, out, value in (('v109', capsule, lambda q: (q[3] - 107.33) / (44 - 107.33)),
                                ('v66', glyph, lambda q: (q[1] - 289.67) / 60)):
            seen = set()
            for q in tr[vid]['pts']:
                card_x = x.get(round(q[0], 3))
                if card_x is None or card_x <= 5 or round(card_x, 1) in seen:
                    continue
                seen.add(round(card_x, 1))
                out.append((card_x / 402, value(q)))
    for label, pts in (('capsule width', capsule), ('kept glyph travel', glyph)):
        k = sum(p * f for p, f in pts) / sum(p * p for p, f in pts)
        error = math.sqrt(sum((f - k * p) ** 2 for p, f in pts) / len(pts))
        print(f'swipe {label:28} {k:.3f} x progress  rms {error:.4f}  n {len(pts)}')


def phone_swipe(path):
    """Trailing capsule width against the page card while a finger swipes back."""
    header, frames, meta, events = load(path)
    analyze.CHILDREN.clear()
    swiping = False
    last = None
    for frame in frames:
        for event in frame.get('ev', []):
            if event['name'] == 'touch' and event['phase'] == 'began':
                swiping = event['x'] < 40
                print(f'swipe starts at x {event["x"]:.1f}' if swiping else 'tap')
                last = None
            elif event['name'] == 'touch' and event['phase'] in ('ended', 'cancelled'):
                if swiping:
                    print(f'release at finger x {event["x"]:.1f}')
                swiping = False
        if not swiping:
            continue
        rows = {v[0]: v for v in frame['v']}
        cards = [rows[k] for k in rows if k in meta and 'ParallaxTransitionCardView' in meta[k]['cls']]
        capsule = next((rows[k] for k in rows if k in meta and 'GlassInteractionView'
                        in meta[k]['cls'] and rows[k][1] > 400), None)
        if not cards or capsule is None:
            continue
        card = max(cards, key=lambda c: c[1])
        state = (round(capsule[1], 2), round(capsule[3], 2))
        if state != last:
            print(f'  card x {card[1]:6.1f} (p {card[1] / 669:.3f})  trailing capsule '
                  f'x {state[0]:.2f} w {state[1]:.2f}')
            last = state


def frame(t):
    return spring(t - 0.044, 0.375, 0.78)


def main():
    root = sys.argv[1]
    s = lambda *a, **k: series(root, *a, **k)
    p = lambda *a, **k: progress(root, *a, **k)

    report('capsule frame (grow centre)', fit_spring(
        [s('grow-push', 'v27', lambda q: (364 - (q[1] + q[3] / 2)) / (364 - 332.33), lo=-0.02,
           hi=0.7, mode='pulse')]))
    for axis, key, runs in [
        ('height', 4, [('swap-push', 'v27'), ('leading-push', 'v27')]),
        ('width', 3, [('leading-push', 'v27')]),
    ]:
        data = [s(name, vid, lambda q, key=key: (q[key] - 44) / 8.8, lo=-0.02, hi=0.75,
                  mode='pulse')
                for name, vid in runs]
        (r, z, d, hold, amplitude), error = fit_pulse(data)
        print(f'capsule {axis} bulge{"":20} {amplitude:.3f} (S(t) - S(t - {hold:.3f})), '
              f'S = spring {r:.3f} / {z:.3f} from {d:+.3f} s  rms {error:.4f}')
    report('incoming glyph size', fit_spring(
        [p('swap-push', 'v79', 3, 0.2 * 25.33, 25.33), p('leading-push', 'v67', 3, 0.2 * 16.3, 16.3)],
        0.28, 0.69))
    report('incoming glyph opacity', fit_spring(
        [p('swap-push', 'v79', 5, 0, 1), p('leading-push', 'v67', 5, 0, 1)], 0.34, 0.84))
    report('outgoing glyph size', fit_spring(
        [p('swap-push', 'v39', 3, 27.0, 0.2 * 27.0), p('leading-push', 'v33', 3, 22.67, 0.2 * 22.67)],
        0.42, 0.74))
    report('outgoing glyph opacity', fit_spring(
        [p('swap-push', 'v39', 5, 1, 0), p('leading-push', 'v33', 5, 1, 0)], 0.375, 0.78))
    report('materializing capsule size', fit_spring(
        [p('swap-push', 'v83', 3, 52.8, 44), p('add-push', 'v63', 3, 123.3, 107.33),
         p('bottomDrop-pop', 'v121', 3, 57.6, 48)], 0.375, 0.78))
    report('materializing capsule opacity', fit_spring(
        [p('swap-push', 'v83', 5, 0, 1), p('add-push', 'v63', 5, 0, 1),
         p('bottomDrop-pop', 'v121', 5, 0, 1)], 0.34, 0.84))
    report('dematerializing capsule', fit_spring(
        [p('drop-push', 'v70', 3, 107.33, 123.3), p('bottomDrop-push', 'v81', 3, 48, 57.6),
         p('drop-push', 'v70', 5, 1, 0), p('bottomDrop-push', 'v81', 5, 1, 0)], 0.375, 0.78))
    report('reduce motion fade in', fit_spring(
        [p('rm-swap-push', 'v78', 5, 0, 1), p('rm-swap-push', 'v86', 5, 0, 1),
         p('rm-drop-push', 'v80', 5, 0, 1)], 0.34, 0.84))
    report('reduce motion fade out', fit_spring(
        [p('rm-swap-push', 'v39', 5, 1, 0), p('rm-drop-push', 'v70', 5, 1, 0),
         p('rm-drop-push', 'v33', 5, 1, 0)], 0.375, 0.78))
    same = [('bottomSame-push', 'v37', 'v84', 30.0, 21.0), ('bottomSame-push', 'v44', 'v90', 26.7, 18.7),
            ('bottomSame-pop', 'v84', 'v130', 30.0, 21.0), ('bottomSame-pop', 'v90', 'v136', 26.7, 18.7),
            ('bottomSwap-push', 'v44', 'v91', 26.7, 18.7)]
    report('same bottom glyph out size (0.7)', fit_spring(
        [p(name, old, 3, rest, small) for name, old, _, rest, small in same]))
    report('same bottom glyph out opacity', fit_spring(
        [p(name, old, 5, 1, 0) for name, old, _, _, _ in same]))
    report('same bottom glyph in size (0.7)', fit_spring(
        [p(name, new, 3, small, rest) for name, _, new, rest, small in same]))
    report('same bottom glyph in opacity', fit_spring(
        [p(name, new, 5, 0, 1) for name, _, new, _, _ in same]))
    report('  with glyph out springs', fit_spring(
        [p(name, old, 3, rest, small) for name, old, _, rest, small in same], 0.42, 0.74))
    report('  with glyph out opacity spring', fit_spring(
        [p(name, old, 5, 1, 0) for name, old, _, _, _ in same], 0.375, 0.78))
    report('  with glyph in size spring', fit_spring(
        [p(name, new, 3, small, rest) for name, _, new, rest, small in same], 0.28, 0.69))
    report('  with glyph in opacity spring', fit_spring(
        [p(name, new, 5, 0, 1) for name, _, new, _, _ in same], 0.34, 0.84))

    swipe_fits(root)
    if '--phone' in sys.argv:
        phone_swipe(sys.argv[sys.argv.index('--phone') + 1])

    if '--reduced-grow' in sys.argv:
        grow = sys.argv[sys.argv.index('--reduced-grow') + 1]
        centre = lambda q: (364 - (q[1] + q[3] / 2)) / (364 - 332.33)
        report('reduce motion frame (grow push)', fit_spring(
            [series(grow, 'rm-grow-push', 'v27', centre, lo=-0.02, hi=0.7, mode='pulse')], 0.375, 0.78))
        report('reduce motion frame (grow pop)', fit_spring(
            [series(grow, 'rm-grow-pop', 'v27', lambda q: 1 - centre(q), lo=-0.02, hi=0.7,
                    mode='pulse')], 0.375, 0.78))

    if '--tables' not in sys.argv:
        return
    t = lambda name, vid, value, hi=0.44, lo=0.0: s(name, vid, value, lo=lo, hi=hi, mode='table')
    tables = {
        'swapHeight': t('swap-push', 'v27', lambda q: q[4] / 44),
        'swapWidth': t('swap-push', 'v27', lambda q: (q[3] - (107.33 + (105.7 - 107.33) * frame(q[0]))) / 16),
        'swapOutScale': t('swap-push', 'v39', lambda q: q[3] / 27.0, hi=0.34),
        'swapOutOpacity': t('swap-push', 'v39', lambda q: q[5], hi=0.34),
        'swapInScale': t('swap-push', 'v79', lambda q: q[3] / 25.33),
        'swapInOpacity': t('swap-push', 'v79', lambda q: q[5]),
        'growCentre': t('grow-push', 'v27', lambda q: (364 - (q[1] + q[3] / 2)) / (364 - 332.33)),
        'growHeight': t('grow-push', 'v27', lambda q: q[4] / 44),
        'dropOpacity': t('drop-push', 'v70', lambda q: q[5], hi=0.4),
        'dropHeight': t('drop-push', 'v70', lambda q: q[4] / 44, hi=0.4),
        'addOpacity': t('add-push', 'v63', lambda q: q[5], hi=0.4),
        'addHeight': t('add-push', 'v63', lambda q: q[4] / 44, hi=0.4),
        'backInOpacity': t('drop-push', 'v76', lambda q: q[5], hi=0.4),
        'backInSize': t('drop-push', 'v76', lambda q: q[3] / 44, hi=0.4),
        'backOutOpacity': t('drop-pop', 'v111', lambda q: q[5], hi=0.4),
        'leadingWidth': t('leading-push', 'v27', lambda q: q[3] / 44),
        'leadingHeight': t('leading-push', 'v27', lambda q: q[4] / 44),
        'reducedIn': t('rm-swap-push', 'v78', lambda q: q[5], hi=0.34),
        'reducedOut': t('rm-swap-push', 'v39', lambda q: q[5], hi=0.4),
        'sameOutScale': t('bottomSame-push', 'v37', lambda q: q[3] / 30.0, hi=0.34),
        'sameOutOpacity': t('bottomSame-push', 'v37', lambda q: q[5], hi=0.34),
        'sameInScale': t('bottomSame-push', 'v84', lambda q: q[3] / 30.0),
        'sameInOpacity': t('bottomSame-push', 'v84', lambda q: q[5]),
        'bottomSwapWidth': t('bottomSwap-push', 'v31', lambda q: q[3] / 48),
        'bottomSwapHeight': t('bottomSwap-push', 'v31', lambda q: q[4] / 48),
        'bottomDropOpacity': t('bottomDrop-push', 'v81', lambda q: q[5], hi=0.4),
        'bottomDropSize': t('bottomDrop-push', 'v81', lambda q: q[3] / 48, hi=0.4),
    }
    if '--reduced-grow' in sys.argv:
        grow = sys.argv[sys.argv.index('--reduced-grow') + 1]
        tables['reducedGrowCentre'] = series(
            grow, 'rm-grow-push', 'v27', lambda q: (364 - (q[1] + q[3] / 2)) / (364 - 332.33),
            lo=0.0, hi=0.44, mode='table')
    out = []
    for name, rows in tables.items():
        kept = []
        for time, value in rows:
            if kept and abs(value - kept[-1][1]) < 1e-9 and abs(value - 1) > 1e-3 and abs(value) > 1e-3:
                continue
            kept.append((time, value))
        body = ''.join(f'  ({time:.4f}, {value:.4f}),\n' for time, value in kept)
        out.append(f'const _{name} = <(double, double)>[\n{body}];\n')
    with open(sys.argv[sys.argv.index('--tables') + 1], 'w') as f:
        f.write('\n'.join(out))


if __name__ == '__main__':
    main()
