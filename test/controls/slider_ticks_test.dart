import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../support/rendering.dart';

void main() {
  const tickRow = 88.0;
  const thumbFill = [255, 255, 255, 255];
  const backgroundFill = [102, 102, 102, 255];
  final ticks = [for (var i = 0; i < 5; i++) 18.5 + 50.75 * i];

  Future<List<List<int>>> pumpAndSample(
    WidgetTester tester, {
    double value = 0,
    int? divisions = 4,
    Brightness brightness = Brightness.light,
    TextDirection direction = TextDirection.ltr,
    PrismSliderStyle? style = const PrismSliderStyle(showTicks: true),
    PrismSliderStyle? theme,
    List<Offset>? points,
  }) async {
    final imageKey = GlobalKey();
    await tester.pumpWidget(
      glassHarness(
        imageKey: imageKey,
        child: PrismTheme(
          brightness: brightness,
          data: PrismThemeData(slider: theme),
          child: Directionality(
            textDirection: direction,
            child: PrismSlider(
              value: value,
              divisions: divisions,
              onChanged: (_) {},
              style: style,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return await pixelsAt(tester, imageKey, [
      ...?points,
      if (points == null)
        for (final x in ticks) Offset(x, tickRow),
    ]);
  }

  void expectRgb(List<int> actual, List<int> expected) {
    for (var i = 0; i < 3; i++) {
      expect(actual[i], closeTo(expected[i], 1), reason: '$actual');
    }
  }

  for (final (brightness, rgb) in [
    (Brightness.light, [198, 198, 200]),
    (Brightness.dark, [56, 56, 58]),
  ]) {
    testWidgets('draws one opaque separator tick per value under the thumb, '
        '${brightness.name}', (tester) async {
      final pixels = await pumpAndSample(
        tester,
        value: .5,
        brightness: brightness,
      );
      expectRgb(pixels[0], rgb);
      expectRgb(pixels[1], rgb);
      expectRgb(pixels[2], thumbFill);
      expectRgb(pixels[3], rgb);
      expectRgb(pixels[4], rgb);
    });
  }

  testWidgets('places the tick row 8.5 points below the track centre', (
    tester,
  ) async {
    final pixels = await pumpAndSample(
      tester,
      value: 1,
      points: [
        Offset(ticks[1], tickRow - 3),
        Offset(ticks[1], tickRow),
        Offset(ticks[1], tickRow + 3),
        Offset(ticks[1] + 25, tickRow),
      ],
    );
    expectRgb(pixels[0], backgroundFill);
    expectRgb(pixels[1], [198, 198, 200]);
    expectRgb(pixels[2], backgroundFill);
    expectRgb(pixels[3], backgroundFill);
  });

  for (final direction in TextDirection.values) {
    testWidgets('spans the thumb centre travel, ${direction.name}', (
      tester,
    ) async {
      final pixels = await pumpAndSample(
        tester,
        value: .25,
        direction: direction,
      );
      final covered = direction == TextDirection.ltr ? 1 : 3;
      for (var i = 0; i < ticks.length; i++) {
        expectRgb(pixels[i], i == covered ? thumbFill : [198, 198, 200]);
      }
    });
  }

  testWidgets('ticks are off by default, also for stepped sliders', (
    tester,
  ) async {
    final pixels = await pumpAndSample(tester, value: 1, style: null);
    for (final pixel in pixels.take(4)) {
      expectRgb(pixel, backgroundFill);
    }
  });

  testWidgets('a continuous slider draws no ticks', (tester) async {
    final pixels = await pumpAndSample(tester, value: 1, divisions: null);
    for (final pixel in pixels.take(4)) {
      expectRgb(pixel, backgroundFill);
    }
  });

  testWidgets('the theme turns ticks on and the local style turns them off', (
    tester,
  ) async {
    const theme = PrismSliderStyle(showTicks: true);
    var pixels = await pumpAndSample(
      tester,
      value: 1,
      style: null,
      theme: theme,
    );
    expectRgb(pixels[0], [198, 198, 200]);
    pixels = await pumpAndSample(
      tester,
      value: 1,
      style: const PrismSliderStyle(showTicks: false),
      theme: theme,
    );
    expectRgb(pixels[0], backgroundFill);
  });

  testWidgets('tickColor overrides the separator color', (tester) async {
    final pixels = await pumpAndSample(
      tester,
      value: 1,
      style: const PrismSliderStyle(
        showTicks: true,
        tickColor: Color(0xFFFF0000),
      ),
    );
    expectRgb(pixels[0], [255, 0, 0]);
  });

  testWidgets('draws every tick of a dense slider', (tester) async {
    await pumpAndSample(tester, divisions: 100);
    expect(
      tester.renderObject(find.byType(PrismSlider)),
      paintsExactlyCountTimes(#drawCircle, 101),
    );
  });

  testWidgets('ticks leave the layout and hit height unchanged', (
    tester,
  ) async {
    await pumpAndSample(tester, style: null);
    final plain = tester.getSize(find.byType(PrismSlider));
    await pumpAndSample(tester);
    expect(tester.getSize(find.byType(PrismSlider)), plain);
    expect(plain.height, 44);
    final row = tester.getRect(
      find.descendant(
        of: find.byType(PrismSlider),
        matching: find.byWidgetPredicate(
          (widget) => widget is CustomPaint && widget.painter != null,
        ),
      ),
    );
    final slider = tester.getRect(find.byType(PrismSlider));
    expect(row.bottom, lessThanOrEqualTo(slider.bottom));
    expect(row.center.dy - slider.center.dy, 8.5);
    expect(row.left, slider.left);
    expect(row.width, slider.width);
    expect(row.height, 3);
  });
}
