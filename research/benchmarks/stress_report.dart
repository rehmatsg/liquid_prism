import 'dart:convert';
import 'dart:ui' show FrameTiming;

/// Identifies the report layout; bump it whenever a key is added or renamed.
const stressSchema = 'liquid_prism.stress/1';

/// Frame budgets, in milliseconds, that a frame misses when its build or
/// raster time exceeds them.
const stressBudgetsMs = {'60': 1000 / 60, '120': 1000 / 120};

/// The engine's timing of one frame.
class StressFrame {
  const StressFrame({
    required this.number,
    required this.build,
    required this.raster,
  });

  StressFrame.fromTiming(FrameTiming timing)
    : number = timing.frameNumber,
      build = timing.buildDuration,
      raster = timing.rasterDuration;

  /// The engine frame number, which `PlatformDispatcher.frameData` also reports.
  final int number;
  final Duration build;
  final Duration raster;
}

/// What happened during one phase, apart from its frames.
class StressPhaseRecord {
  const StressPhaseRecord.ran({
    required this.name,
    required this.description,
    required this.afterFrame,
    required this.throughFrame,
    required this.duration,
    required this.peakRssBytes,
    required this.endRssBytes,
    required this.thermalState,
  }) : skipReason = null;

  const StressPhaseRecord.skipped({
    required this.name,
    required this.description,
    required String this.skipReason,
  }) : afterFrame = 0,
       throughFrame = 0,
       duration = Duration.zero,
       peakRssBytes = null,
       endRssBytes = null,
       thermalState = null;

  final String name;
  final String description;

  /// Why the phase did not run on this platform, or null when it ran.
  final String? skipReason;

  /// The last frame number begun before the phase started.
  final int afterFrame;

  /// The last frame number begun before the phase ended.
  final int throughFrame;

  final Duration duration;
  final int? peakRssBytes;
  final int? endRssBytes;

  /// `ProcessInfo.thermalState` at the end of the phase: nominal, fair,
  /// serious or critical; null where the platform does not report it.
  final String? thermalState;

  bool get ran => skipReason == null;

  /// Whether [frame] began while this phase ran.
  bool contains(StressFrame frame) =>
      ran && frame.number > afterFrame && frame.number <= throughFrame;
}

/// The device and build a report was measured on.
class StressDevice {
  const StressDevice({
    required this.platform,
    required this.os,
    required this.buildMode,
    required this.logicalSize,
    required this.devicePixelRatio,
    required this.refreshRate,
  });

  final String platform;
  final String os;
  final String buildMode;
  final (double, double) logicalSize;
  final double devicePixelRatio;
  final double refreshRate;

  Map<String, Object?> toJson() => {
    'platform': platform,
    'os': os,
    'buildMode': buildMode,
    'logicalSize': [logicalSize.$1, logicalSize.$2],
    'devicePixelRatio': devicePixelRatio,
    'refreshRate': _round(refreshRate),
  };
}

/// Per-phase frame metrics of one stress run, as JSON and as markdown.
class StressReport {
  const StressReport({
    required this.label,
    required this.startedAt,
    required this.device,
    required this.phases,
    required this.frames,
  });

  /// Names the build measured, such as a commit.
  final String label;
  final DateTime startedAt;
  final StressDevice device;
  final List<StressPhaseRecord> phases;
  final List<StressFrame> frames;

  Map<String, Object?> toJson() => {
    'schema': stressSchema,
    'label': label,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'device': device.toJson(),
    'budgetsMs': {
      for (final MapEntry(:key, :value) in stressBudgetsMs.entries)
        key: _round(value),
    },
    'phases': [for (final phase in phases) _phaseJson(phase)],
    'total': _metrics(
      frames.where((frame) => phases.any((p) => p.contains(frame))).toList(),
    ),
  };

  String toJsonString() =>
      '${const JsonEncoder.withIndent('  ').convert(toJson())}\n';

  Map<String, Object?> _phaseJson(StressPhaseRecord phase) => {
    'name': phase.name,
    'description': phase.description,
    'status': phase.ran ? 'ran' : 'skipped',
    'skipReason': phase.skipReason,
    'durationMs': phase.ran ? phase.duration.inMilliseconds : null,
    ..._metrics(phase.ran ? frames.where(phase.contains).toList() : null),
    'peakRssMb': _megabytes(phase.peakRssBytes),
    'endRssMb': _megabytes(phase.endRssBytes),
    'thermalState': phase.thermalState,
  };

  /// Build and raster percentiles and missed-frame counts; all null for a
  /// phase that did not run.
  static Map<String, Object?> _metrics(List<StressFrame>? frames) {
    final build = frames?.map((f) => f.build).toList();
    final raster = frames?.map((f) => f.raster).toList();
    return {
      'frames': frames?.length,
      'buildMs': _percentiles(build),
      'rasterMs': _percentiles(raster),
      for (final MapEntry(:key, :value) in stressBudgetsMs.entries)
        'missed$key': frames
            ?.where(
              (f) => _ms(f.build) > value || _ms(f.raster) > value,
            )
            .length,
    };
  }

  static Map<String, double?> _percentiles(List<Duration>? durations) {
    final sorted = durations?.map(_ms).toList()?..sort();
    double? at(double p) => sorted == null || sorted.isEmpty
        ? null
        : _round(
            sorted[(p * sorted.length).ceil().clamp(1, sorted.length) - 1],
          );
    return {'p50': at(.5), 'p90': at(.9), 'p99': at(.99), 'max': at(1)};
  }

  String toMarkdown() {
    final json = toJson();
    final size = device.logicalSize;
    final lines = [
      '# Glass stress: $label',
      '',
      '${device.platform} ${device.os}, ${device.buildMode}, '
          '${_number(size.$1)}x${_number(size.$2)} pt @${_number(device.devicePixelRatio)}x, '
          '${_number(device.refreshRate)} Hz, started '
          '${json['startedAt']}.',
      '',
      'Times in ms (p50 / p90 / p99 / max). A frame misses a budget when its '
          'build or raster time exceeds 16.7 ms (60 Hz) or 8.3 ms (120 Hz).',
      '',
      '| Phase | Frames | Build | Raster | Missed 60 / 120 | Peak RSS MB | Thermal |',
      '| --- | ---: | --- | --- | ---: | ---: | --- |',
      for (final phase in json['phases']! as List<Object?>)
        _row(phase! as Map<String, Object?>),
      _row({'name': '**total**', ...json['total']! as Map<String, Object?>}),
      '',
    ];
    return lines.join('\n');
  }

  static String _row(Map<String, Object?> phase) {
    if (phase['status'] == 'skipped') {
      return '| ${phase['name']} | skipped: ${phase['skipReason']} | | | | | |';
    }
    String times(Object? metrics) => (metrics! as Map<String, Object?>).values
        .map((v) => v == null ? '-' : (v as double).toStringAsFixed(2))
        .join(' / ');
    return '| ${phase['name']} | ${phase['frames']} | '
        '${times(phase['buildMs'])} | ${times(phase['rasterMs'])} | '
        '${phase['missed60']} / ${phase['missed120']} | '
        '${phase['peakRssMb'] ?? '-'} | ${phase['thermalState'] ?? '-'} |';
  }
}

double _ms(Duration duration) => duration.inMicroseconds / 1000;

double _round(double value) => (value * 1000).roundToDouble() / 1000;

double? _megabytes(int? bytes) =>
    bytes == null ? null : (bytes / (1 << 20) * 10).roundToDouble() / 10;

String _number(double value) =>
    value == value.roundToDouble() ? value.toInt().toString() : '$value';
