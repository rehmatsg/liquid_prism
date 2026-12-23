import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/painting.dart';

@internal
T? prismLerpWhenSet<T extends Object>(
  T? a,
  T? b,
  double t,
  T? Function(T a, T b, double t) lerp,
) {
  if (a == b) return a;
  if (a == null || b == null) return t < 0.5 ? a : b;
  return lerp(a, b, t);
}

@internal
double? prismLerpDouble(
  double? a,
  double? b,
  double t, {
  double? min,
  double? max,
}) => prismLerpWhenSet(a, b, t, (a, b, t) {
  final value = ui.lerpDouble(a, b, t)!;
  if (min != null && value < min) return min;
  if (max != null && value > max) return max;
  return value;
});

@internal
Color? prismLerpColor(Color? a, Color? b, double t) =>
    prismLerpWhenSet(a, b, t, Color.lerp);

@internal
TextStyle? prismLerpTextStyle(TextStyle? a, TextStyle? b, double t) =>
    prismLerpWhenSet(a, b, t, TextStyle.lerp);

@internal
Duration? prismLerpDuration(Duration? a, Duration? b, double t) =>
    prismLerpWhenSet(a, b, t, (a, b, t) {
      final low = a < b ? a : b;
      final high = a < b ? b : a;
      final value = Duration(
        microseconds: ui
            .lerpDouble(a.inMicroseconds, b.inMicroseconds, t)!
            .round(),
      );
      if (value < low) return low;
      if (value > high) return high;
      return value;
    });

@internal
T? prismLerpInsets<T extends EdgeInsetsGeometry>(T? a, T? b, double t) =>
    prismLerpWhenSet(a, b, t, (a, b, t) {
      final value = EdgeInsetsGeometry.lerp(a, b, t)!;
      if (value is EdgeInsetsDirectional) {
        return EdgeInsetsDirectional.fromSTEB(
          value.start < 0 ? 0 : value.start,
          value.top < 0 ? 0 : value.top,
          value.end < 0 ? 0 : value.end,
          value.bottom < 0 ? 0 : value.bottom,
        ) as T;
      }
      return value.clamp(EdgeInsets.zero, EdgeInsetsGeometry.infinity) as T;
    });

@internal
Size? prismLerpSize(Size? a, Size? b, double t) =>
    prismLerpWhenSet(a, b, t, (a, b, t) {
      final value = Size.lerp(a, b, t)!;
      return Size(
        value.width < 0 ? 0 : value.width,
        value.height < 0 ? 0 : value.height,
      );
    });
