import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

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
  test('a large capsule still moves in a narrow window', () {
    final studio = StudioModel()
      ..shape = LensShape.capsule
      ..size = StudioModel.maxSize;
    addTearDown(studio.dispose);
    const window = Size(320, 640);
    expect(studio.lensSizeIn(window), const Size(320, 160));
    studio.moveTo(const Offset(280, 480), window);
    expect(studio.center, const Offset(.5, .75));
  });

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
    final toggle = find.byKey(ControlPanel.toggleKey);
    final anchor = tester.getCenter(toggle);
    expect(find.byKey(const ValueKey('studio-size')), findsNothing);

    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    final reset = find.byKey(const ValueKey('studio-reset'));
    final preset = find.byKey(const ValueKey('studio-preset-Frosted'));
    for (final button in [reset, preset]) {
      expect(PrismPresence.of(tester.element(button)), inExclusiveRange(0, 1));
      final layers = find.ancestor(of: button, matching: find.byType(Opacity));
      expect(
        tester.widgetList<Opacity>(layers).where((layer) => layer.opacity < 1),
        isEmpty,
      );
    }
    await settle(tester);
    expect(tester.getSize(_panel).height, greaterThan(collapsed * 3));
    expect(tester.getCenter(toggle), anchor);
    expect(find.byKey(const ValueKey('studio-size')), findsOneWidget);

    await tester.tap(find.byKey(ControlPanel.toggleKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    final fade = find.ancestor(
      of: find.text('Lens Settings'),
      matching: find.byType(Opacity),
    );
    expect(tester.widget<Opacity>(fade.first).opacity, inExclusiveRange(0, 1));
    await settle(tester);
    expect(tester.getSize(_panel).height, closeTo(collapsed, 1));
    expect(tester.getCenter(toggle), anchor);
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

  testWidgets('motion replays and merge follows a drag', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Studio');
    await tester.tap(find.text('Motion'));
    await settle(tester);
    final trigger = find.byKey(const ValueKey('studio-motion-toggle'));
    expect(find.bySemanticsLabel('Droplet'), findsNothing);
    await tester.tap(trigger);
    await settle(tester);
    expect(find.bySemanticsLabel('Droplet'), findsOneWidget);
    await tester.tap(trigger);
    await settle(tester);
    expect(find.bySemanticsLabel('Droplet'), findsNothing);

    await tester.tap(find.text('Merge'));
    await settle(tester);
    final lens = find.byKey(const ValueKey('studio-merge-lens'));
    final start = tester.getCenter(lens);
    await tester.drag(lens, const Offset(-90, 0));
    await settle(tester);
    expect(tester.getCenter(lens).dx, lessThan(start.dx - 50));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the expanded Studio dock stays off either fold axis', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(951, 669));
    for (final fold in [
      const Rect.fromLTWH(455.5, 0, 40, 669),
      const Rect.fromLTWH(0, 314.5, 951, 40),
    ]) {
      tester.view.displayFeatures = [
        DisplayFeature(
          bounds: fold,
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      await openTab(tester, 'Studio');
      await tester.tap(find.byKey(ControlPanel.toggleKey));
      await settle(tester);
      expect(tester.getRect(_panel).overlaps(fold), isFalse);
      final selector = find.byType(PrismSegmentedControl<StudioMode>);
      expect(tester.getRect(selector).overlaps(fold), isFalse);
      await tester.tap(find.byKey(ControlPanel.toggleKey));
      await settle(tester);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the Studio switcher holds its place beside the rail', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(951, 669),
      padding: const EdgeInsets.only(right: 84, bottom: 34),
    );
    await openTab(tester, 'Studio');
    await tester.tap(find.byKey(ControlPanel.toggleKey));
    await settle(tester);
    final selector = find.byType(PrismSegmentedControl<StudioMode>);
    final titleFrame = tester.getRect(selector);
    final panel = tester.getRect(_panel);
    expect(titleFrame.center.dx, (951 - 84) / 2);
    expect(panel.center.dx, titleFrame.center.dx);
    expect(tester.getCenter(_lens).dx, titleFrame.center.dx);

    final settings = find.byKey(const PageStorageKey('studio-lens-settings'));
    await tester.dragFrom(
      tester.getTopLeft(settings) + const Offset(8, 150),
      const Offset(0, -130),
    );
    await settle(tester);
    final scroll = find.descendant(
      of: settings,
      matching: find.byType(Scrollable),
    );
    expect(
      tester.state<ScrollableState>(scroll.first).position.pixels,
      greaterThan(0),
    );
    expect(tester.getRect(selector), titleFrame);

    for (final label in ['Motion', 'Merge', 'Lens']) {
      await tester.tap(
        find.descendant(of: selector, matching: find.text(label)),
      );
      await settle(tester);
      expect(tester.getRect(selector), titleFrame);
    }
    expect(tester.takeException(), isNull);
  });
}
