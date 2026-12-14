#!/usr/bin/env python3
"""Bundle a shard of Flutter *_test.dart files into one entrypoint and run it.

Running N test files as separate flutter_tester processes multiplies engine
startup, leak_tracker teardown, and VM coverage collection overhead by N.
Generating a single temporary entrypoint per shard preserves full test,
leak_tracker, and lcov coverage fidelity while cutting CI shard runtime by
roughly 5-10x.
"""

from __future__ import annotations

import argparse
from pathlib import Path
import subprocess
import sys


def discover_tests(test_dir: Path) -> list[Path]:
    return sorted(
        path
        for path in test_dir.rglob('*_test.dart')
        if not path.name.startswith('_shard_bundle_')
    )


def select_shard(
    files: list[Path],
    shard_index: int,
    total_shards: int,
) -> list[Path]:
    if total_shards < 1:
        raise ValueError('total_shards must be >= 1')
    if not 0 <= shard_index < total_shards:
        raise ValueError(f'shard_index {shard_index} out of range 0..{total_shards - 1}')
    return [path for i, path in enumerate(files) if i % total_shards == shard_index]


def render_bundle(test_dir: Path, files: list[Path]) -> str:
    lines = ["import 'package:flutter_test/flutter_test.dart';", '']
    for index, path in enumerate(files):
        rel = path.relative_to(test_dir).as_posix()
        lines.append(f"import '{rel}' as shard_{index};")
    lines.extend(['', 'void main() {'])
    for index, path in enumerate(files):
        rel = path.relative_to(test_dir).as_posix()
        lines.append(f"  group('{rel}', shard_{index}.main);")
    lines.append('}')
    return '\n'.join(lines) + '\n'


def build_command(
    bundle_path: Path,
    timeout: str,
    coverage_path: str | None,
) -> list[str]:
    command = ['flutter', 'test', f'--timeout={timeout}']
    if coverage_path:
        command.extend(['--coverage', '--coverage-path', coverage_path])
    command.append(str(bundle_path))
    return command


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dir', default='test', help='Test directory relative to cwd')
    parser.add_argument('--shard-index', type=int, required=True)
    parser.add_argument('--total-shards', type=int, required=True)
    parser.add_argument('--timeout', default='30s')
    parser.add_argument('--coverage-path', default=None)
    args = parser.parse_args(argv)

    test_dir = Path(args.dir).resolve()
    files = discover_tests(test_dir)
    selected = select_shard(files, args.shard_index, args.total_shards)
    if not selected:
        print(
            f'Shard {args.shard_index}/{args.total_shards} in {args.dir}: 0 test files.',
            file=sys.stderr,
        )
        return 0

    bundle_path = test_dir / f'_shard_bundle_{args.shard_index}_test.dart'
    bundle_path.write_text(render_bundle(test_dir, selected), encoding='utf-8')
    try:
        command = build_command(bundle_path, args.timeout, args.coverage_path)
        return subprocess.call(command)
    finally:
        bundle_path.unlink(missing_ok=True)


if __name__ == '__main__':
    raise SystemExit(main())
