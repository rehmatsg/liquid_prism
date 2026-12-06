import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

void main() {
  const white = Color(0xFFFFFFFF);
  const ring = Color(0xFFB3B3B3);

  Future<RenderObject> pumpSwitch(
    WidgetTester tester, {
    required bool labels,
    bool value = false,
    TextDirection direction = TextDirection.ltr,
    Brightness brightness = Brightness.light,
    PrismSwitchStyle? style,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(onOffSwitchLabels: labels),
        child: Directionality(
          textDirection: direction,
          child: PrismTheme(
            brightness: brightness,
            child: Center(
              child: PrismSwitch(value: value, onChanged: (_) {}, style: style),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.renderObject(find.byType(PrismSwitch));
  }

  PaintPattern glyphs({double scale = 1, bool rtl = false}) {
    final width = 63 * scale;
    final on = 14.5 * scale;
    final off = width - 15.2 * scale;
    return paints
      ..rect()
      ..rect(
        rect: Rect.fromCenter(
          center: Offset(rtl ? width - on : on, 14 * scale),
          width: scale,
          height: 10 * scale,
        ),
        color: white,
      )
      ..circle(
        x: rtl ? width - off : off,
        y: 14 * scale,
        radius: 4.5 * scale,
        strokeWidth: scale,
        style: PaintingStyle.stroke,
        color: ring,
      );
  }

  testWidgets('draws no glyphs while the system setting is off', (
    tester,
  ) async {
    final control = await pumpSwitch(tester, labels: false);
    expect(control, paintsExactlyCountTimes(#drawCircle, 0));
  });

  for (final brightness in Brightness.values) {
    for (final value in [false, true]) {
      testWidgets('paints the native bar and ring beneath the thumb, '
          '${brightness.name}, value $value', (tester) async {
        final control = await pumpSwitch(
          tester,
          labels: true,
          value: value,
          brightness: brightness,
        );
        expect(
          control,
          glyphs()..rect(
            rect: Rect.fromLTWH(value ? 24 : 2, 10, 37, 24),
            color: white,
          ),
        );
      });
    }
  }

  testWidgets('mirrors the glyphs in right-to-left layouts', (tester) async {
    final control = await pumpSwitch(
      tester,
      labels: true,
      direction: TextDirection.rtl,
    );
    expect(control, glyphs(rtl: true));
  });

  testWidgets('scales the glyphs with the switch', (tester) async {
    final control = await pumpSwitch(
      tester,
      labels: true,
      style: const PrismSwitchStyle(scale: 1.5),
    );
    expect(control, glyphs(scale: 1.5));
  });
}
