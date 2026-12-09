import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/catalogue_tab.dart';
import 'package:liquid_prism_example/features/components/demo_page.dart';

import 'support.dart';

Future<void> _visit(WidgetTester tester, ComponentEntry entry) async {
  final row = find.byKey(ValueKey('catalogue-${entry.id}'));
  await tester.scrollUntilVisible(
    row,
    300,
    scrollable: find
        .descendant(
          of: find.byType(CatalogueList),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await Scrollable.ensureVisible(tester.element(row), alignment: .5);
  await settle(tester);
  await tester.tap(row);
  await settle(tester);
  expect(find.byKey(DemoPage.previewKey), findsOneWidget, reason: entry.id);
  final page = find
      .descendant(of: find.byType(DemoPage), matching: find.byType(Scrollable))
      .first;
  for (var i = 0; i < 12; i++) {
    await tester.drag(page, const Offset(0, -500));
    await settle(tester);
  }
  final error = tester.takeException();
  if (error is FlutterError) debugPrint(error.toStringDeep());
  expect(error, isNull, reason: entry.id);
  await tester.tap(find.byType(PrismBackButton).last);
  await settle(tester);
}

void main() {
  test('every catalogue entry is unique and searchable', () {
    expect(
      catalogue.map((entry) => entry.id).toSet(),
      hasLength(catalogue.length),
    );
    for (final entry in catalogue) {
      expect(searchCatalogue(entry.title).first, entry);
      expect(searchCatalogue(entry.symbols.first), contains(entry));
    }
  });

  for (final appearance in [Appearance.light, Appearance.dark]) {
    testWidgets('every component page builds in ${appearance.name}', (
      tester,
    ) async {
      await pumpApp(tester, appearance: appearance);
      await openTab(tester, 'Components');
      for (final entry in catalogue) {
        await _visit(tester, entry);
      }
    });
  }

  testWidgets('every component page fits a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, size: const Size(320, 640));
    await openTab(tester, 'Components');
    for (final entry in catalogue) {
      await _visit(tester, entry);
    }
  });

  testWidgets('previews lay out as standalone windows on a split Duo', (
    tester,
  ) async {
    tester.view.displayFeatures = const [
      DisplayFeature(
        bounds: Rect.fromLTWH(455.5, 0, 40, 669),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ];
    await pumpApp(
      tester,
      size: const Size(951, 669),
      padding: const EdgeInsets.only(right: 84, bottom: 34),
    );
    await openTab(tester, 'Components');
    for (final id in ['pages', 'sidebar', 'refresh']) {
      await tapVisible(tester, find.byKey(ValueKey('catalogue-$id')));
      final page = find
          .descendant(
            of: find.byKey(ValueKey('$id-preview')),
            matching: find.byType(Scrollable),
          )
          .first;
      final context = tester.element(page);
      expect(
        PrismScaffold.placementOf(context),
        PrismChromePlacement.bottom,
        reason: id,
      );
      expect(PrismScaffold.contentInsetsOf(context).horizontal, 0, reason: id);
      expect(MediaQuery.displayFeaturesOf(context), isEmpty, reason: id);
      await tester.tap(find.byType(PrismBackButton).last);
      await settle(tester);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the catalogue filters by name and API', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Components');
    final field = find.descendant(
      of: find.byKey(CatalogueList.searchKey),
      matching: find.byType(EditableText),
    );
    await tester.enterText(field, 'PrismGroup');
    await settle(tester);
    expect(find.byKey(const ValueKey('catalogue-groups')), findsOneWidget);
    expect(find.byKey(const ValueKey('catalogue-buttons')), findsNothing);
    await tester.enterText(field, 'no such thing');
    await settle(tester);
    expect(find.text('No Components'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('component controls change their previews', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Components');
    await tapVisible(tester, find.byKey(const ValueKey('catalogue-buttons')));
    final button = find.byKey(const ValueKey('buttons-preview'));
    expect(
      tester.widget<PrismButton>(button).variant,
      PrismButtonVariant.prominent,
    );
    await tapVisible(tester, switchLabelled('Prominent'));
    await tester.drag(
      find
          .descendant(
            of: find.byType(DemoPage),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, 3000),
    );
    await settle(tester);
    expect(
      tester.widget<PrismButton>(button).variant,
      PrismButtonVariant.regular,
    );
    await tester.tap(button);
    await settle(tester);
    expect(find.text('1 tap'), findsOneWidget);
  });

  testWidgets('the tab bar demo minimizes the bar and moves the search tab', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Components');
    await tapVisible(tester, find.byKey(const ValueKey('catalogue-tab-bar')));
    final preview = find.byKey(const ValueKey('tab-bar-preview'));
    PrismTabBar bar() => tester.widget<PrismTabBar>(preview);
    Finder inPreview(String label) =>
        find.descendant(of: preview, matching: find.bySemanticsLabel(label));
    Future<void> top() async {
      await tester.drag(
        find
            .descendant(
              of: find.byType(DemoPage),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, 3000),
      );
      await settle(tester);
    }

    await tapVisible(tester, switchLabelled('Search Tab'));
    await tapVisible(tester, switchLabelled('Prominent Tab'));
    await top();
    expect(bar().tabs.last.role, PrismTabRole.search);
    expect(bar().tabs.any((tab) => tab.role == PrismTabRole.prominent), false);
    await tapVisible(tester, switchLabelled('Minimized'));
    await top();
    expect(bar().minimized, isTrue);
    expect(inPreview('Search'), findsOneWidget, reason: 'trailing circle');
    expect(
      find.descendant(of: preview, matching: find.text('Search')),
      findsNothing,
    );
    expect(inPreview('Saved'), findsNothing);
    await tapVisible(tester, switchLabelled('Prominent Tab'));
    await top();
    expect(inPreview('Search'), findsNothing, reason: 'behind the circle');
    expect(inPreview('New'), findsOneWidget);
    await tapVisible(tester, inPreview('Discover'));
    expect(bar().minimized, isFalse);
    expect(inPreview('Saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the sidebar demo collapses its section', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Components');
    await tapVisible(tester, find.byKey(const ValueKey('catalogue-sidebar')));
    final preview = find.byKey(const ValueKey('sidebar-preview'));
    Finder inPreview(String label) =>
        find.descendant(of: preview, matching: find.bySemanticsLabel(label));

    expect(inPreview('Collections'), findsOneWidget);
    expect(inPreview('Artists'), findsOneWidget);
    await tester.tap(inPreview('Collections'));
    await settle(tester);
    expect(inPreview('Artists'), findsNothing);
    expect(inPreview('Search'), findsOneWidget);
    await tester.tap(inPreview('Collections'));
    await settle(tester);

    await tapVisible(tester, switchLabelled('Hide Search'));
    await tapVisible(tester, switchLabelled('Reverse Collections'));
    await tester.drag(
      find
          .descendant(
            of: find.byType(DemoPage),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, 3000),
    );
    await settle(tester);
    expect(inPreview('Search'), findsNothing);
    expect(
      tester.getTopLeft(inPreview('Favourites')).dy,
      lessThan(tester.getTopLeft(inPreview('Albums')).dy),
    );

    await tester.tap(inPreview('Edit'));
    await settle(tester);
    await tester.tap(inPreview('Reset'));
    await settle(tester);
    await tester.tap(inPreview('Artists'));
    await settle(tester);
    await tester.tap(inPreview('Done'));
    await settle(tester);
    expect(inPreview('Search'), findsOneWidget);
    expect(inPreview('Artists'), findsNothing);
    expect(
      tester.widget<PrismSwitch>(switchLabelled('Hide Search')).value,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the back button jumps back through the opened pages', (
    tester,
  ) async {
    const menus = MethodChannel('liquid_prism/menus');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      menus,
      (_) async => {
        'capabilities': {'nativeMenu': false},
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        menus,
        null,
      ),
    );
    await pumpApp(tester);
    await openTab(tester, 'Components');
    await tapVisible(tester, find.byKey(const ValueKey('catalogue-menus')));
    await tapVisible(tester, find.byKey(const ValueKey('menus-history')));
    await tester.tap(find.bySemanticsLabel('Go Deeper'));
    await settle(tester);
    expect(find.text('Page 2'), findsWidgets);

    await tester.longPress(find.byType(PrismBackButton).last);
    await settle(tester);
    expect(find.text('Page 1'), findsOneWidget);
    expect(find.text('Components'), findsWidgets);
    await tester.tap(find.text('Native Menus').last);
    await settle(tester);
    expect(find.byKey(const ValueKey('menus-history')), findsOneWidget);
    expect(find.text('Page 1'), findsNothing);
  });
}
