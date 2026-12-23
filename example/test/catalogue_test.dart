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
  final scrollable = tester.state<ScrollableState>(
    find
        .descendant(
          of: find.byType(DemoPage),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  final extent = scrollable.position.maxScrollExtent;
  if (extent > 0) {
    scrollable.position.jumpTo(extent * .5);
    await tester.pump();
    scrollable.position.jumpTo(extent);
    await tester.pump();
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

  testWidgets('every component page builds in dark', (tester) async {
    await pumpApp(tester, appearance: Appearance.dark);
    await openTab(tester, 'Components');
    for (final entry in catalogue) {
      await _visit(tester, entry);
    }
  });

  testWidgets(
    'every component page fits a small phone in light with large text',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, size: const Size(320, 640));
      await openTab(tester, 'Components');
      for (final entry in catalogue) {
        await _visit(tester, entry);
      }
    },
  );

  testWidgets('previews lay out as standalone windows on a split Duo', (
    tester,
  ) async {
    tester.view.displayFeatures = [halfOpen(duoHinge)];
    await pumpApp(tester, size: duo, padding: duoPadding);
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
