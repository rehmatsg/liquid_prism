import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart' show PrismPresence;

import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/app/shell.dart';
import 'package:liquid_prism_example/features/chats/chat_list.dart';
import 'package:liquid_prism_example/features/chats/conversation_row.dart';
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

  for (final (name, size, padding, risen) in [
    ('phone', phone, const EdgeInsets.only(top: 62, bottom: 34), 490.0),
    (
      'folded rail',
      const Size(466, 678),
      const EdgeInsets.only(right: 84, bottom: 34),
      318.0,
    ),
  ]) {
    testWidgets('$name: the Search tab opens a field above the keyboard that '
        'searches chats', (tester) async {
      await pumpApp(tester, size: size, padding: padding);
      final bar = find.byKey(Shell.tabBarKey);
      final search = find.descendant(
        of: bar,
        matching: find.bySemanticsLabel('Search'),
      );
      expect(search, findsOneWidget);
      expect(
        find.descendant(of: bar, matching: find.text('Search')),
        findsNothing,
        reason: 'the circle shows the icon only',
      );
      await tester.tap(search);
      await settle(tester);
      final field = find.byKey(const ValueKey('tab-search-field'));
      expect(field, findsOneWidget);
      expect(find.byKey(const ValueKey('search-list')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('chats-search')),
        findsNothing,
        reason: 'the bottom field replaces the list field',
      );
      tester.view.viewInsets = FakeViewPadding(
        bottom: size.height - risen - 56,
      );
      await settle(tester);
      expect(tester.getRect(field).top, risen);
      await tester.enterText(
        find.descendant(of: field, matching: find.byType(EditableText)),
        'dumplings',
      );
      await settle(tester);
      expect(find.byType(ConversationRow), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ConversationRow),
          matching: find.text('Noor Haddad'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('tab-search-close')));
      tester.view.viewInsets = FakeViewPadding.zero;
      await settle(tester);
      expect(field, findsNothing);
      expect(tester.widget<PrismTabBar>(bar).selectedIndex, AppTab.chats.index);
      expect(find.byKey(const ValueKey('chats-search')), findsOneWidget);
    });
  }

  testWidgets('the Search tab suggests recent searches, then chats', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(Shell.tabBarKey),
        matching: find.bySemanticsLabel('Search'),
      ),
    );
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Remove Dinner'));
    await settle(tester);
    expect(find.text('Trail'), findsOneWidget);
    expect(find.text('Dinner'), findsNothing);
    final editor = find.descendant(
      of: find.byKey(const ValueKey('tab-search-field')),
      matching: find.byType(EditableText),
    );
    await tester.enterText(editor, 'noor');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    final suggestion = find.bySemanticsLabel('Edit search');
    expect(suggestion, findsOneWidget);
    await tester.tap(suggestion);
    await settle(tester);
    expect(tester.widget<EditableText>(editor).controller.text, 'Noor Haddad');
  });

  testWidgets('with the sidebar the Search tab keeps its own field', (
    tester,
  ) async {
    final app = await pumpApp(tester, size: const Size(1024, 768));
    app.settings.sidebar = true;
    await settle(tester);
    await openTab(tester, 'Search');
    expect(find.byKey(const ValueKey('tab-search-field')), findsNothing);
    expect(find.byKey(const ValueKey('chats-search')), findsOneWidget);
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
    expect(inBar('Search'), findsOneWidget, reason: 'the circle stays');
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

  testWidgets('Duo tab switches replace the rail toolbar on one frame', (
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
      await tester.pump();
    }

    void expectShown(Finder glyph, Offset at) {
      expect(tester.getCenter(glyph), at);
      expect(PrismPresence.of(tester.element(glyph)), 1);
    }

    await select(AppTab.studio);
    expectShown(photo, slot);
    expect(filter, findsNothing);
    expect(compose, findsNothing);

    await select(AppTab.chats);
    expectShown(filter, slot);
    expectShown(compose, secondSlot);
    expect(photo, findsNothing);

    await select(AppTab.components);
    expect(filter, findsNothing);
    expect(compose, findsNothing);

    await select(AppTab.chats);
    expectShown(filter, slot);
    expectShown(compose, secondSlot);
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
