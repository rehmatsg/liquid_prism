import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _report = bool.fromEnvironment('PRISM_MOTION_REPORT');

/// Expects [prism], sampled at the times of [native], to stay within
/// [tolerance] of it, and returns the worst difference.
double compareWithNative(
  String name,
  List<(double, double)> native,
  List<double> prism, {
  required double tolerance,
  double scale = 1,
}) {
  var worst = 0.0;
  var at = 0.0;
  for (var i = 0; i < native.length; i++) {
    final error = (prism[i] - native[i].$2).abs() * scale;
    if (error > worst) {
      worst = error;
      at = native[i].$1;
    }
  }
  if (_report) {
    stdout.writeln(
      '$name: worst ${worst.toStringAsFixed(4)} at '
      '${(at * 1000).toStringAsFixed(0)} ms (tolerance $tolerance)',
    );
  }
  expect(
    worst,
    lessThanOrEqualTo(tolerance),
    reason: '$name differs from native by $worst at ${at * 1000} ms',
  );
  return worst;
}
