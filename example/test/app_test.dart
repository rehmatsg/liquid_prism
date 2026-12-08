import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/app/shell.dart';
import 'package:liquid_prism_example/features/chats/chat_list.dart';
import 'package:liquid_prism_example/features/components/catalogue_tab.dart';
import 'package:liquid_prism_example/features/settings/liquid_glass_page.dart';
import 'package:liquid_prism_example/features/settings/settings_tab.dart';
import 'package:liquid_prism_example/features/studio/lens_canvas.dart';

import 'support.dart';

void main() {
  testWidgets('boots on Chats and opens every tab', (tester) async {
    await pumpApp(tester);
    expect(find.byType(ChatList), findsOneWidget);
    expect(find.text('Chats'), findsWidgets);
    for (final (label, page) in [
      ('Components', CatalogueList),
      ('Studio', LensCanvas),
      ('Settings', SettingsPage),
      ('Chats', ChatList),
    ]) {
      await openTab(tester, label);
      expect(find.byType(page), findsOneWidget, reason: label);
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('the prominent Compose tab opens a new chat and keeps the tab', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Components');
    final bar = find.byKey(Shell.tabBarKey);
    final compose = find.descendant(
      of: bar,
      matching: find.bySemanticsLabel('Compose'),
    );
    expect(compose, findsOneWidget);
    expect(
      find.descendant(of: bar, matching: find.text('Compose')),
      findsNothing,
      reason: 'the circle shows the icon only',
    );
    await tester.tap(compose);
    await settle(tester);
    expect(find.text('What’s on your mind?'), findsOneWidget);
    Navigator.of(tester.element(find.text('What’s on your mind?'))).pop();
    await settle(tester);
    expect(find.byType(CatalogueList), findsOneWidget);
    expect(
      tester.widget<PrismTabBar>(bar).selectedIndex,
      AppTab.components.index,
    );
  });

  testWidgets('scrolling a tab minimizes the tab bar and its tab restores it', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Components');
    final bar = find.byKey(Shell.tabBarKey);
    Finder inBar(String label) =>
        find.descendant(of: bar, matching: find.bySemanticsLabel(label));
    final list = find
        .descendant(
          of: find.byType(CatalogueList),
          matching: find.byType(Scrollable),
        )
        .first;
    final gesture = await tester.startGesture(tester.getCenter(list));
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);
    expect(tester.getSemantics(inBar('Components')).value, 'Collapsed');
    expect(inBar('Chats'), findsNothing, reason: 'other tabs are hidden');
    expect(inBar('Compose'), findsOneWidget, reason: 'the circle stays');
    await gesture.up();
    await settle(tester);
    await tester.tap(inBar('Components'));
    await settle(tester);
    expect(inBar('Chats'), findsOneWidget);
    expect(tester.getSemantics(inBar('Components')).value, isEmpty);
    expect(find.byType(CatalogueList), findsOneWidget);
  });

  testWidgets('settings change the theme across the app at once', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await openTab(tester, 'Settings');
    final tabs = find.byKey(Shell.tabBarKey);
    expect(brightnessAt(tester, tabs), Brightness.light);

    await tapVisible(tester, find.text('Dark'));
    expect(app.settings.appearance, Appearance.dark);
    expect(brightnessAt(tester, tabs), Brightness.dark);

    await tapVisible(tester, find.bySemanticsLabel('Use Purple accent'));
    expect(PrismTheme.tintOf(tester.element(tabs)), PrismColors.dark.purple);

    await tapVisible(tester, find.text('Clear'));
    expect(PrismTheme.of(tester.element(tabs)).glass, PrismGlass.clear);

    await tapVisible(tester, switchLabelled('Match Device'));
    expect(PrismTheme.of(tester.element(tabs)).glassTint, .5);

    await tapVisible(tester, find.text('Hidden'));
    expect(
      PrismTheme.of(tester.element(tabs)).tabBar?.labelBehavior,
      PrismTabLabelBehavior.never,
    );

    await tapVisible(tester, switchLabelled('Reduce Motion'));
    expect(MediaQuery.disableAnimationsOf(tester.element(tabs)), isTrue);

    await tapVisible(tester, switchLabelled('Reduce Transparency'));
    expect(PrismTheme.of(tester.element(tabs)).reduceTransparency, isTrue);

    await tapVisible(tester, switchLabelled('Increase Contrast'));
    expect(MediaQuery.highContrastOf(tester.element(tabs)), isTrue);
    expect(PrismTheme.colorsOf(tester.element(tabs)).highContrast, isTrue);

    await openTab(tester, 'Chats');
    expect(brightnessAt(tester, find.byType(ChatList)), Brightness.dark);

    app.settings.reset();
    await settle(tester);
    expect(app.settings.appearance, Appearance.system);
    expect(app.settings.reduceTransparency, isFalse);
    expect(app.settings.increaseContrast, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide window lists the tabs in a sidebar', (tester) async {
    final app = await pumpApp(tester, size: const Size(1180, 820));
    app.settings.sidebar = true;
    await settle(tester);
    expect(find.byType(ChatList), findsOneWidget);
    await openTab(tester, 'Components');
    expect(find.byType(CatalogueList), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('turning the sidebar off restores the tab bar immediately', (
    tester,
  ) async {
    final app = await pumpApp(tester, size: const Size(1180, 820));
    app.settings.sidebar = true;
    await settle(tester);
    await openTab(tester, 'Settings');
    expect(find.byKey(Shell.tabBarKey), findsNothing);
    await tapVisible(tester, switchLabelled('Sidebar on Wide Windows'));
    expect(app.settings.sidebar, isFalse);
    expect(find.byKey(Shell.tabBarKey), findsOneWidget);
    await openTab(tester, 'Components');
    expect(find.byType(CatalogueList), findsOneWidget);
  });

  testWidgets('a foldable rail keeps content beside it', (tester) async {
    await pumpApp(
      tester,
      size: const Size(466, 678),
      padding: const EdgeInsets.only(right: 84, bottom: 34),
    );
    final tabs = tester.getRect(find.byKey(Shell.tabBarKey));
    expect(tabs.left, greaterThanOrEqualTo(466 - 84));
    final search = tester.getRect(find.byType(PrismSearchField).first);
    expect(search.right, lessThanOrEqualTo(466 - 84));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Duo tab switches replace the top toolbar glyph in place', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(466, 678),
      padding: const EdgeInsets.only(right: 84, bottom: 34),
    );
    final bar = find.byKey(Shell.tabBarKey);
    final filter = find.byIcon(
      CupertinoIcons.line_horizontal_3_decrease_circle,
    );
    final photo = find.byIcon(CupertinoIcons.photo);
    final compose = find.descendant(
      of: find.byType(PrismToolbar),
      matching: find.byIcon(CupertinoIcons.square_pencil),
    );
    final slot = tester.getCenter(filter);
    final secondSlot = tester.getCenter(compose);

    Future<void> select(AppTab tab) async {
      tester.widget<PrismTabBar>(bar).onSelected!(tab.index);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
    }

    void expectTopSlot(Finder glyph) {
      expect((tester.getCenter(glyph) - slot).distance, lessThan(.001));
    }

    await select(AppTab.studio);
    expectTopSlot(filter);
    expectTopSlot(photo);
    expect(tester.getCenter(compose).dy, lessThan(secondSlot.dy));
    await settle(tester);
    expect(filter, findsNothing);
    expect(compose, findsNothing);

    await select(AppTab.chats);
    expectTopSlot(photo);
    expectTopSlot(filter);
    expect(tester.getCenter(compose).dy, lessThan(secondSlot.dy));
    await settle(tester);
    expect(tester.getCenter(compose), secondSlot);

    await select(AppTab.components);
    expect(tester.getCenter(filter), slot);
    expect(tester.getCenter(compose), secondSlot);
    await settle(tester);
    expect(filter, findsNothing);
    expect(compose, findsNothing);

    await select(AppTab.chats);
    expect(tester.getCenter(filter), slot);
    expect(tester.getCenter(compose), secondSlot);
    await settle(tester);
  });

  testWidgets('landscape Settings uses the pane beside the rail', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(951, 669),
      padding: const EdgeInsets.only(right: 84, bottom: 34),
    );
    await openTab(tester, 'Settings');

    expect(find.byKey(Shell.tabBarKey), findsOneWidget);
    expect(find.bySemanticsLabel('Show sidebar'), findsNothing);
    expect(find.bySemanticsLabel('Hide sidebar'), findsNothing);
    final section = tester.getRect(find.byType(PrismFormSection).first);
    expect(section.left, 0);
    expect(section.right, 951 - 84);
  });

  testWidgets('a half-open fold keeps the page column off the hinge', (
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
    await openTab(tester, 'Settings');
    final section = tester.getRect(find.byType(PrismFormSection).first);
    expect(
      section.right <= 455.5 || section.left >= 495.5,
      isTrue,
      reason: '$section',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text keeps every tab free of overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, size: const Size(320, 640));
    for (final label in ['Components', 'Studio', 'Settings', 'Chats']) {
      await openTab(tester, label);
      final error = tester.takeException();
      if (error is FlutterError) debugPrint(error.toStringDeep());
      expect(error, isNull, reason: label);
    }
  });

  testWidgets('the Liquid Glass page sets the glass tint from its slider', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await openTab(tester, 'Settings');
    await tapVisible(tester, find.text('Liquid Glass'));
    await tester.pumpAndSettle();
    expect(find.byType(LiquidGlassPage), findsOneWidget);
    expect(app.settings.glassTint, isNull);
    await tester.tapAt(tester.getCenter(find.byType(PrismSlider)));
    await tester.pumpAndSettle();
    expect(app.settings.glassTint, .5);
    expect(tester.takeException(), isNull);
  });
}
