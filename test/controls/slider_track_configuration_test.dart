import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/control_lens.dart';
import 'package:liquid_prism/src/controls/control_material.dart';

import '../support/rendering.dart';
import '../support/view.dart';

Widget host(Widget child, {bool rtl = false}) => Directionality(
  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
  child: MediaQuery(
    data: const MediaQueryData(),
    child: PrismTheme(
      brightness: Brightness.dark,
      child: Center(
        child: SizedBox(
          width: 300,
          child: Align(heightFactor: 1, child: child),
        ),
      ),
    ),
  ),
);

double leading(double fraction) => 18.5 + 263 * fraction;

void main() {
  late double value;
  late StateSetter update;

  Future<void> pumpSlider(
    WidgetTester tester, {
    required double initial,
    double min = 0,
    double max = 100,
    int? divisions,
    double? neutralValue,
    double? enabledMin,
    double? enabledMax,
    List<PrismSliderTick>? ticks,
    bool snapsToTicks = false,
    Widget? minimumValueLabel,
    Widget? maximumValueLabel,
    PrismSliderStyle? style,
    bool rtl = false,
  }) async {
    value = initial;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return PrismSlider(
              label: 'Level',
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              neutralValue: neutralValue,
              enabledMin: enabledMin,
              enabledMax: enabledMax,
              ticks: ticks,
              snapsToTicks: snapsToTicks,
              minimumValueLabel: minimumValueLabel,
              maximumValueLabel: maximumValueLabel,
              style: style,
              onChanged: (next) => setState(() => value = next),
            );
          },
        ),
        rtl: rtl,
      ),
    );
    await tester.pumpAndSettle();
  }

  Offset thumbCenter(WidgetTester tester, double fraction, {bool rtl = false}) {
    final rect = tester.getRect(find.byType(PrismSlider));
    return Offset(
      rect.left + leading(rtl ? 1 - fraction : fraction),
      rect.center.dy,
    );
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    Focus.of(tester.element(find.byType(ControlThumb))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  SemanticsNode semantics(WidgetTester tester) =>
      tester.getSemantics(find.bySemanticsLabel('Level'));

  ({double start, double end}) fillSpan(WidgetTester tester, bool rtl) {
    final track = tester.getRect(find.byType(ControlTrack).first);
    final fill = tester.getRect(find.byType(ControlTrack).last);
    return rtl
        ? (start: track.right - fill.right, end: track.right - fill.left)
        : (start: fill.left - track.left, end: fill.right - track.left);
  }

  group('neutral value', () {
    for (final rtl in [false, true]) {
      testWidgets('fills from the neutral value toward the thumb, RTL=$rtl', (
        tester,
      ) async {
        await pumpSlider(
          tester,
          initial: .5,
          min: -1,
          max: 1,
          neutralValue: 0,
          rtl: rtl,
        );
        var span = fillSpan(tester, rtl);
        expect(span.start, closeTo(leading(.5), .001));
        expect(span.end, closeTo(leading(.75), .001));

        update(() => value = -.5);
        await tester.pumpAndSettle();
        span = fillSpan(tester, rtl);
        expect(span.start, closeTo(leading(.25), .001));
        expect(span.end, closeTo(leading(.5), .001));

        update(() => value = 0);
        await tester.pumpAndSettle();
        span = fillSpan(tester, rtl);
        expect(span.end - span.start, closeTo(0, .001));
      });

      testWidgets('keeps the endpoint blend at the true ends, RTL=$rtl', (
        tester,
      ) async {
        await pumpSlider(
          tester,
          initial: -1,
          min: -1,
          max: 1,
          neutralValue: 0,
          rtl: rtl,
        );
        var span = fillSpan(tester, rtl);
        expect(span.start, closeTo(0, .001));
        expect(span.end, closeTo(150, .001));

        update(() => value = 1);
        await tester.pumpAndSettle();
        span = fillSpan(tester, rtl);
        expect(span.start, closeTo(150, .001));
        expect(span.end, closeTo(300, .001));
      });
    }

    testWidgets('a neutral value at the maximum fills from the trailing end', (
      tester,
    ) async {
      await pumpSlider(tester, initial: 99.5, neutralValue: 100);
      final span = fillSpan(tester, false);
      expect(span.end, closeTo(300, .001));
      expect(span.start, closeTo(293.921, .001));
    });

    testWidgets('semantics report the value, not its distance from neutral', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSlider(tester, initial: .5, min: -1, max: 1, neutralValue: 0);
      expect(semantics(tester).value, '75%');
      handle.dispose();
    });
  });

  group('enabled range', () {
    for (final rtl in [false, true]) {
      testWidgets('drags stop at the enabled bounds, RTL=$rtl', (tester) async {
        await pumpSlider(
          tester,
          initial: 50,
          enabledMin: 20,
          enabledMax: 80,
          rtl: rtl,
        );
        final toMax = Offset(rtl ? -400 : 400, 0);
        final drag = await tester.startGesture(
          thumbCenter(tester, .5, rtl: rtl),
        );
        await drag.moveBy(toMax);
        await tester.pump();
        expect(value, 80);
        await drag.moveBy(-toMax * 2);
        await tester.pump();
        expect(value, 20);
        await drag.up();
        await tester.pumpAndSettle();
        expect(value, 20);
      });

      testWidgets('keys stay inside the enabled range, RTL=$rtl', (
        tester,
      ) async {
        await pumpSlider(
          tester,
          initial: 78,
          enabledMin: 20,
          enabledMax: 80,
          rtl: rtl,
        );
        await press(
          tester,
          rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight,
        );
        expect(value, 80);
        await press(tester, LogicalKeyboardKey.arrowUp);
        expect(value, 80);
        await press(tester, LogicalKeyboardKey.home);
        expect(value, 20);
        await press(tester, LogicalKeyboardKey.arrowDown);
        expect(value, 20);
        await press(tester, LogicalKeyboardKey.end);
        expect(value, 80);
      });
    }

    testWidgets('accessibility steps and previews clamp to the bounds', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSlider(tester, initial: 78, enabledMin: 20, enabledMax: 80);
      expect(semantics(tester).increasedValue, '80%');
      expect(semantics(tester).decreasedValue, '73%');
      tester.semantics.increase(find.semantics.byLabel('Level'));
      await tester.pumpAndSettle();
      expect(value, 80);
      expect(semantics(tester).increasedValue, '80%');

      update(() => value = 22);
      await tester.pumpAndSettle();
      expect(semantics(tester).decreasedValue, '20%');
      tester.semantics.decrease(find.semantics.byLabel('Level'));
      await tester.pumpAndSettle();
      expect(value, 20);
      handle.dispose();
    });

    testWidgets('divisions snap to the values inside the bounds', (
      tester,
    ) async {
      await pumpSlider(
        tester,
        initial: 50,
        divisions: 10,
        enabledMin: 25,
        enabledMax: 75,
      );
      await press(tester, LogicalKeyboardKey.home);
      expect(value, 30);
      await press(tester, LogicalKeyboardKey.end);
      expect(value, 70);
      await tester.tapAt(thumbCenter(tester, .02));
      await tester.pumpAndSettle();
      expect(value, 30);
    });

    testWidgets('an enabled range must reach a division or a snapping tick', (
      tester,
    ) async {
      await pumpSlider(
        tester,
        initial: 50,
        divisions: 10,
        enabledMin: 25,
        enabledMax: 29,
      );
      expect(tester.takeException(), isAssertionError);
      await pumpSlider(
        tester,
        initial: 50,
        ticks: const [PrismSliderTick(10), PrismSliderTick(90)],
        snapsToTicks: true,
        enabledMin: 20,
        enabledMax: 80,
      );
      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('a tap on the inert track moves the thumb to the bound', (
      tester,
    ) async {
      await pumpSlider(tester, initial: 50, enabledMin: 20, enabledMax: 80);
      await tester.tapAt(thumbCenter(tester, .97));
      await tester.pumpAndSettle();
      expect(value, 80);
    });

    testWidgets('the limit haptic plays at the enabled bound', (tester) async {
      final impacts = <Object?>[];
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            impacts.add(call.arguments);
          }
          return null;
        });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await pumpSlider(tester, initial: 50, enabledMin: 20, enabledMax: 80);
      final drag = await tester.startGesture(thumbCenter(tester, .5));
      await drag.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(impacts, isEmpty);
      await drag.moveBy(const Offset(400, 0));
      await tester.pump();
      expect(value, 80);
      expect(impacts, ['HapticFeedbackType.lightImpact']);
      await drag.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(impacts, hasLength(1));
      await drag.up();
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.home);
      expect(value, 20);
      expect(impacts, hasLength(2));
    }, variant: iOS);

    for (final rtl in [false, true]) {
      testWidgets('dims the inert track and ticks, RTL=$rtl', (tester) async {
        final imageKey = GlobalKey();
        await tester.pumpWidget(
          glassHarness(
            imageKey: imageKey,
            child: Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: PrismSlider(
                value: 20,
                max: 100,
                enabledMin: 20,
                enabledMax: 80,
                ticks: const [PrismSliderTick(0), PrismSliderTick(50)],
                onChanged: (_) {},
                style: const PrismSliderStyle(
                  inactiveColor: Color(0xFFFFFFFF),
                  tickColor: Color(0xFFFFFFFF),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        double x(double leadingX) => rtl ? 240 - leadingX : leadingX;
        final pixels = await pixelsAt(tester, imageKey, [
          Offset(x(150), 80),
          Offset(x(225), 80),
          Offset(x(120), 88),
          Offset(x(18.5), 88),
        ]);
        expect(pixels[0].take(3), [255, 255, 255]);
        for (final channel in pixels[1].take(3)) {
          expect(channel, closeTo(179, 2));
        }
        expect(pixels[2].take(3), [255, 255, 255]);
        for (final channel in pixels[3].take(3)) {
          expect(channel, closeTo(179, 2));
        }
      });
    }
  });

  group('custom ticks', () {
    for (final rtl in [false, true]) {
      testWidgets('draws a tick at each value, RTL=$rtl', (tester) async {
        await pumpSlider(
          tester,
          initial: 0,
          divisions: 10,
          ticks: const [PrismSliderTick(25), PrismSliderTick(90)],
          rtl: rtl,
        );
        double x(double fraction) => leading(rtl ? 1 - fraction : fraction);
        expect(
          tester.renderObject(find.byType(PrismSlider)),
          paints
            ..circle(x: x(.25), y: 1.5, radius: 1.5)
            ..circle(x: x(.9), y: 1.5, radius: 1.5),
        );
        expect(
          tester.renderObject(find.byType(PrismSlider)),
          paintsExactlyCountTimes(#drawCircle, 2),
        );
      });
    }

    testWidgets('showTicks false hides explicit ticks', (tester) async {
      await pumpSlider(
        tester,
        initial: 0,
        ticks: const [PrismSliderTick(50)],
        style: const PrismSliderStyle(showTicks: false),
      );
      expect(
        tester.renderObject(find.byType(PrismSlider)),
        paintsExactlyCountTimes(#drawCircle, 0),
      );
    });

    testWidgets('ticks without snapping leave input continuous', (
      tester,
    ) async {
      await pumpSlider(
        tester,
        initial: 0,
        ticks: const [PrismSliderTick(50), PrismSliderTick(100)],
      );
      final drag = await tester.startGesture(thumbCenter(tester, 0));
      await drag.moveBy(const Offset(263 * .3, 0));
      await tester.pump();
      expect(value, closeTo(30, .001));
      await drag.up();
      await tester.pumpAndSettle();
    });

    for (final rtl in [false, true]) {
      testWidgets('snapping drags to the nearest tick, RTL=$rtl', (
        tester,
      ) async {
        await pumpSlider(
          tester,
          initial: 0,
          ticks: const [
            PrismSliderTick(0),
            PrismSliderTick(40),
            PrismSliderTick(100),
          ],
          snapsToTicks: true,
          rtl: rtl,
        );
        final drag = await tester.startGesture(
          thumbCenter(tester, 0, rtl: rtl),
        );
        await drag.moveBy(Offset(263 * .3 * (rtl ? -1 : 1), 0));
        await tester.pump();
        expect(value, 40);
        await drag.moveBy(Offset(263 * .45 * (rtl ? -1 : 1), 0));
        await tester.pump();
        expect(value, 100);
        await drag.up();
        await tester.pumpAndSettle();
        expect(value, 100);
      });
    }

    testWidgets('snapping keys and accessibility step from tick to tick', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSlider(
        tester,
        initial: 10,
        divisions: 100,
        ticks: const [
          PrismSliderTick(80),
          PrismSliderTick(10),
          PrismSliderTick(40),
          PrismSliderTick(100),
        ],
        enabledMax: 90,
        snapsToTicks: true,
      );
      expect(semantics(tester).increasedValue, '40%');
      expect(semantics(tester).decreasedValue, '10%');
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(value, 40);
      tester.semantics.increase(find.semantics.byLabel('Level'));
      await tester.pumpAndSettle();
      expect(value, 80);
      expect(semantics(tester).increasedValue, '80%');
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(value, 80);
      await press(tester, LogicalKeyboardKey.home);
      expect(value, 10);
      await press(tester, LogicalKeyboardKey.end);
      expect(value, 80);
      await tester.tapAt(thumbCenter(tester, .55));
      await tester.pumpAndSettle();
      expect(value, 40);
      handle.dispose();
    });
  });

  group('value labels', () {
    const minimum = SizedBox(key: ValueKey('min'), width: 20, height: 20);
    const maximum = SizedBox(key: ValueKey('max'), width: 30, height: 30);

    for (final rtl in [false, true]) {
      testWidgets('sit beside a shortened track, RTL=$rtl', (tester) async {
        await pumpSlider(
          tester,
          initial: 0,
          minimumValueLabel: minimum,
          maximumValueLabel: maximum,
          rtl: rtl,
        );
        final slider = tester.getRect(find.byType(PrismSlider));
        final min = tester.getRect(find.byKey(const ValueKey('min')));
        final max = tester.getRect(find.byKey(const ValueKey('max')));
        final track = tester.getRect(find.byType(ControlTrack).first);
        expect(slider.width, 300);
        expect(slider.height, 44);
        expect(track.width, 300 - 20 - 30 - 2 * 12);
        expect(min.center.dy, slider.center.dy);
        expect(max.center.dy, slider.center.dy);
        if (rtl) {
          expect(min.right, slider.right);
          expect(track.right, min.left - 12);
          expect(max.left, slider.left);
          expect(track.left, max.right + 12);
        } else {
          expect(min.left, slider.left);
          expect(track.left, min.right + 12);
          expect(max.right, slider.right);
          expect(track.right, max.left - 12);
        }
      });
    }

    testWidgets('valueLabelSpacing scales with the slider', (tester) async {
      await pumpSlider(
        tester,
        initial: 0,
        minimumValueLabel: minimum,
        style: const PrismSliderStyle(valueLabelSpacing: 4, scale: 2),
      );
      final min = tester.getRect(find.byKey(const ValueKey('min')));
      final track = tester.getRect(find.byType(ControlTrack).first);
      expect(track.left, min.right + 8);
    });

    testWidgets('labels are decorative, inert and dim with the slider', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSlider(
        tester,
        initial: 50,
        minimumValueLabel: const Text('Quiet'),
        maximumValueLabel: const Text('Loud'),
      );
      expect(find.bySemanticsLabel('Quiet'), findsNothing);
      expect(semantics(tester).value, '50%');
      await tester.tap(find.text('Loud'));
      await tester.pumpAndSettle();
      expect(value, 50);
      expect(
        tester.widget<DefaultTextStyle>(
          find
              .ancestor(
                of: find.text('Loud'),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        ),
        isA<DefaultTextStyle>().having(
          (style) => style.style.color,
          'color',
          const Color(0xFFFFFFFF),
        ),
      );
      await tester.pumpWidget(
        host(
          const PrismSlider(
            value: .5,
            onChanged: null,
            minimumValueLabel: Text('Quiet'),
          ),
        ),
      );
      expect(
        find.ancestor(
          of: find.text('Quiet'),
          matching: find.byWidgetPredicate((widget) => widget is ColorFiltered),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('without the new options', () {
    testWidgets('a stepped value between steps previews where a step lands', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSlider(tester, initial: 55, divisions: 10);
      expect(semantics(tester).increasedValue, '70%');
      expect(semantics(tester).decreasedValue, '50%');
      tester.semantics.increase(find.semantics.byLabel('Level'));
      await tester.pumpAndSettle();
      expect(value, 70);
      handle.dispose();
    });

    String paintLog(WidgetTester tester) {
      final canvas = TestRecordingCanvas();
      tester
          .renderObject(find.byType(PrismSlider))
          .paint(TestRecordingPaintingContext(canvas), Offset.zero);
      return canvas.invocations.join('\n');
    }

    for (final rtl in [false, true]) {
      for (final initial in [0.0, .5, 30.0, 99.5, 100.0]) {
        testWidgets('explicit defaults paint exactly as before, '
            'RTL=$rtl, value $initial', (tester) async {
          const style = PrismSliderStyle(showTicks: true);
          await pumpSlider(
            tester,
            initial: initial,
            divisions: 200,
            style: style,
            rtl: rtl,
          );
          final plain = paintLog(tester);
          await pumpSlider(
            tester,
            initial: initial,
            divisions: 200,
            neutralValue: 0,
            enabledMin: 0,
            enabledMax: 100,
            style: style,
            rtl: rtl,
          );
          expect(paintLog(tester), plain);
          expect(find.byType(ControlTrack), findsNWidgets(2));
          final span = fillSpan(tester, rtl);
          expect(span.start, 0);
        });
      }
    }
  });
}
