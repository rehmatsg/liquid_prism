import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../benchmarks/stress_report.dart';

StressFrame _frame(int number, double buildMs, double rasterMs) => StressFrame(
  number: number,
  build: Duration(microseconds: (buildMs * 1000).round()),
  raster: Duration(microseconds: (rasterMs * 1000).round()),
);

StressPhaseRecord _ran(String name, int after, int through) =>
    StressPhaseRecord.ran(
      name: name,
      description: '$name description',
      afterFrame: after,
      throughFrame: through,
      duration: const Duration(milliseconds: 1500),
      peakRssBytes: 300 << 20,
      endRssBytes: 280 << 20,
      thermalState: 'fair',
    );

StressReport _report() => StressReport(
  label: 'abc1234',
  startedAt: DateTime.utc(2026, 12, 6, 12),
  device: const StressDevice(
    platform: 'iOS',
    os: 'Version 27.1',
    buildMode: 'profile',
    logicalSize: (402, 874),
    devicePixelRatio: 3,
    refreshRate: 120,
  ),
  phases: [
    _ran('first', 10, 20),
    const StressPhaseRecord.skipped(
      name: 'native',
      description: 'native description',
      skipReason: 'no view',
    ),
    _ran('second', 20, 24),
  ],
  frames: [
    _frame(10, 50, 50),
    for (var i = 1; i <= 10; i++) _frame(10 + i, i.toDouble(), i * 2.0),
    _frame(21, 4, 4),
    _frame(22, 4, 9),
    _frame(23, 17, 4),
    _frame(24, 4, 4),
    _frame(25, 90, 90),
  ],
);

void main() {
  test('keeps a stable schema for diffing', () {
    final json = _report().toJson();
    expect(json.keys, [
      'schema',
      'label',
      'startedAt',
      'device',
      'budgetsMs',
      'phases',
      'total',
    ]);
    expect(json['schema'], 'liquid_prism.stress/1');
    expect(json['startedAt'], '2026-12-06T12:00:00.000Z');
    expect(json['device'], {
      'platform': 'iOS',
      'os': 'Version 27.1',
      'buildMode': 'profile',
      'logicalSize': [402, 874],
      'devicePixelRatio': 3,
      'refreshRate': 120,
    });
    expect(json['budgetsMs'], {'60': 16.667, '120': 8.333});
    final phases = (json['phases']! as List).cast<Map<String, Object?>>();
    for (final phase in phases) {
      expect(phase.keys, [
        'name',
        'description',
        'status',
        'skipReason',
        'durationMs',
        'frames',
        'buildMs',
        'rasterMs',
        'missed60',
        'missed120',
        'peakRssMb',
        'endRssMb',
        'thermalState',
      ]);
    }
    expect((json['total']! as Map).keys, [
      'frames',
      'buildMs',
      'rasterMs',
      'missed60',
      'missed120',
    ]);
    expect(
      jsonDecode(_report().toJsonString()),
      jsonDecode(jsonEncode(json)),
    );
  });

  test('attributes frames to the phase that began them', () {
    final phases = (_report().toJson()['phases']! as List)
        .cast<Map<String, Object?>>();
    final first = phases[0];
    expect(first['status'], 'ran');
    expect(first['durationMs'], 1500);
    expect(first['frames'], 10);
    expect(first['buildMs'], {'p50': 5, 'p90': 9, 'p99': 10, 'max': 10});
    expect(first['rasterMs'], {'p50': 10, 'p90': 18, 'p99': 20, 'max': 20});
    expect(first['missed60'], 2);
    expect(first['missed120'], 6);
    expect(first['peakRssMb'], 300);
    expect(first['endRssMb'], 280);
    expect(first['thermalState'], 'fair');

    final second = phases[2];
    expect(second['frames'], 4);
    expect(second['missed60'], 1);
    expect(second['missed120'], 2);
  });

  test('keeps skipped phases with null metrics', () {
    final phases = (_report().toJson()['phases']! as List)
        .cast<Map<String, Object?>>();
    expect(phases[1], {
      'name': 'native',
      'description': 'native description',
      'status': 'skipped',
      'skipReason': 'no view',
      'durationMs': null,
      'frames': null,
      'buildMs': {'p50': null, 'p90': null, 'p99': null, 'max': null},
      'rasterMs': {'p50': null, 'p90': null, 'p99': null, 'max': null},
      'missed60': null,
      'missed120': null,
      'peakRssMb': null,
      'endRssMb': null,
      'thermalState': null,
    });
  });

  test('totals only frames inside phases', () {
    final total = _report().toJson()['total']! as Map<String, Object?>;
    expect(total['frames'], 14);
    expect((total['buildMs']! as Map)['max'], 17);
    expect(total['missed60'], 3);
  });

  test('summarises each phase in one markdown row', () {
    final markdown = _report().toMarkdown();
    expect(markdown, startsWith('# Glass stress: abc1234\n'));
    expect(markdown, contains('iOS Version 27.1, profile, 402x874 pt @3x'));
    expect(
      markdown,
      contains(
        '| first | 10 | 5.00 / 9.00 / 10.00 / 10.00 | '
        '10.00 / 18.00 / 20.00 / 20.00 | 2 / 6 | 300.0 | fair |',
      ),
    );
    expect(markdown, contains('| native | skipped: no view |'));
    expect(markdown, contains('| **total** | 14 |'));
  });
}
