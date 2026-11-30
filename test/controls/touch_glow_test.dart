import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/touch_glow.dart';

void main() {
  test('glow levels follow the native size table', () {
    for (final (size, fill, halo, diameter) in [
      (const Size(44, 44), 1.0, 1.0, 66.0),
      (const Size(140, 48), .966, .297, 72.0),
      (const Size(300, 60), .862, .286, 90.0),
      (const Size(274, 62), .845, .284, 93.0),
    ]) {
      expect(
        PrismTouchGlow.fillOpacity(size),
        closeTo(fill, .002),
        reason: '$size',
      );
      expect(
        PrismTouchGlow.haloOpacity(size),
        closeTo(halo, .003),
        reason: '$size',
      );
      expect(PrismTouchGlow.haloDiameter(size), diameter, reason: '$size');
    }
    expect(PrismTouchGlow.fillOpacity(const Size(400, 400)), .3);
    expect(
      const PrismTouchGlow(position: Offset(1, 2), level: .5),
      const PrismTouchGlow(position: Offset(1, 2), level: .5),
    );
  });

  testWidgets('a held glass control reports its touch, spread and release', (
    tester,
  ) async {
    PrismTouchGlow? glow;
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: PrismPressable.glass(
            label: 'Glow',
            onPressed: () {},
            child: Builder(
              builder: (context) {
                glow = PrismPressFeedback.glowOf(context);
                return const SizedBox(width: 140, height: 48);
              },
            ),
          ),
        ),
      ),
    );
    expect(glow, isNull);
    final box = tester.getRect(find.byType(PrismPressable));
    final down = box.centerLeft + const Offset(28, 0);
    final finger = await tester.startGesture(down);
    await tester.pumpAndSettle();
    expect(glow!.position, down);
    expect(glow!.level, closeTo(1, .01));
    expect(glow!.spread, 1);

    await finger.moveTo(box.center);
    await tester.pumpAndSettle();
    expect(glow!.position, box.center);
    expect(glow!.spread, closeTo(1, .01));

    final outside = box.centerRight + const Offset(60, -40);
    await finger.moveTo(outside);
    await tester.pumpAndSettle();
    expect(glow!.position, outside);
    expect(glow!.spread, closeTo(2, .02));

    await finger.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(glow!.spread, greaterThan(2));
    expect(glow!.level, lessThan(1));
    await tester.pumpAndSettle();
    expect(glow, isNull);
  });

  testWidgets('the halo layer stays in the tree so a press keeps its state', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: PrismButton(
            label: 'Tap',
            onPressed: () => taps++,
            child: const Text('Tap'),
          ),
        ),
      ),
    );
    final before = tester.element(find.text('Tap'));
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Tap')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.element(find.text('Tap')), same(before));
    await finger.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });
}
