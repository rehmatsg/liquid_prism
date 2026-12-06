import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/controls/control_material.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import '../support/rendering.dart';

const _face = ValueKey<String>('face');

Widget _host(Widget child, {double pixelRatio = 1}) => MediaQuery(
  data: MediaQueryData(reduceMotion: true, devicePixelRatio: pixelRatio),
  child: Directionality(
    textDirection: TextDirection.ltr,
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

void main() {
  testWidgets('Reduce Motion alone keeps a held switch thumb unlifted', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(PrismSwitch(value: false, onChanged: (_) {})),
    );
    final thumb = find.byType(ControlThumb);
    final held = await tester.startGesture(tester.getCenter(thumb));
    await tester.pumpAndSettle();
    expect(tester.getSize(thumb), const Size(37, 24));
    await held.up();
    await tester.pumpAndSettle();
  });

  testWidgets('Reduce Motion alone suppresses press scaling', (tester) async {
    await tester.pumpWidget(
      _host(
        PrismPressable(
          label: 'Favorite',
          onPressed: () {},
          child: const SizedBox(key: _face, width: 100, height: 100),
        ),
      ),
    );
    final held = await tester.startGesture(tester.getCenter(find.byKey(_face)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 100));
    expect(visibleWidth(tester, find.byKey(_face)), 100);
    await held.up();
    await tester.pumpAndSettle();
  });

  testWidgets('slider drag survives an unrelated MediaQuery change', (
    tester,
  ) async {
    var value = .5;
    final ends = <double>[];
    Widget slider(double pixelRatio) => _host(
      StatefulBuilder(
        builder: (context, setState) => PrismSlider(
          value: value,
          onChanged: (next) => setState(() => value = next),
          onChangeEnd: ends.add,
        ),
      ),
      pixelRatio: pixelRatio,
    );
    await tester.pumpWidget(slider(1));
    final start = tester.getCenter(
      find.descendant(
        of: find.byType(PrismSlider),
        matching: find.byType(RawPrismSurface),
      ),
    );
    final drag = await tester.startGesture(start);
    await drag.moveTo(start + const Offset(40, 0));
    await tester.pump();
    await tester.pumpWidget(slider(2));
    await drag.moveTo(start + const Offset(80, 0));
    await tester.pump();
    expect(value, closeTo(.5 + 80 / 263, .0001));
    expect(ends, isEmpty);
    await drag.up();
    await tester.pumpAndSettle();
    expect(ends, hasLength(1));
  });
}
