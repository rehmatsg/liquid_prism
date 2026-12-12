import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/primitives.dart';

void main() {
  group('PrismFadeCurve', () {
    const curve = PrismFadeCurve();

    test('matches smoothstep polynomial and boundary conditions', () {
      expect(curve.transform(0), 0);
      expect(curve.transform(0.5), 0.5);
      expect(curve.transform(1), 1);

      for (final t in const [0.1, 0.25, 0.33, 0.67, 0.75, 0.9]) {
        final expected = t * t * (3 - 2 * t);
        expect(curve.transform(t), closeTo(expected, 1e-12));
        expect(curve.transform(t) + curve.transform(1 - t), closeTo(1, 1e-12));
      }
    });

    test('is strictly monotonic across [0, 1]', () {
      var previous = curve.transform(0);
      for (var i = 1; i <= 20; i++) {
        final current = curve.transform(i / 20);
        expect(current, greaterThan(previous));
        previous = current;
      }
    });
  });

  group('PrismEdge', () {
    test('reports axis orientation and start flags for every edge', () {
      expect(PrismEdge.top.isHorizontal, isTrue);
      expect(PrismEdge.top.isStart, isTrue);
      expect(PrismEdge.bottom.isHorizontal, isTrue);
      expect(PrismEdge.bottom.isStart, isFalse);
      expect(PrismEdge.left.isHorizontal, isFalse);
      expect(PrismEdge.left.isStart, isTrue);
      expect(PrismEdge.right.isHorizontal, isFalse);
      expect(PrismEdge.right.isStart, isFalse);
    });
  });

  group('PrismEdgeFade', () {
    test('gradient applies floor, opacity, plateau, and alignment', () {
      final gradient = PrismEdgeFade.gradient(
        color: const Color(0x80204060),
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        plateau: 0.2,
        floor: 0.25,
        opacity: 0.5,
      );
      expect(gradient.begin, Alignment.centerLeft);
      expect(gradient.end, Alignment.centerRight);
      final stops = gradient.stops!;
      expect(stops, hasLength(gradient.colors.length));
      expect(stops.first, 0);
      expect(stops[1], closeTo(0.2, 1e-12));
      expect(stops.last, 1);
      for (var i = 1; i < stops.length; i++) {
        expect(stops[i], greaterThan(stops[i - 1]));
      }

      final peak = const Color(0x80204060).a * 0.5;
      expect(gradient.colors.first.a, closeTo(peak, 1e-6));
      expect(gradient.colors.last.a, closeTo(peak * 0.25, 1e-6));
    });
  });
}
