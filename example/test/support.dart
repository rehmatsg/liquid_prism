import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/app/shell.dart';
import 'package:liquid_prism_example/app/showcase_app.dart';
import 'package:liquid_prism_example/features/chats/chats_store.dart';

/// A fixed moment, so list timestamps are deterministic.
final testNow = DateTime(2026, 12, 5, 9, 41);

/// An iPhone-sized window: 402 × 874 points.
const phone = Size(402, 874);

/// The padding of [phone]: its Dynamic Island and home indicator.
const phonePadding = EdgeInsets.only(top: 62, bottom: 34);

/// An unfolded iPhone Duo window.
const duo = Size(951, 669);

/// A shut iPhone Duo window.
const shutDuo = Size(466, 678);

/// The padding of both Duo windows: the sensor rail and home indicator.
const duoPadding = EdgeInsets.only(right: 84, bottom: 34);

/// The hinge running down the middle of [duo].
const duoHinge = Rect.fromLTWH(455.5, 0, 40, 669);

/// A half-open fold covering [bounds].
DisplayFeature halfOpen(Rect bounds) => DisplayFeature(
  bounds: bounds,
  type: DisplayFeatureType.fold,
  state: DisplayFeatureState.postureHalfOpened,
);

/// Lays the test window out at [size] points.
void useWindow(WidgetTester tester, Size size, {EdgeInsets padding = .zero}) {
  final inset = FakeViewPadding(
    left: padding.left,
    top: padding.top,
    right: padding.right,
    bottom: padding.bottom,
  );
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = inset
    ..viewPadding = inset;
  addTearDown(tester.view.reset);
}

/// Pumps the app on a phone-sized window and returns its stores.
Future<({AppSettings settings, ChatsStore chats})> pumpApp(
  WidgetTester tester, {
  Size size = phone,
  EdgeInsets padding = phonePadding,
  Appearance appearance = Appearance.light,
}) async {
  useWindow(tester, size, padding: padding);
  final settings = AppSettings()..appearance = appearance;
  final chats = ChatsStore(clock: () => testNow);
  addTearDown(settings.dispose);
  addTearDown(chats.dispose);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    await tester.pumpWidget(const SizedBox());
  });
  await tester.pumpWidget(ShowcaseApp(settings: settings, chats: chats));
  await settle(tester);
  return (settings: settings, chats: chats);
}

/// Lets springs and timers run out without waiting on real time.
Future<void> settle(WidgetTester tester) async {
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 20),
  );
}

/// Selects the top-level tab with [label].
Future<void> openTab(WidgetTester tester, String label) async {
  final inBar = find.descendant(
    of: find.byKey(Shell.tabBarKey),
    matching: find.bySemanticsLabel(label),
  );
  await tester.tap(
    inBar.evaluate().isEmpty ? find.bySemanticsLabel(label).first : inBar,
  );
  await settle(tester);
}

/// Scrolls [finder] into view, taps it and settles.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

/// Taps the [PrismButton] or toolbar item labelled [label].
Finder buttonLabelled(String label) => find.byWidgetPredicate(
  (widget) =>
      (widget is PrismButton && widget.label == label) ||
      (widget is Semantics && widget.properties.label == label),
);

/// The switch in the form row labelled [label].
Finder switchLabelled(String label) => find.descendant(
  of: find.widgetWithText(PrismFormRow, label),
  matching: find.byType(PrismSwitch),
);

/// The brightness Prism resolves at [finder].
Brightness brightnessAt(WidgetTester tester, Finder finder) =>
    PrismTheme.brightnessOf(tester.element(finder));
