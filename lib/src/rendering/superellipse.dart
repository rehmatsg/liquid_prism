// Geometry adapted from Flutter's RoundSuperellipseParam (BSD-3-Clause).
// Copyright 2013 The Flutter Authors. See LICENSES/flutter-BSD-3-Clause.txt.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

@internal
const int superellipseUniformCount = 276;

@internal
List<double> superellipseUniforms(Size size, double radius) {
  if (radius <= .001 || size.isEmpty) {
    return List.filled(superellipseUniformCount, 0);
  }
  final r = math.min(radius, size.shortestSide / 2);
  final top = _octant(size.width / 2, r);
  final right = _octant(size.height / 2, r);
  final values = <double>[
    top.$1,
    right.$1,
    size.width / 2,
    size.height / 2,
    ...top.$2,
    ...right.$2,
    math.cos(top.$2[3]),
    math.cos(right.$2[3]),
    0,
    0,
  ];
  final pTop = 2 / top.$1;
  final pRight = 2 / right.$1;
  for (var k = 0; k <= 64; k++) {
    final theta = k * math.pi / 256;
    final c = math.cos(theta);
    final s = math.sin(theta);
    values
      ..add(math.pow(c, pTop).toDouble())
      ..add(math.pow(s, pTop).toDouble())
      ..add(math.pow(c, pRight).toDouble())
      ..add(math.pow(s, pRight).toDouble());
  }
  assert(
    values.length == superellipseUniformCount,
    'superellipse uniform count must match the shader ABI',
  );
  return values;
}

@internal
List<double> unevenSuperellipseUniforms(
  Size size,
  (double, double, double, double) radii,
) {
  final (topLeft, topRight, bottomRight, bottomLeft) = radii;
  double split(double end, double low, double high) =>
      low == 0 && high == 0 ? end / 2 : end * low / (low + high);
  final top = split(size.width, topLeft, topRight);
  final right = split(size.height, topRight, bottomRight);
  final bottom = split(size.width, bottomLeft, bottomRight);
  final left = split(size.height, topLeft, bottomLeft);
  final values = List<double>.filled(superellipseUniformCount, 0);
  var index = 16;
  for (final (center, corner, radius) in [
    (Offset(top, left), Offset.zero, topLeft),
    (Offset(top, right), Offset(size.width, 0), topRight),
    (Offset(bottom, right), Offset(size.width, size.height), bottomRight),
    (Offset(bottom, left), Offset(0, size.height), bottomLeft),
  ]) {
    final half = corner - center;
    final r = math.min(radius, math.min(half.dx.abs(), half.dy.abs()));
    if (r > .001) {
      final horizontal = _octant(half.dx.abs(), r);
      final vertical = _octant(half.dy.abs(), r);
      values.setAll(index, [
        center.dx,
        center.dy,
        half.dx.abs(),
        half.dy.abs(),
        ...horizontal.$2.take(3),
        math.cos(horizontal.$2[3]),
        ...vertical.$2.take(3),
        math.cos(vertical.$2[3]),
        horizontal.$1,
        vertical.$1,
        half.dx.sign,
        half.dy.sign,
      ]);
    }
    index += 16;
  }
  return values;
}

(double, List<double>) _octant(double a, double radius) {
  final ratio = 2 * a / radius;
  double n;
  double k;
  if (ratio > 5) {
    n = 1.559599389 * (ratio - 5) + _table.last.$1;
    k = .522807185 * (ratio - 5) + _table.last.$2;
  } else {
    final t = ratio < 2.5 ? (ratio - 2) * 10 : (ratio - 2.5) * 2 + 5;
    final index = t.floor().clamp(0, _table.length - 2);
    final f = t - index;
    n = _table[index].$1 * (1 - f) + _table[index + 1].$1 * f;
    k = _table[index].$2 * (1 - f) + _table[index + 1].$2 * f;
  }
  final x = (1 - 1 / k) * a;
  final y = math.pow(1 - math.pow(x / a, n), 1 / n) * a;
  final slope = math.pow(x / y, n - 1);
  final d = (x - slope * y) / (1 - slope);
  final g = .29289321881 * radius;
  final circleRadius = (a - d - g) * math.sqrt2;
  final point = Offset(x, y);
  final middle = Offset(a - g, a - g);
  final delta = middle - point;
  final perpendicular = Offset(-delta.dy, delta.dx) / delta.distance;
  final center =
      (point + middle) / 2 -
      perpendicular *
          math.sqrt(
            math.max(
              0,
              circleRadius * circleRadius - delta.distanceSquared / 4,
            ),
          );
  final v = point - center;
  final span = (math.atan2(v.dy, v.dx) - math.pi / 4).abs();
  return (n, [center.dx, center.dy, circleRadius, span]);
}

const List<(double, double)> _table = [
  (2, 1.13276676),
  (2.18349805, 1.20311921),
  (2.33888662, 1.28698796),
  (2.48660575, 1.36351941),
  (2.62226596, 1.44717976),
  (2.75148990, 1.53385819),
  (3.36298265, 1.98288283),
  (4.08649929, 2.23811846),
  (4.85481134, 2.47563463),
  (5.62945551, 2.72948597),
  (6.43023796, 2.98020421),
];
