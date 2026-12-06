import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/rendering/superellipse.dart';

/// Shape codes the glass shader reads from `u_state.y` (float 43).
@internal
abstract final class ContourCode {
  static const double box = 0;
  static const double superellipse = 1;
  static const double unevenBox = 2;
  static const double unevenSuperellipse = 3;
  static const double ellipse = 4;
  static const double polygon = 5;
}

/// Most points a custom contour sends to the shader.
@visibleForTesting
const int contourMaxPoints = 128;

const double _contourBreak = 1000000000;

/// The shader's shape code for [shape].
@internal
double contourCode(PrismShape shape) => switch (shape.contour) {
  PrismContour.box =>
    shape.isSmooth && shape.radius > .001
        ? ContourCode.superellipse
        : ContourCode.box,
  PrismContour.uneven =>
    shape.isSmooth ? ContourCode.unevenSuperellipse : ContourCode.unevenBox,
  PrismContour.ellipse => ContourCode.ellipse,
  PrismContour.custom => ContourCode.polygon,
  PrismContour.concentric => contourCode(shape.live),
};

/// The `u_shapeA`–`u_shapeD` and `u_curve` block for [shape] within [size].
@internal
List<double> contourUniforms(PrismShape shape, Size size) =>
    switch (contourCode(shape.live)) {
      ContourCode.superellipse => superellipseUniforms(size, shape.radius),
      ContourCode.unevenSuperellipse => _withRadii(
        unevenSuperellipseUniforms(size, shape.cornerRadii(size)),
        shape.cornerRadii(size),
      ),
      ContourCode.unevenBox => _withRadii(
        List.filled(superellipseUniformCount, 0),
        shape.cornerRadii(size),
      ),
      ContourCode.polygon => polygonUniforms(shape.path(size)),
      _ => List.filled(superellipseUniformCount, 0),
    };

List<double> _withRadii(List<double> values, PrismCornerRadii radii) {
  final (topLeft, topRight, bottomRight, bottomLeft) = radii;
  return values..setAll(4, [topLeft, topRight, bottomRight, bottomLeft]);
}

/// Packs [path] as closed polygons with the inside on each edge's left.
@visibleForTesting
List<double> polygonUniforms(Path path) {
  final contours = [
    for (final metric in path.computeMetrics())
      if (metric.length > 0)
        [
          for (
            var i = 0, n = (metric.length * 2).ceil().clamp(64, 2048);
            i < n;
            i++
          )
            metric.getTangentForOffset(metric.length * i / n)!.position,
        ],
  ];
  var points = <List<Offset>>[];
  for (var tolerance = .05; ; tolerance *= 1.5) {
    points = [
      for (final contour in contours)
        if (_simplify(contour, tolerance) case final simple
            when simple.length > 2)
          simple,
    ];
    if (points.fold(0, (sum, contour) => sum + contour.length + 2) <=
        contourMaxPoints) {
      break;
    }
  }
  final values = List<double>.filled(superellipseUniformCount, 0)
    ..fillRange(20, superellipseUniformCount, _contourBreak);
  var count = 0;
  for (final contour in points) {
    final ordered = _insideLeft(path, contour)
        ? contour
        : contour.reversed.toList();
    for (final point in [
      ...ordered,
      ordered.first,
      const Offset(_contourBreak, _contourBreak),
    ]) {
      values
        ..[20 + count * 2] = point.dx
        ..[21 + count * 2] = point.dy;
      count++;
    }
  }
  values
    ..[16] = count.toDouble()
    ..[17] = path.fillType == PathFillType.evenOdd ? 1 : 0;
  return values;
}

bool _insideLeft(Path path, List<Offset> contour) {
  var longest = 0;
  var length = 0.0;
  for (var i = 0; i < contour.length; i++) {
    final edge = contour[(i + 1) % contour.length] - contour[i];
    if (edge.distance > length) {
      length = edge.distance;
      longest = i;
    }
  }
  final a = contour[longest];
  final edge = contour[(longest + 1) % contour.length] - a;
  final left = Offset(edge.dy, -edge.dx) / edge.distance;
  return path.contains(a + edge / 2 + left * .05);
}

List<Offset> _simplify(List<Offset> points, double tolerance) {
  final keep = List.filled(points.length + 1, false)
    ..[0] = true
    ..[points.length] = true;
  Offset at(int i) => points[i % points.length];
  final spans = [(0, points.length)];
  while (spans.isNotEmpty) {
    final (start, end) = spans.removeLast();
    final a = at(start);
    final b = at(end);
    final edge = b - a;
    var farthest = -1;
    var distance = tolerance;
    for (var i = start + 1; i < end; i++) {
      final p = at(i) - a;
      final d = edge.distanceSquared < 1e-12
          ? p.distance
          : (p.dx * edge.dy - p.dy * edge.dx).abs() / edge.distance;
      if (d > distance) {
        distance = d;
        farthest = i;
      }
    }
    if (farthest < 0) continue;
    keep[farthest] = true;
    spans
      ..add((start, farthest))
      ..add((farthest, end));
  }
  return [
    for (var i = 0; i < points.length; i++)
      if (keep[i]) points[i],
  ];
}
