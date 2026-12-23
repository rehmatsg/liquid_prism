#!/usr/bin/env python3
"""Merge the test shards' lcov reports and summarise line coverage.

  coverage.py [--output merged.info] [--min-coverage PCT] REPORT...

Prints Markdown for the GitHub job summary: total line coverage and one row
per lib/src area. A line counts as covered when any shard ran it. Reports
that do not exist are skipped; when --min-coverage is set, total line coverage
below the floor (or missing data) exits non-zero.
"""
import argparse
from pathlib import Path
import sys

AREAS = ('core', 'theme', 'rendering', 'controls', 'navigation', 'menu', 'testing')
OTHER = 'other'


def parse(text, into):
    """Adds each source line's hit count in an lcov report to `into`."""
    lines = None
    for record in text.splitlines():
        if record.startswith('SF:'):
            lines = into.setdefault(record[3:].strip(), {})
        elif record.startswith('DA:') and lines is not None:
            number, hits = record[3:].split(',')[:2]
            lines[int(number)] = lines.get(int(number), 0) + int(hits)
        elif record.strip() == 'end_of_record':
            lines = None
    return into


def merge(reports):
    merged = {}
    for report in reports:
        parse(Path(report).read_text(), merged)
    return merged


def lcov(merged):
    out = []
    for source in sorted(merged):
        lines = merged[source]
        out.append(f'SF:{source}')
        out.extend(f'DA:{number},{lines[number]}' for number in sorted(lines))
        out.append(f'LF:{len(lines)}')
        out.append(f'LH:{sum(1 for hits in lines.values() if hits)}')
        out.append('end_of_record')
    return '\n'.join(out) + '\n' if out else ''


def area(source):
    parts = Path(source).as_posix().split('/')
    for index in range(len(parts) - 2):
        if parts[index:index + 2] == ['lib', 'src'] and parts[index + 2] in AREAS:
            return parts[index + 2]
    return OTHER


def tally(merged):
    """(covered, total) line counts for each area, in AREAS order, then other."""
    counts = {name: [0, 0] for name in (*AREAS, OTHER)}
    for source, lines in merged.items():
        count = counts[area(source)]
        count[0] += sum(1 for hits in lines.values() if hits)
        count[1] += len(lines)
    return {name: tuple(count) for name, count in counts.items()}


def totals(merged):
    """(covered, total) line counts over every area."""
    counts = tally(merged).values()
    return sum(c for c, _ in counts), sum(t for _, t in counts)


def percent(covered, total):
    return f'{100 * covered / total:.1f}%' if total else 'n/a'


def summary(merged, reports):
    if not merged:
        return '## Line coverage\n\nNo coverage data was found.\n'
    covered, total = totals(merged)
    plural = '' if reports == 1 else 's'
    rows = [
        '## Line coverage',
        '',
        f'**{percent(covered, total)}** of {total:,} lines '
        f'({covered:,} covered), merged from {reports} shard report{plural}. '
        'Only libraries that a test loads are counted.',
        '',
        '| Area | Covered | Lines | Coverage |',
        '|:-|-:|-:|-:|',
    ]
    for name, (hit, lines) in tally(merged).items():
        if name == OTHER and not lines:
            continue
        label = 'Other' if name == OTHER else f'`lib/src/{name}`'
        rows.append(f'| {label} | {hit:,} | {lines:,} | {percent(hit, lines)} |')
    rows.append(f'| **Total** | **{covered:,}** | **{total:,}** '
                f'| **{percent(covered, total)}** |')
    return '\n'.join(rows) + '\n'


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('--output', type=Path)
    parser.add_argument('--min-coverage', type=float)
    parser.add_argument('reports', nargs='*', type=Path)
    args = parser.parse_args(argv)
    found = [report for report in args.reports if report.is_file()]
    for report in args.reports:
        if not report.is_file():
            print(f'coverage: skipping missing report {report}', file=sys.stderr)
    merged = merge(found)
    if args.output is not None:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(lcov(merged))
    print(summary(merged, len(found)), end='')
    if args.min_coverage is not None:
        covered, total = totals(merged)
        if not total:
            print(
                f'coverage: no coverage data found (required >= {args.min_coverage:.1f}%)',
                file=sys.stderr,
            )
            return 1
        actual = 100 * covered / total
        if actual < args.min_coverage:
            print(
                f'coverage: {actual:.1f}% is below the {args.min_coverage:.1f}% floor',
                file=sys.stderr,
            )
            return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
