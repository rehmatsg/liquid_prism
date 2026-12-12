import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show internal;

@internal
double? prismLerpDouble(
  double? a,
  double? b,
  double t, {
  double? min,
  double? max,
}) {
  if (a == null && b == null) return null;
  if (a == null || b == null) return t < 0.5 ? a : b;
  final value = ui.lerpDouble(a, b, t)!;
  if (min != null && value < min) return min;
  if (max != null && value > max) return max;
  return value;
}

@internal
Duration? prismLerpDuration(Duration? a, Duration? b, double t) {
  if (a == null && b == null) return null;
  if (a == null || b == null) return t < 0.5 ? a : b;
  return Duration(
    microseconds: ui.lerpDouble(a.inMicroseconds, b.inMicroseconds, t)!.round(),
  );
}
