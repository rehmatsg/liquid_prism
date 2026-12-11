import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart'
    show PrismPressFeedback;

import '../support/rendering.dart';

void main() {
  group('PrismRubberBand', () {
    test('matches native iOS sheet upward over-drag measurements', () {
      const sheetBand = PrismRubberBand(limit: 8);
      const nativeSamples = <(double, double)>[
        (3, 1.333),
        (5, 2),
        (10.67, 3.333),
        (20, 4.667),
        (32.33, 5.667),
      ];
      for (final (raw, measured) in nativeSamples) {
        expect(sheetBand.transform(raw), closeTo(measured, 0.25));
        expect(sheetBand.transform(-raw), closeTo(-measured, 0.25));
      }
    });

    test('inverts, clamps, and asymptotes cleanly', () {
      const band = PrismRubberBand(limit: 40);
      expect(band.transform(0), 0);
      expect(band.slope(0), closeTo(0.55, 1e-9));
      expect(band.slope(100), lessThan(band.slope(10)));
      for (final raw in const [-180.0, -25.0, 12.5, 95.0, 400.0]) {
        final damped = band.transform(raw);
        expect(damped.abs(), lessThan(band.limit));
        expect(band.inverse(damped), closeTo(raw, 1e-6));
      }
      expect(band.clamp(50, 0, 100), 50);
      expect(band.clamp(-30, 0, 100), closeTo(band.transform(-30), 1e-9));
      expect(band.clamp(130, 0, 100), closeTo(100 + band.transform(30), 1e-9));

      const diag = Offset(60, 80);
      final radial = band.transformOffset(diag, radial: true);
      expect(radial.distance, closeTo(band.transform(100), 1e-9));
      expect(radial.dx / radial.dy, closeTo(60 / 80, 1e-9));

      final perAxis = band.transformOffset(diag);
      expect(perAxis.dx, closeTo(band.transform(60), 1e-9));
      expect(perAxis.dy, closeTo(band.transform(80), 1e-9));
    });
  });

  group('PrismStretchPhysics', () {
    test(
      'matches native dynamic size interpolation for press scale and springs',
      () {
        const p = PrismStretchPhysics.native;
        expect(p.pressScaleFor(const Size(44, 44)), closeTo(60 / 44, 1e-5));
        expect(p.pressScaleFor(const Size(56, 56)), closeTo(72 / 56, 1e-5));
        expect(p.pressScaleFor(const Size(80, 44)), closeTo(96 / 80, 1e-5));
        expect(p.pressScaleFor(const Size(140, 48)), closeTo(1.11133, 1e-4));
        expect(p.pressScaleFor(const Size(159, 44)), closeTo(175 / 159, 1e-5));
        expect(p.pressScaleFor(const Size(160, 160)), closeTo(164 / 160, 1e-5));
        expect(p.pressScaleFor(const Size(200, 100)), closeTo(1.05104, 1e-4));

        final smallTrack = p.trackingSpringFor(const Size(56, 56));
        final largeTrack = p.trackingSpringFor(const Size(200, 100));
        expect(smallTrack.response.inMilliseconds, 262);
        expect(largeTrack.response.inMilliseconds, 314);
        expect(smallTrack.bounce, closeTo(0.375, 1e-6));

        final smallRelease = p.releaseSpringFor(const Size(56, 56));
        final largeRelease = p.releaseSpringFor(const Size(200, 100));
        expect(smallRelease.response.inMilliseconds, 400);
        expect(smallRelease.bounce, closeTo(0.625, 1e-6));
        expect(largeRelease.response.inMilliseconds, 360);
        expect(largeRelease.bounce, closeTo(0.4, 1e-6));
      },
    );

    test('splits inside and outside strain at the touched element edge', () {
      const size = Size(274, 62);
      final p = PrismStretchPhysics(
        pressScale: 1,
        insideRate: 3.0e-5 * size.width,
        outsideRate: 1.13e-4 * size.width,
      );
      const origin = Offset(51, 31);
      for (final (pull, strainX, strainY) in [
        (const Offset(-30, 0), .0009, 0.0),
        (const Offset(-60, 0), .0025, 0.0),
        (const Offset(-100, 0), .0070, 0.0),
        (const Offset(0, -45), 0.0, .0025),
        (const Offset(0, -90), 0.0, .0076),
        (const Offset(0, -300), 0.0, .0315),
      ]) {
        final t = p.evaluate(size, pull, origin: origin);
        expect(
          t.scaleX - 1,
          closeTo(strainX - strainY, .0006),
          reason: '$pull',
        );
        expect(
          t.scaleY - 1,
          closeTo(strainY - strainX, .0006),
          reason: '$pull',
        );
        expect(t.offset.dx, closeTo(-strainX * 274, .15), reason: '$pull');
        expect(t.offset.dy, closeTo(-strainY * 62, .15), reason: '$pull');
      }
      final centred = p.evaluate(size, const Offset(-200, 0));
      final edge = p.evaluate(size, const Offset(-200, 0), origin: Offset.zero);
      expect(edge.scaleX, greaterThan(centred.scaleX));
    });

    test(
      'matches native held drag stretch, cross-axis conservation, and drift',
      () {
        const p = PrismStretchPhysics.native;

        final circle120 = p.evaluate(const Size(56, 56), const Offset(120, 0));
        final s0 = p.pressScaleFor(const Size(56, 56));
        expect((circle120.scaleX + circle120.scaleY) * 0.5, closeTo(s0, 1e-6));
        expect(
          (circle120.scaleX - circle120.scaleY) * 0.5,
          closeTo(0.035, 0.004),
        );
        expect(
          circle120.offset.dx,
          closeTo((circle120.scaleX - s0) * 56, 1e-6),
        );
        expect(circle120.offset.dy, 0);

        final diag = p.evaluate(const Size(56, 56), const Offset(90, 90));
        expect(diag.scaleX, closeTo(s0, 1e-6));
        expect(diag.scaleY, closeTo(s0, 1e-6));
        expect(diag.offset.dx, greaterThan(1));
        expect(diag.offset.dy, closeTo(diag.offset.dx, 1e-6));

        final extreme = p.evaluate(const Size(56, 56), const Offset(5000, 0));
        expect(extreme.scaleX - s0, lessThan(p.maxStretch));
        expect(extreme.scaleX - s0, greaterThan(p.maxStretch * 0.9));

        final capsuleX = p.evaluate(const Size(140, 48), const Offset(120, 0));
        expect(
          (capsuleX.scaleX - capsuleX.scaleY) * 0.5,
          closeTo(0.0082, 0.001),
        );
        expect(capsuleX.offset.dx, closeTo(1.15, 0.15));
      },
    );

    test('sheet preset lifts vertically with direct rubber-band tracking', () {
      const sheet = PrismStretchPhysics.sheet;
      expect(sheet.directTracking, isTrue);
      expect(sheet.crossAxisCompression, 0);
      final pulled = sheet.evaluate(
        const Size(390, 400),
        const Offset(80, -120),
        pressed: false,
      );
      expect(pulled.scaleX, 1);
      expect(pulled.scaleY, greaterThan(1));
      expect(pulled.scaleY, lessThanOrEqualTo(1 + sheet.maxStretch));
      expect(pulled.offset.dx, 0);
      expect(
        pulled.offset.dy,
        closeTo(PrismRubberBand.sheet.transform(-120), 1e-6),
      );
      expect(
        PrismStretchPhysics.none.evaluate(
          const Size(100, 100),
          const Offset(80, 80),
        ),
        PrismStretchTransform.identity,
      );
    });
  });

  group('PrismMotion.resolveStretch', () {
    test('an empty motion keeps the size-adaptive native physics', () {
      expect(const PrismMotion().resolveStretch(), PrismStretchPhysics.native);
    });

    test('press, release and press scale override the native physics', () {
      const press = PrismSpring(response: Duration(milliseconds: 200));
      const release = PrismSpring(bounce: .3);
      final physics = const PrismMotion(
        press: press,
        release: release,
        pressScale: 1.05,
      ).resolveStretch();
      const size = Size(56, 56);
      expect(physics.trackingSpringFor(size), press);
      expect(physics.releaseSpringFor(size), release);
      expect(physics.pressScaleFor(size), 1.05);
    });

    test('a press scale of one turns off drag stretch', () {
      final physics = const PrismMotion(pressScale: 1).resolveStretch();
      expect(
        physics.evaluate(const Size(80, 44), const Offset(60, 0)).scaleX,
        1,
      );
    });

    test('an explicit stretch wins over every other field', () {
      expect(
        const PrismMotion(
          pressScale: 1,
          stretch: PrismStretchPhysics.sheet,
        ).resolveStretch(),
        PrismStretchPhysics.sheet,
      );
    });
  });

  group('PrismStretch widget', () {
    testWidgets('reusable upward bottom sheet stretch anchors bottom edge', (
      tester,
    ) async {
      const sheetKey = ValueKey('bottom-sheet');
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: PrismStretch(
              physics: PrismStretchPhysics.sheet,
              alignment: Alignment.bottomCenter,
              allowDown: false,
              allowLeft: false,
              allowRight: false,
              child: SizedBox(
                key: sheetKey,
                width: 300,
                height: 240,
                child: ColoredBox(color: Color(0xFFFFFFFF)),
              ),
            ),
          ),
        ),
      );

      final restingRect = tester.getRect(find.byKey(sheetKey));
      final gesture = await tester.startGesture(restingRect.center);
      await gesture.moveBy(const Offset(0, -120));
      await tester.pump();

      final stretchedRect = tester.getRect(find.byKey(sheetKey));
      expect(stretchedRect.top, lessThan(restingRect.top - 20));
      expect(stretchedRect.width, closeTo(restingRect.width, 0.1));

      await gesture.up();
      await tester.pumpAndSettle();
      final settledRect = tester.getRect(find.byKey(sheetKey));
      expect(settledRect.top, closeTo(restingRect.top, 0.5));

      final downGesture = await tester.startGesture(restingRect.center);
      await downGesture.moveBy(const Offset(0, 120));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(sheetKey)).height,
        closeTo(restingRect.height, 0.1),
      );
      await downGesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('driven mode animates from external over-drag and settles', (
      tester,
    ) async {
      const cardKey = ValueKey('driven-card');
      final reported = <PrismStretchTransform>[];
      Widget build(Offset drag) => Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: PrismStretch.driven(
            drag: drag,
            alignment: Alignment.bottomCenter,
            onStretchChanged: reported.add,
            child: const SizedBox(key: cardKey, width: 200, height: 200),
          ),
        ),
      );
      await tester.pumpWidget(build(Offset.zero));
      final restTop = tester.getRect(find.byKey(cardKey)).top;

      await tester.pumpWidget(build(const Offset(0, -100)));
      await tester.pump();
      expect(tester.getRect(find.byKey(cardKey)).top, lessThan(restTop - 15));
      expect(reported, isNotEmpty);

      await tester.pumpWidget(build(Offset.zero));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(cardKey)).top, closeTo(restTop, 0.5));
    });

    testWidgets('driven mode applies the drag and press it mounts with', (
      tester,
    ) async {
      const cardKey = ValueKey('driven-card');
      Widget build({
        Offset drag = Offset.zero,
        bool pressed = false,
        PrismStretchPhysics physics = PrismStretchPhysics.sheet,
      }) => Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: PrismStretch.driven(
            key: UniqueKey(),
            drag: drag,
            pressed: pressed,
            physics: physics,
            alignment: Alignment.bottomCenter,
            child: const SizedBox(key: cardKey, width: 200, height: 200),
          ),
        ),
      );
      await tester.pumpWidget(build());
      final rest = tester.getRect(find.byKey(cardKey));

      await tester.pumpWidget(build(drag: const Offset(0, -100)));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(cardKey)).top, lessThan(rest.top - 5));

      await tester.pumpWidget(
        build(pressed: true, physics: PrismStretchPhysics.native),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(cardKey)).width,
        greaterThan(rest.width + 1),
      );
    });

    testWidgets(
      'interactive glass stretches along drag and compresses cross-axis',
      (tester) async {
        const faceKey = ValueKey('interactive-glass');
        await tester.pumpWidget(
          glassHarness(
            imageKey: GlobalKey(),
            child: PrismSurface(
              glass: PrismGlass.regular.interactive(),
              shape: PrismShape.circle,
              child: const SizedBox(key: faceKey, width: 56, height: 56),
            ),
          ),
        );

        final rest = tester.getRect(find.byKey(faceKey));
        final gesture = await tester.startGesture(rest.center);
        await tester.pumpAndSettle();
        final pressed = tester.getRect(find.byKey(faceKey));
        expect(pressed.width, closeTo(72, 0.2));
        expect(pressed.height, closeTo(72, 0.2));

        await gesture.moveBy(const Offset(120, 0));
        await tester.pumpAndSettle();
        final stretched = tester.getRect(find.byKey(faceKey));
        expect(stretched.width, greaterThan(pressed.width + 1));
        expect(stretched.height, lessThan(pressed.height - 1));
        expect(stretched.center.dx, greaterThan(rest.center.dx + 1));

        await gesture.up();
        await tester.pumpAndSettle();
        final released = tester.getRect(find.byKey(faceKey));
        expect(
          math.max((released.width - 56).abs(), (released.height - 56).abs()),
          lessThan(0.2),
        );
      },
    );

    testWidgets(
      'multi-group PrismToolbar wraps groups in PrismGroup(spacing: 12)',
      (tester) async {
        await tester.pumpWidget(
          glassHarness(
            imageKey: GlobalKey(),
            child: PrismToolbar(
              content: [
                PrismToolbarGroup(
                  items: [
                    PrismToolbarItem(
                      icon: const SizedBox(width: 20, height: 20),
                      label: 'Star',
                      onPressed: () {},
                    ),
                  ],
                ),
                PrismToolbarGroup(
                  items: [
                    PrismToolbarItem(
                      icon: const SizedBox(width: 20, height: 20),
                      label: 'Plus',
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        final group = tester.widget<PrismGroup>(
          find.descendant(
            of: find.byType(PrismToolbar),
            matching: find.byType(PrismGroup),
          ),
        );
        expect(group.spacing, 12);
      },
    );

    testWidgets(
      'PrismTabBar rubber-band stretches when pulled outside bounds',
      (tester) async {
        var selected = 0;
        await tester.pumpWidget(
          glassHarness(
            imageKey: GlobalKey(),
            child: PrismTabBar(
              selectedIndex: selected,
              onSelected: (index) => selected = index,
              tabs: const [
                PrismTab(icon: SizedBox(width: 20, height: 20), label: 'First'),
                PrismTab(
                  icon: SizedBox(width: 20, height: 20),
                  label: 'Second',
                ),
                PrismTab(icon: SizedBox(width: 20, height: 20), label: 'Third'),
              ],
            ),
          ),
        );

        final bar = find.byType(PrismTabBar);
        final restRect = tester.getRect(bar);
        final gesture = await tester.startGesture(
          Offset(restRect.left + 30, restRect.center.dy),
        );
        await gesture.moveBy(const Offset(-140, 0));
        await tester.pumpAndSettle();

        final feedback = tester.widget<PrismPressFeedback>(
          find
              .descendant(of: bar, matching: find.byType(PrismPressFeedback))
              .first,
        );
        expect(
          feedback.effectiveStretch.scaleX,
          greaterThan(feedback.effectiveStretch.scaleY),
        );
        expect(feedback.effectiveStretch.offset.dx, lessThan(0));

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );
  });
}
