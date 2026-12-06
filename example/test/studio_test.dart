import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/studio/control_panel.dart';
import 'package:liquid_prism_example/features/studio/lens_canvas.dart';
import 'package:liquid_prism_example/features/studio/studio_model.dart';

import 'support.dart';

Finder get _canvas => find.byKey(LensCanvas.canvasKey);
Finder get _lens => find.byKey(LensCanvas.lensKey);
Finder get _panel => find.byKey(ControlPanel.panelKey);

PrismOptics _optics(WidgetTester tester) =>
    tester.widget<PrismSurface>(_lens).optics!;

void main() {
  testWidgets('the canvas fills the body and the collapsed panel is small', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Studio');
    final canvas = tester.getRect(_canvas);
    expect(canvas.height, greaterThanOrEqualTo(phone.height * .85));
    expect(canvas.width, phone.width);
    final panel = tester.getRect(_panel);
    final play = canvas.height - panel.height;
    expect(play / canvas.height, greaterThanOrEqualTo(.85));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the lens can be dragged into all four corners', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Studio');
    final canvas = tester.getRect(_canvas);
    for (final corner in [
      const Offset(-800, -1000),
      const Offset(800, -1000),
      const Offset(800, 1000),
      const Offset(-800, 1000),
    ]) {
      final gesture = await tester.startGesture(canvas.center);
      for (var i = 0; i < 40; i++) {
        await gesture.moveBy(corner / 40);
        await tester.pump();
      }
      await gesture.up();
      await settle(tester);
      final lens = tester.getRect(_lens);
      expect(
        corner.dx < 0 ? lens.left : canvas.right - lens.right,
        closeTo(0, 1),
        reason: '$corner',
      );
      expect(
        corner.dy < 0 ? lens.top : canvas.bottom - lens.bottom,
        closeTo(0, 1),
        reason: '$corner',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the panel expands to every setting and collapses again', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Studio');
    final collapsed = tester.getSize(_panel).height;
    expect(find.byKey(const ValueKey('studio-size')), findsNothing);

    await tester.tap(find.byKey(ControlPanel.toggleKey));
    await settle(tester);
    expect(tester.getSize(_panel).height, greaterThan(collapsed * 3));
    expect(find.byKey(const ValueKey('studio-size')), findsOneWidget);

    await tester.tap(find.byKey(ControlPanel.toggleKey));
    await settle(tester);
    expect(tester.getSize(_panel).height, closeTo(collapsed, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the controls change the lens and reset restores it', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Studio');
    final start = tester.getSize(_lens);
    final optics = _optics(tester);

    await tester.tap(find.byKey(const ValueKey('studio-wallpaper-3')));
    await settle(tester);
    expect(
      tester
          .widget<Image>(
            find.descendant(of: _canvas, matching: find.byType(Image)).first,
          )
          .image,
      wallpapers[3].image,
    );

    await tester.tap(find.byKey(ControlPanel.toggleKey));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('studio-preset-Frosted')));
    await settle(tester);
    expect(_optics(tester).frost, PrismOptics.frosted.frost);

    final size = find.descendant(
      of: find.byKey(const ValueKey('studio-size')),
      matching: find.byType(PrismSlider),
    );
    await tester.drag(size, const Offset(120, 0));
    await settle(tester);
    expect(tester.getSize(_lens).height, greaterThan(start.height));

    await tester.tap(find.byKey(const ValueKey('studio-reset')));
    await settle(tester);
    expect(tester.getSize(_lens), start);
    expect(_optics(tester), optics);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap brings the lens to that point', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Studio');
    await tester.tapAt(const Offset(120, 520));
    await settle(tester);
    expect(
      (tester.getCenter(_lens) - const Offset(120, 520)).distance,
      lessThan(.5),
    );
  });

  testWidgets('pinching the lens resizes it', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Studio');
    final center = tester.getCenter(_lens);
    final start = tester.getSize(_lens).width;
    final a = await tester.startGesture(center - const Offset(20, 0));
    final b = await tester.startGesture(center + const Offset(20, 0));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await a.moveBy(const Offset(-6, 0));
      await b.moveBy(const Offset(6, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await settle(tester);
    expect(tester.getSize(_lens).width, greaterThan(start));
    expect(tester.getSize(_lens).width, lessThanOrEqualTo(StudioModel.maxSize));
  });

  testWidgets('a wide window puts the panel beside the canvas', (tester) async {
    await pumpApp(tester, size: const Size(1180, 820));
    await openTab(tester, 'Studio');
    await tester.tap(find.byKey(ControlPanel.toggleKey));
    await settle(tester);
    final canvas = tester.getRect(_canvas);
    final panel = tester.getRect(_panel);
    expect(canvas.width, greaterThan(1000));
    expect(panel.right, lessThanOrEqualTo(canvas.right));
    expect(panel.width, lessThan(400));
    expect(tester.takeException(), isNull);
  });
}
