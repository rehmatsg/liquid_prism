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
  EdgeInsets padding = const EdgeInsets.only(top: 62, bottom: 34),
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
